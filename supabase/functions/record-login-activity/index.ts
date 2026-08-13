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

const allowedEvents = new Set([
  'login_success',
  'login_failed',
  'logout',
  'session_restored',
  'password_reset_requested',
  'account_suspended_login_attempt',
]);

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

function clean(value: unknown, max = 300): string | null {
  const text = String(value ?? '').trim();
  return text ? text.slice(0, max) : null;
}

function clientInfo(req: Request) {
  const ua = req.headers.get('user-agent') ?? '';
  const uaLower = ua.toLowerCase();
  const browser = ua.includes('Edg/') ? 'Edge'
    : ua.includes('Chrome/') ? 'Chrome'
    : ua.includes('Firefox/') ? 'Firefox'
    : ua.includes('Safari/') && !ua.includes('Chrome/') ? 'Safari'
    : null;
  const platform = uaLower.includes('android') ? 'Android'
    : /iphone|ipad|ipod/.test(uaLower) ? 'iOS'
    : uaLower.includes('windows') ? 'Windows'
    : uaLower.includes('mac os') ? 'macOS'
    : uaLower.includes('linux') ? 'Linux'
    : null;
  const deviceType = /mobile|android|iphone|ipad|ipod/.test(uaLower) ? 'Mobile' : 'Desktop/Web';
  const forwarded = req.headers.get('cf-connecting-ip') ?? req.headers.get('x-forwarded-for');
  const ip = forwarded?.split(',')[0]?.trim().slice(0, 80) ?? null;
  return { ua: ua.slice(0, 500), browser, platform, deviceType, ip };
}

async function optionalUser(req: Request) {
  const authorization = req.headers.get('Authorization') ?? '';
  const token = authorization.replace(/^Bearer\s+/i, '').trim();
  if (!token) return null;
  const { data, error } = await service.auth.getUser(token);
  return error ? null : data.user;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  try {
    const body = await req.json();
    const eventType = clean(body.event_type, 60) ?? '';
    if (!allowedEvents.has(eventType)) return json({ error: 'Unsupported event type' }, 400);

    const user = await optionalUser(req);
    if (!user && !['login_failed', 'password_reset_requested'].includes(eventType)) {
      return json({ error: 'Authenticated session required for this event' }, 401);
    }

    const info = clientInfo(req);
    const attemptedEmail = clean(body.attempted_email, 254)?.toLowerCase() ?? user?.email?.toLowerCase() ?? null;
    const failureReason = clean(body.failure_reason, 160);

    // Public failed-login logging is deliberately rate-limited to reduce forged/noisy records.
    if (!user && eventType === 'login_failed') {
      const since = new Date(Date.now() - 60_000).toISOString();
      let query = service.from('login_activity').select('id', { count: 'exact', head: true }).gte('occurred_at', since);
      if (attemptedEmail) query = query.eq('attempted_email', attemptedEmail);
      if (info.ip) query = query.eq('ip_address', info.ip);
      const { count } = await query;
      if ((count ?? 0) >= 10) return json({ ok: true, rate_limited: true });
    }

    const success = eventType === 'login_success' || eventType === 'logout' || eventType === 'session_restored'
      ? true
      : body.success === true;

    const { error } = await service.from('login_activity').insert({
      user_id: user?.id ?? null,
      attempted_email: attemptedEmail,
      event_type: eventType,
      success,
      ip_address: info.ip,
      user_agent: info.ua || null,
      device_type: info.deviceType,
      platform: info.platform,
      browser: info.browser,
      failure_reason: success ? null : failureReason,
    });
    if (error) return json({ error: error.message }, 400);

    if (user) {
      await service.from('profiles').update({ last_activity_at: new Date().toISOString() }).eq('id', user.id);
    }

    return json({ ok: true });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : String(error) }, 400);
  }
});
