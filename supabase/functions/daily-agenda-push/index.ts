// Edge Function: notificacion diaria consolidada de la agenda (respaldo server-side).
// Deno. Usa SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY (secrets solo del lado servidor).
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
);

const DAYS = ['DOMINGO', 'LUNES', 'MARTES', 'MIERCOLES', 'JUEVES', 'VIERNES', 'SABADO'];

function pad(n: number): string {
  return String(n).padStart(2, '0');
}

Deno.serve(async () => {
  const tz = 'America/Asuncion';
  const now = new Date();
  const local = new Date(now.toLocaleString('en-US', { timeZone: tz }));
  const dayStart = new Date(now.toLocaleString('en-US', { timeZone: tz }));
  dayStart.setHours(0, 0, 0, 0);
  const dayEnd = new Date(dayStart);
  dayEnd.setDate(dayEnd.getDate() + 1);

  const { data: appts, error } = await supabase
    .from('appointments')
    .select('id, starts_at, clients(full_name)')
    .eq('status', 'scheduled')
    .gte('starts_at', dayStart.toISOString())
    .lt('starts_at', dayEnd.toISOString())
    .order('starts_at');

  if (error) return new Response(error.message, { status: 500 });

  const lines: string[] = [];
  for (const a of appts ?? []) {
    const t = new Date(a.starts_at);
    const lt = new Date(t.toLocaleString('en-US', { timeZone: tz }));
    lines.push(`    ${a.clients?.full_name ?? 'Clienta'} - horario ${pad(lt.getHours())}:${pad(lt.getMinutes())}`);
  }

  const title = `HOY ${DAYS[local.getDay()]} ${pad(local.getDate())}/${pad(local.getMonth() + 1)}/${local.getFullYear()} - Agendas`;
  const body = lines.length
    ? `${title}\nClientas:\n${lines.join('\n')}`
    : `${title}\nClientas:\n    Sin clientas agendadas hoy`;

  const { data: profiles } = await supabase
    .from('profiles')
    .select('push_token')
    .not('push_token', 'is', null)
    .eq('is_active', true)
    .in('role', ['admin', 'stylist']);

  const messages = (profiles ?? [])
    .filter((p: { push_token: string | null }) => !!p.push_token)
    .map((p: { push_token: string }) => ({ to: p.push_token, sound: 'default', title, body }));

  if (messages.length) {
    await fetch('https://exp.host/--/api/v2/push/send', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(messages),
    });
  }

  return new Response(JSON.stringify({ sent: messages.length }), {
    headers: { 'Content-Type': 'application/json' },
  });
});
