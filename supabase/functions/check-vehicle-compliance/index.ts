// InsureDrive v1.5.6 - scheduled Vehicle Compliance reminder dispatcher.
// Checks Revenue Licence, emission and fitness expiry dates and sends
// duplicate-protected bilingual FCM notifications.

import { createClient } from 'npm:@supabase/supabase-js@2';
import { GoogleAuth } from 'npm:google-auth-library@9';

const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const firebaseProjectId = Deno.env.get('FIREBASE_PROJECT_ID')!;
const firebaseClientEmail = Deno.env.get('FIREBASE_CLIENT_EMAIL')!;
const firebasePrivateKey = (Deno.env.get('FIREBASE_PRIVATE_KEY') ?? '').replace(/\\n/g, '\n');
const cronSecret = Deno.env.get('CRON_SECRET') ?? '';
const reminderDays = (Deno.env.get('COMPLIANCE_REMINDER_DAYS') ?? '30,10,7,3,1,0,-1')
  .split(',')
  .map((value) => Number(value.trim()))
  .filter((value) => Number.isInteger(value) && value >= -1);

const supabase = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

type DocumentDefinition = {
  table: string;
  type: 'revenue_licence_expiry' | 'emission_expiry' | 'fitness_expiry';
  labelEn: string;
  labelSi: string;
};

const documents: DocumentDefinition[] = [
  {
    table: 'vehicle_revenue_licences',
    type: 'revenue_licence_expiry',
    labelEn: 'Revenue Licence',
    labelSi: 'වාහන ආදායම් බලපත්‍රය',
  },
  {
    table: 'vehicle_emission_certificates',
    type: 'emission_expiry',
    labelEn: 'Emission certificate',
    labelSi: 'වායු විමෝචන සහතිකය',
  },
  {
    table: 'vehicle_fitness_certificates',
    type: 'fitness_expiry',
    labelEn: 'Fitness certificate',
    labelSi: 'යෝග්‍යතා සහතිකය',
  },
];

function isoDateAfter(days: number) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Colombo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(new Date());
  const values = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  const date = new Date(Date.UTC(
    Number(values.year),
    Number(values.month) - 1,
    Number(values.day) + days,
  ));
  return date.toISOString().slice(0, 10);
}

function isSinhala(value: unknown) {
  const language = String(value ?? '').trim().toLowerCase();
  return language === 'si' || language.startsWith('si-') || language.includes('sinhala');
}

function copyFor(
  definition: DocumentDefinition,
  days: number,
  registration: string,
  sinhala: boolean,
) {
  const label = sinhala ? definition.labelSi : definition.labelEn;
  if (sinhala) {
    if (days < 0) {
      return {
        title: `${label} කල් ඉකුත් වී ඇත`,
        body: `${registration} වාහනයේ ${label} කල් ඉකුත් වී ඇත. අලුත් කිරීමේ විස්තර පරීක්ෂා කරන්න.`,
      };
    }
    if (days === 0) {
      return {
        title: `${label} අද කල් ඉකුත් වේ`,
        body: `${registration} වාහනයේ ${label} අද කල් ඉකුත් වේ.`,
      };
    }
    if (days === 1) {
      return {
        title: `${label} හෙට කල් ඉකුත් වේ`,
        body: `${registration} වාහනයේ ${label} හෙට කල් ඉකුත් වේ.`,
      };
    }
    return {
      title: `${label} කල් ඉකුත් වීමට ආසන්නයි`,
      body: `${registration} වාහනයේ ${label} දින ${days}කින් කල් ඉකුත් වේ.`,
    };
  }
  if (days < 0) {
    return {
      title: `${label} expired`,
      body: `${registration} ${label.toLowerCase()} has expired. Review renewal details.`,
    };
  }
  if (days === 0) {
    return {
      title: `${label} expires today`,
      body: `${registration} ${label.toLowerCase()} expires today.`,
    };
  }
  if (days === 1) {
    return {
      title: `${label} expires tomorrow`,
      body: `${registration} ${label.toLowerCase()} expires tomorrow.`,
    };
  }
  return {
    title: `${label} expiring soon`,
    body: `${registration} ${label.toLowerCase()} expires in ${days} days.`,
  };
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

async function sendPush(
  bearer: string,
  token: string,
  title: string,
  body: string,
  type: string,
  vehicleId: string,
  priority: 'high' | 'normal',
) {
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
          data: {
            type,
            vehicle_id: vehicleId,
            channel_id: 'vehicle_compliance',
            priority,
          },
          android: {
            priority,
            notification: {
              channel_id: 'vehicle_compliance',
              sound: 'default',
            },
          },
          apns: {
            headers: { 'apns-priority': priority === 'high' ? '10' : '5' },
            payload: { aps: { sound: 'default', badge: 1 } },
          },
        },
      }),
    },
  );
  return { ok: response.ok, status: response.status, text: await response.text() };
}

