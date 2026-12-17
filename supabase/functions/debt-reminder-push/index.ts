// Edge Function: recordatorios periodicos de deudas (Fase 2).
// Deno. Secretos solo del lado servidor.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
);

const tz = 'America/Asuncion';

Deno.serve(async () => {
  const nowIso = new Date().toISOString();

  const { data: debts, error } = await supabase
    .from('debts')
    .select('id, remaining_amount_gs, reminder_interval_days, clients(full_name, user_id)')
    .in('status', ['open', 'partial'])
    .not('next_reminder_at', 'is', null)
    .lte('next_reminder_at', nowIso);

  if (error) return new Response(error.message, { status: 500 });

  let sent = 0;
  for (const d of debts ?? []) {
    const clientUserId = (d.clients as { user_id: string | null } | null)?.user_id;
    if (clientUserId) {
      const { data: profile } = await supabase
        .from('profiles')
        .select('push_token')
        .eq('id', clientUserId)
        .maybeSingle();
      const token = (profile as { push_token: string | null } | null)?.push_token;
      if (token) {
        await fetch('https://exp.host/--/api/v2/push/send', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            to: token,
            sound: 'default',
            title: 'Recordatorio de pago',
            body: `Tienes un saldo pendiente de Gs. ${d.remaining_amount_gs}`,
          }),
        });
        sent++;
      }
    }

    const next = new Date();
    next.setDate(next.getDate() + (d.reminder_interval_days ?? 3));
    await supabase
      .from('debts')
      .update({ next_reminder_at: next.toISOString() })
      .eq('id', d.id);
    await supabase.rpc('increment_debt_reminder_count', { p_debt_id: d.id });
  }

  void tz;
  return new Response(JSON.stringify({ processed: (debts ?? []).length, sent }), {
    headers: { 'Content-Type': 'application/json' },
  });
});
