import { createClient } from 'npm:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const url = Deno.env.get('SUPABASE_URL')!;
const serviceRole = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const service = createClient(url, serviceRole, {
  auth: { persistSession: false, autoRefreshToken: false },
});

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function dispatchSecurityNotification(req: Request, targetUserId: string) {
  try {
    const authorization = req.headers.get('Authorization') ?? '';
    const apikey = req.headers.get('apikey') ?? '';
    await fetch(`${url}/functions/v1/send-push-notification`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: authorization,
        ...(apikey ? { apikey } : {}),
      },
      body: JSON.stringify({
        event_type: 'account_status_changed',
        target_user_id: targetUserId,
      }),
    });
  } catch (_) {
    // Account administration must succeed even when push transport is offline.
  }
}

async function requireAdministrator(req: Request) {
  const authorization = req.headers.get('Authorization') ?? '';
  const token = authorization.replace(/^Bearer\s+/i, '').trim();
  if (!token) throw new Error('Authentication required');

  const { data: authData, error: authError } = await service.auth.getUser(token);
  if (authError || !authData.user) throw new Error('Invalid session');

  const { data: profile, error: profileError } = await service
    .from('profiles')
    .select('id, role, is_active, account_status')
    .eq('id', authData.user.id)
    .single();
  if (profileError || !profile) throw new Error('Profile not found');
  if (!profile.is_active || profile.account_status !== 'active' || profile.role !== 'administrator') {
    throw new Error('Administrator access required');
  }
  return { user: authData.user, role: profile.role as string };
}

async function hasPermission(userId: string, role: string, permissionKey: string) {
  const { data: override } = await service
    .from('user_permissions')
    .select('allowed')
    .eq('user_id', userId)
    .eq('permission_key', permissionKey)
    .maybeSingle();
  if (override) return override.allowed === true;

  const { data: base } = await service
    .from('role_permissions')
    .select('allowed')
    .eq('role', role)
    .eq('permission_key', permissionKey)
    .maybeSingle();
  return base?.allowed === true;
}

async function audit(
  actorUserId: string,
  action: string,
  targetUserId: string | null,
  metadata: Record<string, unknown> = {},
) {
  await service.from('audit_logs').insert({
    actor_user_id: actorUserId,
    target_user_id: targetUserId,
    action,
    entity_type: 'profile',
    entity_id: targetUserId,
    metadata,
  });
}

async function ensureAnotherActiveAdministrator(targetUserId: string) {
  const { data: target, error } = await service
    .from('profiles')
    .select('role, is_active, account_status')
    .eq('id', targetUserId)
    .single();
  if (error || !target) throw new Error('User not found');

  if (target.role !== 'administrator' || !target.is_active || target.account_status !== 'active') {
    return target;
  }

  const { count, error: countError } = await service
    .from('profiles')
    .select('id', { count: 'exact', head: true })
    .eq('role', 'administrator')
    .eq('is_active', true)
    .eq('account_status', 'active');
  if (countError) throw new Error(countError.message);
  if ((count ?? 0) <= 1) {
    throw new Error('At least one active Administrator account must remain in the system.');
  }
  return target;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  try {
    const caller = await requireAdministrator(req);
    const callerUser = caller.user;
    const body = await req.json();
    const action = String(body.action ?? '');

    if (action === 'create_user') {
      if (!(await hasPermission(callerUser.id, caller.role, 'create_users'))) {
        return json({ error: 'You do not have permission to create users' }, 403);
      }
      const email = String(body.email ?? '').trim().toLowerCase();
      const password = String(body.password ?? '');
      const fullName = String(body.full_name ?? '').trim();
      const phone = String(body.phone ?? '').trim();
      const role = String(body.role ?? 'vehicle_owner');
      const province = String(body.province ?? 'Western');
      const district = String(body.district ?? 'Colombo');

      if (!email.includes('@')) return json({ error: 'Valid email required' }, 400);
      if (password.length < 8) {
        return json({ error: 'Password must contain at least 8 characters' }, 400);
      }
      if (!['vehicle_owner', 'insurance_officer'].includes(role)) {
        return json({ error: 'New accounts may only be Vehicle Owner or Insurance Officer' }, 400);
      }

      const { data, error } = await service.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
        user_metadata: { full_name: fullName, phone, province, district },
      });
      if (error || !data.user) {
        return json({ error: error?.message ?? 'Unable to create user' }, 400);
      }

      const { error: profileError } = await service
        .from('profiles')
        .update({
          email,
          full_name: fullName,
          phone,
          province,
          district,
          role,
          is_active: true,
          account_status: 'active',
          updated_at: new Date().toISOString(),
        })
        .eq('id', data.user.id);
      if (profileError) return json({ error: profileError.message }, 400);

      await audit(callerUser.id, 'USER_CREATED', data.user.id, { role });
      return json({ ok: true, user_id: data.user.id });
    }

    if (action === 'set_status' || action === 'set_active') {
      if (!(await hasPermission(callerUser.id, caller.role, 'manage_user_status'))) {
        return json({ error: 'You do not have permission to change account status' }, 403);
      }
      const userId = String(body.user_id ?? '');
      const status = action === 'set_active'
        ? (body.active === true ? 'active' : 'inactive')
        : String(body.status ?? '');

      if (!userId) return json({ error: 'User id required' }, 400);
      if (!['active', 'inactive', 'suspended'].includes(status)) {
        return json({ error: 'Invalid account status' }, 400);
      }
      if (userId === callerUser.id && status !== 'active') {
        return json({ error: 'You cannot disable your own administrator account' }, 400);
      }

      const target = status === 'active'
        ? (await service.from('profiles').select('role, account_status').eq('id', userId).single()).data
        : await ensureAnotherActiveAdministrator(userId);
      if (!target) return json({ error: 'User not found' }, 404);

      const { error: profileUpdateError } = await service
        .from('profiles')
        .update({
          account_status: status,
          is_active: status === 'active',
          updated_at: new Date().toISOString(),
        })
        .eq('id', userId);
      if (profileUpdateError) return json({ error: profileUpdateError.message }, 400);

      // Send the status/security notice before disabling tokens so a suspended
      // account can still receive the final privacy-safe account-status alert.
      await dispatchSecurityNotification(req, userId);

      if (status !== 'active') {
        await service
          .from('device_tokens')
          .update({ is_active: false, updated_at: new Date().toISOString() })
          .eq('user_id', userId);
      }

      const event = status === 'active'
        ? 'ACCOUNT_ACTIVATED'
        : status === 'suspended'
          ? 'ACCOUNT_SUSPENDED'
          : 'ACCOUNT_DEACTIVATED';
      await audit(callerUser.id, event, userId, { account_status: status });
      return json({ ok: true, status });
    }

    return json({ error: 'Unsupported action' }, 400);
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    const status = message.includes('Authentication') || message.includes('session') ? 401 : 403;
    return json({ error: message }, status);
  }
});
