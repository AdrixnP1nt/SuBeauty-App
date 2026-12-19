drop policy if exists "Usuario actualiza su propio perfil" on public.profiles;
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid() and role = public.get_my_role());

grant execute on function public.increment_debt_reminder_count(uuid) to service_role;

update public.transactions
set category_id = (select id from public.expense_categories where name = '🎭 Cultura' limit 1)
where category_id = (select id from public.expense_categories where name = '🖼️ Cultura' limit 1)
  and exists (select 1 from public.expense_categories where name = '🎭 Cultura');

delete from public.expense_categories
where name = '🖼️ Cultura'
  and exists (select 1 from public.expense_categories where name = '🎭 Cultura');

update public.expense_categories
set name = '🎭 Cultura'
where name = '🖼️ Cultura';
