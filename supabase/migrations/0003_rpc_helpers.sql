-- Helper usado por debt-reminder-push para contar recordatorios enviados.
create or replace function public.increment_debt_reminder_count(p_debt_id uuid) returns void
language sql security definer set search_path = public as $$
  update public.debts set reminder_count = reminder_count + 1 where id = p_debt_id;
$$;
revoke all on function public.increment_debt_reminder_count(uuid) from public;
grant execute on function public.increment_debt_reminder_count(uuid) to service_role;
