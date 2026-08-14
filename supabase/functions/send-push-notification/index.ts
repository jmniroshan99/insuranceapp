// InsureDrive v1.5.5 - secure role-aware FCM push dispatcher.
// Secrets required: FIREBASE_PROJECT_ID, FIREBASE_CLIENT_EMAIL, FIREBASE_PRIVATE_KEY.
// The Flutter client never receives Firebase server credentials or the Supabase service-role key.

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

type Caller = {
  id: string;
  role: 'administrator' | 'insurance_officer' | 'vehicle_owner';
};

type NotificationDefinition = {
  targetUserId: string;
  eventType: string;
  category: 'insurance_reminders' | 'vehicle_updates' | 'policy_updates' | 'security_alerts' | 'general_notifications';
  priority: 'high' | 'normal' | 'low';
  channelId: 'insurance_reminders' | 'vehicle_updates' | 'security_alerts' | 'general_notifications';
  titleEn: string;
  bodyEn: string;
  titleSi: string;
  bodySi: string;
  policyId?: string;
  vehicleId?: string;
  dedupeKey?: string;
  data?: Record<string, string>;
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function requireOperationalUser(req: Request): Promise<Caller> {
  const authorization = req.headers.get('Authorization') ?? '';
  const token = authorization.replace(/^Bearer\s+/i, '').trim();
  if (!token) throw new Error('Authentication required');

  const { data: authData, error: authError } = await service.auth.getUser(token);
  if (authError || !authData.user) throw new Error('Invalid session');

  const { data: profile, error } = await service
    .from('profiles')
    .select('id,role,is_active,account_status')
    .eq('id', authData.user.id)
    .single();
  if (error || !profile) throw new Error('Profile not found');
  if (!profile.is_active || profile.account_status !== 'active') {
    throw new Error('Active account required');
  }
  if (!['administrator', 'insurance_officer', 'vehicle_owner'].includes(profile.role)) {
    throw new Error('Unsupported role');
  }
  return { id: authData.user.id, role: profile.role as Caller['role'] };
}

function requireAdministrator(caller: Caller) {
  if (caller.role !== 'administrator') throw new Error('Administrator access required');
}

function requireOperationalPolicyRole(caller: Caller) {
  if (!['administrator', 'insurance_officer'].includes(caller.role)) {
    throw new Error('Administrator or Insurance Officer access required');
  }
}

function isSinhala(value: unknown) {
  const language = String(value ?? '').trim().toLowerCase();
  return language === 'si' || language.startsWith('si-') || language.includes('sinhala');
}

function preferenceColumn(category: NotificationDefinition['category']) {
  return category;
}

async function firebaseAccessToken() {
  if (!firebaseProjectId || !firebaseClientEmail || !firebasePrivateKey) {
    throw new Error('Firebase server credentials are not configured');
  }
  const auth = new GoogleAuth({
    credentials: {
      client_email: firebaseClientEmail,
      private_key: firebasePrivateKey,
    },
    scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  });
  const client = await auth.getClient();
  const result = await client.getAccessToken();
  if (!result.token) throw new Error('Could not obtain Firebase access token');
  return result.token;
}

async function sendFcm(
  bearer: string,
  token: string,
  definition: NotificationDefinition,
  title: string,
  body: string,
) {
  const androidPriority = definition.priority === 'high' ? 'high' : 'normal';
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
            type: definition.eventType,
            channel_id: definition.channelId,
            priority: definition.priority,
            ...(definition.policyId ? { policy_id: definition.policyId } : {}),
            ...(definition.vehicleId ? { vehicle_id: definition.vehicleId } : {}),
            ...(definition.data ?? {}),
          },
          android: {
            priority: androidPriority,
            notification: {
              channel_id: definition.channelId,
              sound: 'default',
            },
          },
          apns: {
            headers: {
              'apns-priority': definition.priority === 'high' ? '10' : '5',
            },
            payload: {
              aps: {
                sound: 'default',
                badge: 1,
              },
            },
          },
        },
      }),
    },
  );

  const responseText = await response.text();
  return { ok: response.ok, status: response.status, responseText };
}