Deno.serve(async (req) => {
  if (cronSecret && req.headers.get('x-cron-secret') !== cronSecret) {
    return new Response('Unauthorized', { status: 401 });
  }

  let recordsChecked = 0;
  let notificationsCreated = 0;
  let pushesSent = 0;
  const errors: string[] = [];
  let bearer: string | null = null;

  for (const definition of documents) {
    for (const days of reminderDays) {
      const targetDate = isoDateAfter(days);
      let request = supabase
        .from(definition.table)
        .select('id,vehicle_id,expiry_date,vehicles!inner(user_id,registration_number)')
        .eq('expiry_date', targetDate);

      if (definition.type === 'fitness_expiry') {
        request = request.eq('is_required', true);
      }
      if (definition.type === 'emission_expiry') {
        request = request.eq('is_required', true);
      }

      const { data: rows, error } = await request;
      if (error) {
        errors.push(`${definition.table}: ${error.message}`);
        continue;
      }

      for (const row of rows ?? []) {
        recordsChecked += 1;
        const vehicle = row.vehicles as {
          user_id?: string;
          registration_number?: string;
        } | null;
        const ownerId = vehicle?.user_id;
        if (!ownerId) continue;

        const { data: owner } = await supabase
          .from('profiles')
          .select('role,is_active,account_status,preferred_language')
          .eq('id', ownerId)
          .maybeSingle();
        if (!owner?.is_active || owner.account_status !== 'active' || owner.role !== 'vehicle_owner') {
          continue;
        }

        const { data: preferences } = await supabase
          .from('notification_preferences')
          .select('vehicle_updates')
          .eq('user_id', ownerId)
          .maybeSingle();
        if (preferences?.vehicle_updates === false) continue;

        const registration = vehicle?.registration_number ?? 'Your vehicle';
        const copy = copyFor(definition, days, registration, isSinhala(owner.preferred_language));
        const priority: 'high' | 'normal' = days <= 1 ? 'high' : 'normal';
        const dedupeKey = `${definition.type}:${row.id}:${days}:${targetDate}`;

        const { data: history, error: historyError } = await supabase
          .from('notification_history')
          .insert({
            user_id: ownerId,
            policy_id: null,
            vehicle_id: row.vehicle_id,
            reminder_days: days,
            notification_type: definition.type,
            priority,
            title: copy.title,
            body: copy.body,
            data: {
              type: definition.type,
              vehicle_id: row.vehicle_id,
              document_id: row.id,
              due_date: targetDate,
            },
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
          .eq('user_id', ownerId)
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
            const result = await sendPush(
              bearer!,
              device.token,
              copy.title,
              copy.body,
              definition.type,
              row.vehicle_id,
              priority,
            );
            if (result.ok) {
              deliveryCount += 1;
              pushesSent += 1;
            } else {
              errors.push(`FCM ${result.status}: ${result.text}`);
              if (result.status === 404 || result.text.includes('UNREGISTERED')) {
                await supabase
                  .from('device_tokens')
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
  }

  return Response.json({
    ok: errors.length === 0,
    recordsChecked,
    notificationsCreated,
    pushesSent,
    errors: errors.slice(0, 20),
  });
});
