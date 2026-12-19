import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { normalizeSingle, sendFcmMessages } from '../_shared/fcm.ts';

const TZ = 'America/Asuncion';
const TZ_OFFSET = '-03:00';
const DAYS = ['DOMINGO', 'LUNES', 'MARTES', 'MIERCOLES', 'JUEVES', 'VIERNES', 'SABADO'];

interface AppointmentRow {
  id: string;
  starts_at: string;
  clients: { full_name: string } | { full_name: string }[] | null;
}

interface ProfileTokenRow {
  push_token: string | null;
}

function getLocalParts(date: Date): {
  year: string;
  month: string;
  day: string;
  hour: string;
  minute: string;
  weekday: number;
} {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: TZ,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
    weekday: 'short',
  }).formatToParts(date);

  const map = Object.fromEntries(parts.map((p) => [p.type, p.value]));
  const weekdayMap: Record<string, number> = {
    Sun: 0,
    Mon: 1,
    Tue: 2,
    Wed: 3,
    Thu: 4,
    Fri: 5,
    Sat: 6,
  };

  return {
    year: map.year,
    month: map.month,
    day: map.day,
    hour: map.hour,
    minute: map.minute,
    weekday: weekdayMap[map.weekday] ?? 0,
  };
}

function jsonResponse(payload: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

Deno.serve(async () => {
  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !serviceRoleKey) {
    console.error(JSON.stringify({ fn: 'daily-agenda-push', event: 'missing_env' }));
    return jsonResponse({ error: 'missing_env' }, 500);
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);
  const nowParts = getLocalParts(new Date());
  const dayStart = new Date(`${nowParts.year}-${nowParts.month}-${nowParts.day}T00:00:00${TZ_OFFSET}`);
  const dayEnd = new Date(dayStart.getTime() + 86_400_000);

  const { data: appts, error } = await supabase
    .from('appointments')
    .select('id, starts_at, clients(full_name)')
    .eq('status', 'scheduled')
    .gte('starts_at', dayStart.toISOString())
    .lt('starts_at', dayEnd.toISOString())
    .order('starts_at');

  if (error) {
    console.error(JSON.stringify({ fn: 'daily-agenda-push', event: 'appointments_error', message: error.message }));
    return jsonResponse({ error: 'appointments_query_failed' }, 500);
  }

  const rows = (appts ?? []) as unknown as AppointmentRow[];
  const lines = rows.map((a) => {
    const t = getLocalParts(new Date(a.starts_at));
    const client = normalizeSingle(a.clients);
    return `    ${client?.full_name ?? 'Clienta'} - horario ${t.hour}:${t.minute}`;
  });

  const title = `HOY ${DAYS[nowParts.weekday]} ${nowParts.day}/${nowParts.month}/${nowParts.year} - Agendas`;
  const body = lines.length > 0
    ? `${title}\nClientas:\n${lines.join('\n')}`
    : `${title}\nClientas:\n    Sin clientas agendadas hoy`;

  const { data: profiles, error: profilesError } = await supabase
    .from('profiles')
    .select('push_token')
    .not('push_token', 'is', null)
    .eq('is_active', true)
    .in('role', ['admin', 'stylist']);

  if (profilesError) {
    console.error(JSON.stringify({ fn: 'daily-agenda-push', event: 'profiles_error', message: profilesError.message }));
    return jsonResponse({ error: 'profiles_query_failed' }, 500);
  }

  const tokens = ((profiles ?? []) as ProfileTokenRow[])
    .map((p) => p.push_token)
    .filter((token): token is string => typeof token === 'string' && token.length > 0);

  const result = await sendFcmMessages(tokens.map((token) => ({ token, title, body })));

  console.log(JSON.stringify({
    fn: 'daily-agenda-push',
    event: 'completed',
    appointments: rows.length,
    targets: tokens.length,
    sent: result.sent,
    failed: result.failed,
    skipped: result.skipped,
    errors: result.errors,
  }));

  return jsonResponse({
    appointments: rows.length,
    sent: result.sent,
    failed: result.failed,
    skipped: result.skipped,
    errors: result.errors,
  });
});