function testDefinition(caller: Caller, eventType: string): NotificationDefinition {
  const suffix = crypto.randomUUID();
  if (eventType === 'insurance_expiry') {
    return {
      targetUserId: caller.id,
      eventType,
      category: 'insurance_reminders',
      priority: 'normal',
      channelId: 'insurance_reminders',
      titleEn: 'Test Insurance Reminder',
      bodyEn: 'InsureDrive notification delivery is working on this device.',
      titleSi: 'පරීක්ෂණ රක්ෂණ මතක් කිරීම',
      bodySi: 'මෙම උපාංගයේ InsureDrive දැනුම්දීම් නිවැරදිව ක්‍රියා කරයි.',
      dedupeKey: `test:${caller.id}:${eventType}:${suffix}`,
      data: { test: 'true' },
    };
  }
  if (eventType === 'vehicle_assigned') {
    return {
      targetUserId: caller.id,
      eventType,
      category: 'vehicle_updates',
      priority: 'normal',
      channelId: 'vehicle_updates',
      titleEn: 'Test Vehicle Assignment',
      bodyEn: 'Vehicle update notifications are enabled for this device.',
      titleSi: 'පරීක්ෂණ වාහන පැවරීම',
      bodySi: 'මෙම උපාංගයට වාහන යාවත්කාලීන දැනුම්දීම් සක්‍රීයයි.',
      dedupeKey: `test:${caller.id}:${eventType}:${suffix}`,
      data: { test: 'true' },
    };
  }
  return {
    targetUserId: caller.id,
    eventType: 'security_alert',
    category: 'security_alerts',
    priority: 'high',
    channelId: 'security_alerts',
    titleEn: 'Test Security Alert',
    bodyEn: 'Security notifications are enabled for this device.',
    titleSi: 'පරීක්ෂණ ආරක්ෂක දැනුම්දීම',
    bodySi: 'මෙම උපාංගයට ආරක්ෂක දැනුම්දීම් සක්‍රීයයි.',
    dedupeKey: `test:${caller.id}:security_alert:${suffix}`,
    data: { test: 'true' },
  };
}

