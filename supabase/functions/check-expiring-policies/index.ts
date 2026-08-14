// InsureDrive v1.5.5 - scheduled expiry reminder dispatcher.
// REMINDER_DAYS defaults to 10,7,3,1,0,-1 (-1 = one-time expired follow-up).

import { createClient } from 'npm:@supabase/supabase-js@2';
import { GoogleAuth } from 'npm:google-auth-library@9';

const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const firebaseProjectId = Deno.env.get('FIREBASE_PROJECT_ID')!;
const firebaseClientEmail = Deno.env.get('FIREBASE_CLIENT_EMAIL')!;
const firebasePrivateKey = (Deno.env.get('FIREBASE_PRIVATE_KEY') ?? '').replace(/\\n/g, '\n');
const cronSecret = Deno.env.get('CRON_SECRET') ?? '';
const reminderDays = (Deno.env.get('REMINDER_DAYS') ?? '30,10,7,3,1,0,-1')
  .split(',')
  .map((value) => Number(value.trim()))
  .filter((value) => Number.isInteger(value) && value >= -1);

const supabase = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

function isoDateAfter(days: number) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Colombo', year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(new Date());
  const value = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  const date = new Date(Date.UTC(Number(value.year), Number(value.month) - 1, Number(value.day) + days));
  return date.toISOString().slice(0, 10);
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

async function sendPush(
  bearer: string,
  token: string,
  title: string,
  body: string,
  policyId: string,
  priority: 'high' | 'normal',
) {
  const response = await fetch(`https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${bearer}` },
    body: JSON.stringify({
      message: {
        token,
        notification: { title, body },
        data: {
          type: 'insurance_expiry',
          policy_id: policyId,
          channel_id: 'insurance_reminders',
          priority,
        },
        android: {
          priority,
          notification: { channel_id: 'insurance_reminders', sound: 'default' },
        },
        apns: {
          headers: { 'apns-priority': priority === 'high' ? '10' : '5' },
          payload: { aps: { sound: 'default', badge: 1 } },
        },
      },
    }),
  });
  const text = await response.text();
  return { ok: response.ok, status: response.status, text };
}

function isSinhala(value: unknown) {
  const language = String(value ?? '').trim().toLowerCase();
  return language === 'si' || language.startsWith('si-') || language.includes('sinhala');
}

function reminderCopy(days: number, registration: string, sinhala: boolean) {
  if (sinhala) {
    if (days < 0) return {
      title: 'රක්ෂණය කල් ඉකුත් වී ඇත',
      body: `${registration} වාහනයේ රක්ෂණය කල් ඉකුත් වී ඇත. රක්ෂණ ආවරණය නැවත සක්‍රීය කිරීමට රක්ෂණය අලුත් කරන්න.`,
    };
    if (days === 0) return {
      title: 'රක්ෂණය අද කල් ඉකුත් වේ',
      body: `${registration} වාහනයේ රක්ෂණය අද කල් ඉකුත් වේ. රක්ෂණ ආවරණය පවත්වා ගැනීමට එය අලුත් කරන්න.`,
    };
    return {
      title: 'රක්ෂණය කල් ඉකුත් වීමට ආසන්නයි',
      body: `${registration} වාහනයේ රක්ෂණය දින ${days}කින් කල් ඉකුත් වේ. රක්ෂණ ඔප්පුව පරීක්ෂා කර අවශ්‍ය නම් අලුත් කරන්න.`,
    };
  }
  if (days < 0) return {
    title: 'Insurance expired',
    body: `${registration} insurance has expired. Renew it to restore current cover.`,
  };
  if (days === 0) return {
    title: 'Insurance expires today',
    body: `${registration} insurance expires today. Renew it to keep your cover current.`,
  };
  return {
    title: 'Insurance expiring soon',
    body: `${registration} insurance expires in ${days} days. Review or renew your policy.`,
  };
}

Deno.serve(async (req) => {
  if (cronSecret && req.headers.get('x-cron-secret') !== cronSecret) {
    return new Response('Unauthorized', { status: 401 });
  }

  let policiesChecked = 0;
  let notificationsCreated = 0;
  let pushesSent = 0;
  const errors: string[] = [];
  let bearer: string | null = null;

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
        .select('role,is_active,account_status,preferred_language')
        .eq('id', policy.user_id)
        .maybeSingle();
      if (!ownerProfile?.is_active || ownerProfile.account_status !== 'active' || ownerProfile.role !== 'vehicle_owner') {
        continue;
      }

      const { data: preferences } = await supabase
        .from('notification_preferences')
        .select('insurance_reminders')
        .eq('user_id', policy.user_id)
        .maybeSingle();
      if (preferences?.insurance_reminders === false) continue;

      const registration = (policy.vehicles as { registration_number?: string } | null)?.registration_number ?? 'Your vehicle';
      const copy = reminderCopy(days, registration, isSinhala(ownerProfile.preferred_language));
      const priority: 'high' | 'normal' = days <= 1 ? 'high' : 'normal';
      const dedupeKey = `insurance_expiry:${policy.id}:${days}`;

      const { data: history, error: historyError } = await supabase
        .from('notification_history')
        .insert({
          user_id: policy.user_id,
          policy_id: policy.id,
          reminder_days: days,
          title: copy.title,
          body: copy.body,
          notification_type: 'insurance_expiry',
          priority,
          data: { type: 'insurance_expiry', policy_id: policy.id },
          dedupe_key: dedupeKey,
          delivery_count: 0,
        })
        .select('id')
        .single();

      if (historyError) {
        if (historyError.code !== '23505') errors.push(historyError.message);
        continue;
      }
      notificationsCreated += 1;

      const { data: devices, error: tokenError } = await supabase
        .from('device_tokens')
        .select('id,token')
        .eq('user_id', policy.user_id)
        .eq('is_active', true);
      if (tokenError) {
        errors.push(tokenError.message);
        continue;
      }

      if (devices?.length && bearer == null) {
        try {
          bearer = await accessToken();
        } catch (error) {
          errors.push(error instanceof Error ? error.message : String(error));
          continue;
        }
      }

      let deliveryCount = 0;
      for (const device of devices ?? []) {
        try {
          const result = await sendPush(bearer!, device.token, copy.title, copy.body, policy.id, priority);
          if (result.ok) {
            deliveryCount += 1;
            pushesSent += 1;
          } else {
            errors.push(`FCM ${result.status}: ${result.text}`);
            const invalid = result.status === 404 || result.text.includes('UNREGISTERED');
            if (invalid) {
              await supabase.from('device_tokens')
                .update({ is_active: false, updated_at: new Date().toISOString() })
                .eq('id', device.id);
            }
          }
        } catch (error) {
          errors.push(error instanceof Error ? error.message : String(error));
        }
      }

      await supabase
        .from('notification_history')
        .update({ delivery_count: deliveryCount })
        .eq('id', history.id);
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
