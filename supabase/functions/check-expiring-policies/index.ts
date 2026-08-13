// Supabase Edge Function: check-expiring-policies
// Default behavior: notify exactly 10 days before policy expiry.
// Optional REMINDER_DAYS secret can be "10,7,3,1,0,-1" (-1 = one-time expired alert).

import { createClient } from 'npm:@supabase/supabase-js@2';
import { GoogleAuth } from 'npm:google-auth-library@9';

const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const firebaseProjectId = Deno.env.get('FIREBASE_PROJECT_ID')!;
const firebaseClientEmail = Deno.env.get('FIREBASE_CLIENT_EMAIL')!;
const firebasePrivateKey = (Deno.env.get('FIREBASE_PRIVATE_KEY') ?? '').replace(/\\n/g, '\n');
const cronSecret = Deno.env.get('CRON_SECRET') ?? '';
const reminderDays = (Deno.env.get('REMINDER_DAYS') ?? '10,7,3,1,0,-1')
  .split(',')
  .map((value) => Number(value.trim()))
  .filter((value) => Number.isInteger(value) && value >= -1);

const supabase = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

function isoDateAfter(days: number) {
  // Resolve the calendar date in Sri Lanka first so a UTC date rollover does not
  // shift reminder timing around midnight. Sri Lanka is UTC+05:30 year-round.
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Colombo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(new Date());
  const value = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  const date = new Date(Date.UTC(Number(value.year), Number(value.month) - 1, Number(value.day) + days));
  return date.toISOString().slice(0, 10);
}

async function accessToken() {
  const auth = new GoogleAuth({
    credentials: {
      client_email: firebaseClientEmail,
      private_key: firebasePrivateKey,
    },
    scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  });
  const client = await auth.getClient();
  const token = await client.getAccessToken();
  if (!token.token) throw new Error('Could not obtain Firebase access token');
  return token.token;
}

async function sendPush(token: string, title: string, body: string, policyId: string) {
  const bearer = await accessToken();
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${bearer}`,
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title, body },
          data: { type: 'insurance_expiry', policy_id: policyId },
          android: { priority: 'high' },
          apns: { payload: { aps: { sound: 'default' } } },
        },
      }),
    },
  );
  if (!response.ok) {
    throw new Error(`FCM ${response.status}: ${await response.text()}`);
  }
}

Deno.serve(async (req) => {
  if (cronSecret && req.headers.get('x-cron-secret') !== cronSecret) {
    return new Response('Unauthorized', { status: 401 });
  }

  let policiesChecked = 0;
  let notificationsCreated = 0;
  let pushesSent = 0;
  const errors: string[] = [];

  for (const days of reminderDays) {
    const targetDate = isoDateAfter(days);
    const { data: policies, error } = await supabase
      .from('insurance_policies')
      .select('id,user_id,policy_number,provider,expiry_date,policy_state,vehicles(registration_number)')
      .eq('policy_state', 'active')
      .eq('expiry_date', targetDate);

    if (error) {
      errors.push(error.message);
      continue;
    }

    for (const policy of policies ?? []) {
      policiesChecked += 1;

      const { data: ownerProfile } = await supabase
        .from('profiles')
        .select('role,is_active,account_status')
        .eq('id', policy.user_id)
        .maybeSingle();
      if (!ownerProfile?.is_active || ownerProfile.account_status !== 'active' || ownerProfile.role !== 'vehicle_owner') continue;

      const registration = (policy.vehicles as { registration_number?: string } | null)?.registration_number ?? 'Your vehicle';
      const title = days < 0 ? 'Insurance expired' : days === 0 ? 'Insurance expires today' : 'Insurance expiring soon';
      const body = days < 0
        ? `${registration} insurance has expired. Renew it to restore current cover.`
        : days === 0
          ? `${registration} insurance expires today. Renew it to keep your cover current.`
          : `${registration} insurance expires in ${days} days. Review or renew your policy.`;

      // Unique(policy_id, reminder_days) makes this idempotent.
      const { error: historyError } = await supabase
        .from('notification_history')
        .insert({
          user_id: policy.user_id,
          policy_id: policy.id,
          reminder_days: days,
          title,
          body,
          delivery_count: 0,
        });

      if (historyError) {
        if (historyError.code !== '23505') errors.push(historyError.message);
        continue;
      }
      notificationsCreated += 1;

      const { data: devices, error: tokenError } = await supabase
        .from('device_tokens')
        .select('token')
        .eq('user_id', policy.user_id)
        .eq('is_active', true);

      if (tokenError) {
        errors.push(tokenError.message);
        continue;
      }

      let deliveryCount = 0;
      for (const device of devices ?? []) {
        try {
          await sendPush(device.token, title, body, policy.id);
          deliveryCount += 1;
          pushesSent += 1;
        } catch (error) {
          errors.push(error instanceof Error ? error.message : String(error));
        }
      }

      await supabase
        .from('notification_history')
        .update({ delivery_count: deliveryCount })
        .eq('policy_id', policy.id)
        .eq('reminder_days', days);
    }
  }

  return Response.json({
    ok: errors.length === 0,
    policiesChecked,
    notificationsCreated,
    pushesSent,
    errors: errors.slice(0, 10),
  });
});
