import { createClient } from 'npm:@supabase/supabase-js@2';
import { GoogleAuth } from 'npm:google-auth-library@9';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const firebaseProjectId = Deno.env.get('FIREBASE_PROJECT_ID')!;
const firebaseClientEmail = Deno.env.get('FIREBASE_CLIENT_EMAIL')!;
const firebasePrivateKey = (Deno.env.get('FIREBASE_PRIVATE_KEY') ?? '').replace(/\\n/g, '\n');
const service = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function requireOperationalUser(req: Request) {
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '').trim();
  if (!token) throw new Error('Authentication required');
  const { data, error } = await service.auth.getUser(token);
  if (error || !data.user) throw new Error('Invalid session');
  const { data: profile, error: profileError } = await service
    .from('profiles')
    .select('role, is_active, account_status')
    .eq('id', data.user.id)
    .single();
  if (profileError || !profile || !profile.is_active || profile.account_status !== 'active' || !['administrator', 'insurance_officer'].includes(profile.role)) {
    throw new Error('Operational access required');
  }
  const { data: override } = await service.from('user_permissions')
    .select('allowed').eq('user_id', data.user.id).eq('permission_key', 'resend_notifications').maybeSingle();
  const { data: base } = await service.from('role_permissions')
    .select('allowed').eq('role', profile.role).eq('permission_key', 'resend_notifications').maybeSingle();
  if ((override?.allowed ?? base?.allowed) !== true) throw new Error('Reminder resend permission required');
}

async function accessToken() {
  const auth = new GoogleAuth({
    credentials: { client_email: firebaseClientEmail, private_key: firebasePrivateKey },
    scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  });
  const client = await auth.getClient();
  const token = await client.getAccessToken();
  if (!token.token) throw new Error('Could not obtain Firebase access token');
  return token.token;
}

async function sendPush(token: string, title: string, body: string, policyId: string) {
  const bearer = await accessToken();
  const response = await fetch(`https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${bearer}` },
    body: JSON.stringify({
      message: {
        token,
        notification: { title, body },
        data: { type: 'insurance_expiry', policy_id: policyId },
        android: { priority: 'high' },
        apns: { payload: { aps: { sound: 'default' } } },
      },
    }),
  });
  if (!response.ok) throw new Error(`FCM ${response.status}: ${await response.text()}`);
}

function sriLankaToday() {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Colombo', year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(new Date());
  const value = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  return new Date(Date.UTC(Number(value.year), Number(value.month) - 1, Number(value.day)));
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);
  try {
    await requireOperationalUser(req);
    const { policy_id: policyId } = await req.json();
    if (!policyId) return json({ error: 'policy_id required' }, 400);

    const { data: policy, error } = await service
      .from('insurance_policies')
      .select('id,user_id,policy_number,provider,expiry_date,policy_state,vehicles(registration_number)')
      .eq('id', policyId)
      .single();
    if (error || !policy) return json({ error: 'Policy not found' }, 404);
    if (policy.policy_state !== 'active') return json({ error: 'Only active policies can receive expiry reminders' }, 400);

    const { data: ownerProfile } = await service
      .from('profiles')
      .select('role,is_active,account_status')
      .eq('id', policy.user_id)
      .maybeSingle();
    if (!ownerProfile?.is_active || ownerProfile.account_status !== 'active' || ownerProfile.role !== 'vehicle_owner') {
      return json({ error: 'Vehicle owner account is inactive or unavailable' }, 400);
    }

    const expiry = new Date(`${policy.expiry_date}T00:00:00Z`);
    const days = Math.round((expiry.getTime() - sriLankaToday().getTime()) / 86400000);
    const registration = (policy.vehicles as { registration_number?: string } | null)?.registration_number ?? 'Your vehicle';
    const title = days < 0 ? 'Insurance expired' : days === 0 ? 'Insurance expires today' : 'Insurance reminder';
    const body = days < 0
      ? `${registration} insurance has expired. Please renew your cover.`
      : days === 0
        ? `${registration} insurance expires today.`
        : `${registration} insurance expires in ${days} days. Review or renew your policy.`;

    const { data: devices, error: tokenError } = await service
      .from('device_tokens')
      .select('token')
      .eq('user_id', policy.user_id)
      .eq('is_active', true);
    if (tokenError) return json({ error: tokenError.message }, 400);

    let sent = 0;
    const pushErrors: string[] = [];
    for (const device of devices ?? []) {
      try {
        await sendPush(device.token, title, body, policy.id);
        sent += 1;
      } catch (pushError) {
        pushErrors.push(pushError instanceof Error ? pushError.message : String(pushError));
      }
    }

    await service.from('notification_history').upsert({
      user_id: policy.user_id,
      policy_id: policy.id,
      reminder_days: days,
      title,
      body,
      delivery_count: sent,
      sent_at: new Date().toISOString(),
    }, { onConflict: 'policy_id,reminder_days' });

    return json({ ok: pushErrors.length === 0, pushes_sent: sent, errors: pushErrors.slice(0, 5) });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : String(error) }, 401);
  }
});