async function resolveDefinition(caller: Caller, payload: Record<string, unknown>): Promise<NotificationDefinition> {
  const eventType = String(payload.event_type ?? '').trim();
  const isTest = payload.test === true;

  if (isTest) {
    requireAdministrator(caller);
    if (!['insurance_expiry', 'vehicle_assigned', 'security_alert'].includes(eventType)) {
      throw new Error('Unsupported notification test');
    }
    return testDefinition(caller, eventType);
  }

  if (eventType === 'vehicle_assigned' || eventType === 'vehicle_updated') {
    requireAdministrator(caller);
    const vehicleId = String(payload.vehicle_id ?? '').trim();
    if (!vehicleId) throw new Error('vehicle_id required');
    const { data: vehicle, error } = await service
      .from('vehicles')
      .select('id,user_id,registration_number,owner_assigned_at,updated_at')
      .eq('id', vehicleId)
      .single();
    if (error || !vehicle) throw new Error('Vehicle not found');
    const requestedTarget = String(payload.target_user_id ?? '').trim();
    if (requestedTarget && requestedTarget !== vehicle.user_id) {
      throw new Error('Vehicle owner does not match target user');
    }
    const registration = vehicle.registration_number ?? 'A vehicle';
    const changedAt = vehicle.owner_assigned_at ?? vehicle.updated_at ?? new Date().toISOString();
    return {
      targetUserId: vehicle.user_id,
      eventType,
      category: 'vehicle_updates',
      priority: 'normal',
      channelId: 'vehicle_updates',
      titleEn: eventType === 'vehicle_assigned' ? 'Vehicle Assigned' : 'Vehicle Updated',
      bodyEn: eventType === 'vehicle_assigned'
        ? `${registration} has been assigned to your InsureDrive account.`
        : `${registration} has an important vehicle information update.`,
      titleSi: eventType === 'vehicle_assigned' ? 'වාහනය පවරා ඇත' : 'වාහනය යාවත්කාලීන කර ඇත',
      bodySi: eventType === 'vehicle_assigned'
        ? `${registration} වාහනය ඔබගේ InsureDrive ගිණුමට පවරා ඇත.`
        : `${registration} වාහනයේ වැදගත් තොරතුරු යාවත්කාලීන කර ඇත.`,
      vehicleId: vehicle.id,
      dedupeKey: `${eventType}:${vehicle.id}:${vehicle.user_id}:${changedAt}`,
    };
  }

  if (['policy_created', 'policy_updated', 'policy_renewed', 'policy_voided'].includes(eventType)) {
    requireOperationalPolicyRole(caller);
    const policyId = String(payload.policy_id ?? '').trim();
    if (!policyId) throw new Error('policy_id required');
    const { data: policy, error } = await service
      .from('insurance_policies')
      .select('id,user_id,vehicle_id,policy_number,policy_state,updated_at,vehicles(registration_number)')
      .eq('id', policyId)
      .single();
    if (error || !policy) throw new Error('Policy not found');
    const registration = (policy.vehicles as { registration_number?: string } | null)?.registration_number ?? 'Your vehicle';
    const labels: Record<string, [string, string, string, string]> = {
      policy_created: [
        'Insurance Policy Created',
        `${registration} insurance policy has been created.`,
        'රක්ෂණ ඔප්පුව සාදා ඇත',
        `${registration} වාහනය සඳහා රක්ෂණ ඔප්පුව සාදා ඇත.`,
      ],
      policy_updated: [
        'Insurance Policy Updated',
        `${registration} insurance policy has been updated.`,
        'රක්ෂණ ඔප්පුව යාවත්කාලීන කර ඇත',
        `${registration} වාහනයේ රක්ෂණ ඔප්පුව යාවත්කාලීන කර ඇත.`,
      ],
      policy_renewed: [
        'Policy Renewed Successfully',
        `${registration} insurance policy has been renewed.`,
        'රක්ෂණ ඔප්පුව සාර්ථකව අලුත් කර ඇත',
        `${registration} වාහනයේ රක්ෂණ ඔප්පුව අලුත් කර ඇත.`,
      ],
      policy_voided: [
        'Insurance Policy Status Updated',
        `${registration} insurance policy status has changed. Open InsureDrive for details.`,
        'රක්ෂණ ඔප්පු තත්ත්වය යාවත්කාලීන කර ඇත',
        `${registration} වාහනයේ රක්ෂණ ඔප්පු තත්ත්වය වෙනස් වී ඇත. විස්තර සඳහා InsureDrive විවෘත කරන්න.`,
      ],
    };
    const label = labels[eventType];
    return {
      targetUserId: policy.user_id,
      eventType,
      category: 'policy_updates',
      priority: eventType === 'policy_voided' ? 'high' : 'normal',
      channelId: eventType === 'policy_voided' ? 'security_alerts' : 'general_notifications',
      titleEn: label[0],
      bodyEn: label[1],
      titleSi: label[2],
      bodySi: label[3],
      policyId: policy.id,
      vehicleId: policy.vehicle_id,
      dedupeKey: `${eventType}:${policy.id}:${policy.updated_at ?? new Date().toISOString()}`,
    };
  }

  if (['security_alert', 'account_status_changed', 'access_changed', 'password_changed'].includes(eventType)) {
    requireAdministrator(caller);
    const targetUserId = String(payload.target_user_id ?? '').trim();
    if (!targetUserId) throw new Error('target_user_id required');
    const { data: target, error } = await service
      .from('profiles')
      .select('id,account_status,updated_at')
      .eq('id', targetUserId)
      .single();
    if (error || !target) throw new Error('Target user not found');

    const statusText = target.account_status === 'suspended'
      ? 'Your InsureDrive account has been suspended. Open the app for account information.'
      : target.account_status === 'inactive'
        ? 'Your InsureDrive account status has changed. Open the app for account information.'
        : 'An important account or security setting has changed.';
    const statusSi = target.account_status === 'suspended'
      ? 'ඔබගේ InsureDrive ගිණුම අත්හිටුවා ඇත. ගිණුම් තොරතුරු සඳහා යෙදුම විවෘත කරන්න.'
      : target.account_status === 'inactive'
        ? 'ඔබගේ InsureDrive ගිණුම් තත්ත්වය වෙනස් වී ඇත. තොරතුරු සඳහා යෙදුම විවෘත කරන්න.'
        : 'වැදගත් ගිණුම් හෝ ආරක්ෂක සැකසුමක් වෙනස් වී ඇත.';

    return {
      targetUserId,
      eventType,
      category: 'security_alerts',
      priority: 'high',
      channelId: 'security_alerts',
      titleEn: 'Security Alert',
      bodyEn: eventType === 'access_changed'
        ? 'Your InsureDrive access privileges have changed. Open the app to review your access.'
        : eventType === 'password_changed'
          ? 'Your InsureDrive password was changed. If this was not you, contact the Administrator immediately.'
          : statusText,
      titleSi: 'ආරක්ෂක දැනුම්දීම',
      bodySi: eventType === 'access_changed'
        ? 'ඔබගේ InsureDrive ප්‍රවේශ අවසර වෙනස් වී ඇත. ඔබගේ ප්‍රවේශය පරීක්ෂා කිරීමට යෙදුම විවෘත කරන්න.'
        : eventType === 'password_changed'
          ? 'ඔබගේ InsureDrive මුරපදය වෙනස් කර ඇත. මෙය ඔබ විසින් සිදු නොකළේ නම් වහාම පරිපාලකයා අමතන්න.'
          : statusSi,
      dedupeKey: `${eventType}:${targetUserId}:${target.updated_at ?? new Date().toISOString()}`,
    };
  }

  throw new Error('Unsupported notification event');
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  try {
    const caller = await requireOperationalUser(req);
    const payload = await req.json() as Record<string, unknown>;
    const definition = await resolveDefinition(caller, payload);

    const { data: target, error: targetError } = await service
      .from('profiles')
      .select('id,preferred_language')
      .eq('id', definition.targetUserId)
      .single();
    if (targetError || !target) return json({ error: 'Notification recipient not found' }, 404);

    const { data: preferences } = await service
      .from('notification_preferences')
      .select('insurance_reminders,vehicle_updates,policy_updates,security_alerts,general_notifications')
      .eq('user_id', definition.targetUserId)
      .maybeSingle();
    const preferenceKey = preferenceColumn(definition.category);
    if (preferences && preferences[preferenceKey] === false) {
      return json({ ok: true, skipped: 'disabled_by_user_preference', pushes_sent: 0 });
    }

    const useSinhala = isSinhala(target.preferred_language);
    const title = useSinhala ? definition.titleSi : definition.titleEn;
    const body = useSinhala ? definition.bodySi : definition.bodyEn;

    const historyRow = {
      user_id: definition.targetUserId,
      policy_id: definition.policyId ?? null,
      vehicle_id: definition.vehicleId ?? null,
      reminder_days: null,
      notification_type: definition.eventType,
      priority: definition.priority,
      title,
      body,
      data: {
        type: definition.eventType,
        ...(definition.policyId ? { policy_id: definition.policyId } : {}),
        ...(definition.vehicleId ? { vehicle_id: definition.vehicleId } : {}),
        ...(definition.data ?? {}),
      },
      dedupe_key: definition.dedupeKey ?? null,
      delivery_count: 0,
      sent_at: new Date().toISOString(),
    };

    const { data: history, error: historyError } = await service
      .from('notification_history')
      .insert(historyRow)
      .select('id')
      .single();
    if (historyError) {
      if (historyError.code === '23505') {
        return json({ ok: true, duplicate: true, pushes_sent: 0 });
      }
      return json({ error: historyError.message }, 400);
    }

    const { data: devices, error: tokenError } = await service
      .from('device_tokens')
      .select('id,token')
      .eq('user_id', definition.targetUserId)
      .eq('is_active', true);
    if (tokenError) return json({ error: tokenError.message }, 400);

    if (!devices?.length) {
      return json({ ok: true, history_id: history.id, pushes_sent: 0, no_active_devices: true });
    }

    const bearer = await firebaseAccessToken();
    let sent = 0;
    const errors: string[] = [];
    for (const device of devices) {
      try {
        const result = await sendFcm(bearer, device.token, definition, title, body);
        if (result.ok) {
          sent += 1;
          continue;
        }
        errors.push(`FCM ${result.status}: ${result.responseText}`);
        const invalid = result.status === 404 ||
          result.responseText.includes('UNREGISTERED') ||
          result.responseText.includes('registration-token-not-registered');
        if (invalid) {
          await service
            .from('device_tokens')
            .update({ is_active: false, updated_at: new Date().toISOString() })
            .eq('id', device.id);
        }
      } catch (error) {
        errors.push(error instanceof Error ? error.message : String(error));
      }
    }

    await service
      .from('notification_history')
      .update({ delivery_count: sent })
      .eq('id', history.id);

    return json({
      ok: errors.length === 0,
      history_id: history.id,
      pushes_sent: sent,
      errors: errors.slice(0, 5),
    }, errors.length === 0 ? 200 : 207);
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    const status = message.includes('Authentication') || message.includes('session')
      ? 401
      : message.includes('required') || message.includes('Unsupported') || message.includes('does not match')
        ? 400
        : 403;
    return json({ error: message }, status);
  }
});
