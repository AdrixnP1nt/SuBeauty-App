import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { normalizeSingle, sendFcmMessages } from '../_shared/fcm.ts';

interface DebtRow {
  id: string;
  remaining_amount_gs: number;
  reminder_interval_days: number | null;
  clients: { full_name: string; user_id: string | null } | { full_name: string; user_id: string | null }[] | null;
}

interface ProfileTokenRow {
  push_token: string | null;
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
    console.error(JSON.stringify({ fn: 'debt-reminder-push', event: 'missing_env' }));
    return jsonResponse({ error: 'missing_env' }, 500);
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);
  const nowIso = new Date().toISOString();

  const { data: debts, error } = await supabase
    .from('debts')
    .select('id, remaining_amount_gs, reminder_interval_days, clients(full_name, user_id)')
    .in('status', ['open', 'partial'])
    .not('next_reminder_at', 'is', null)
    .lte('next_reminder_at', nowIso);

  if (error) {
    console.error(JSON.stringify({ fn: 'debt-reminder-push', event: 'debts_error', message: error.message }));
    return jsonResponse({ error: 'debts_query_failed' }, 500);
  }

  const rows = (debts ?? []) as unknown as DebtRow[];
  let sent = 0;
  let failed = 0;
  let skipped = 0;
  const errors: string[] = [];

  for (const d of rows) {
    const client = normalizeSingle(d.clients);
    const clientUserId = client?.user_id ?? null;

    if (clientUserId) {
      const { data: profile, error: profileError } = await supabase
        .from('profiles')
        .select('push_token')
        .eq('id', clientUserId)
        .maybeSingle();

      if (profileError) {
        failed++;
        errors.push(`profile_error_${d.id}`);
      } else {
        const token = (profile as ProfileTokenRow | null)?.push_token;
        if (token) {
          const result = await sendFcmMessages([
            {
              token,
              title: 'Recordatorio de pago',
              body: `Tienes un saldo pendiente de Gs. ${d.remaining_amount_gs}`,
            },
          ]);
          sent += result.sent;
          failed += result.failed;
          if (result.skipped) skipped++;
          errors.push(...result.errors);
        }
      }
    }

    const next = new Date();
    next.setDate(next.getDate() + (d.reminder_interval_days ?? 3));

    const { error: updateError } = await supabase
      .from('debts')
      .update({ next_reminder_at: next.toISOString() })
      .eq('id', d.id);

    if (updateError) {
      errors.push(`debt_update_${d.id}`);
    }

    const { error: rpcError } = await supabase.rpc('increment_debt_reminder_count', {
      p_debt_id: d.id,
    });

    if (rpcError) {
      errors.push(`debt_rpc_${d.id}`);
    }
  }

  console.log(JSON.stringify({
    fn: 'debt-reminder-push',
    event: 'completed',
    processed: rows.length,
    sent,
    failed,
    skipped,
    errors,
  }));

  return jsonResponse({
    processed: rows.length,
    sent,
    failed,
    skipped,
    errors,
  });
});
