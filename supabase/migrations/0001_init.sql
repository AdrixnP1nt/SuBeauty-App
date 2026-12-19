-- SuBeautyAPP: esquema inicial, RLS, RPCs y seed.
-- Moneda: montos *_gs como bigint enteros (> 0). Zona horaria operativa: America/Asuncion.

create extension if not exists pgcrypto;

-- =============== Perfiles ===============
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role text not null default 'stylist' check (role in ('admin','stylist','client')),
  phone text,
  push_token text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- Helper de rol sin recursion en politicas sobre profiles.
create or replace function public.get_my_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid();
$$;

-- Trigger: crea profile al registrarse. El primer usuario del salón queda como admin.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, phone, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
    new.raw_user_meta_data>>'phone',
    case when (select count(*) from public.profiles) = 0 then 'admin' else 'stylist' end
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =============== Clientas ===============
create table public.clients (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete set null,
  full_name text not null,
  nickname text,
  phone text,
  notes text,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index clients_phone_idx on public.clients (phone);

-- =============== Servicios ===============
create table public.services (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  duration_minutes int not null default 30 check (duration_minutes > 0),
  price_gs bigint not null default 0 check (price_gs >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- =============== Citas ===============
create table public.appointments (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.clients(id) on delete cascade,
  stylist_id uuid references public.profiles(id) on delete set null,
  starts_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > starts_at),
  status text not null default 'scheduled'
    check (status in ('scheduled','completed','cancelled','no_show')),
  payment_status text not null default 'unpaid'
    check (payment_status in ('unpaid','paid','reminder','debt')),
  total_amount_gs bigint not null default 0 check (total_amount_gs >= 0),
  notes text,
  source text not null default 'salon_app' check (source in ('salon_app','client_app')),
  created_at timestamptz not null default now()
);
create index appointments_stylist_time_idx on public.appointments (stylist_id, starts_at);

create table public.appointment_services (
  id uuid primary key default gen_random_uuid(),
  appointment_id uuid not null references public.appointments(id) on delete cascade,
  service_id uuid not null references public.services(id) on delete restrict,
  price_snapshot_gs bigint not null check (price_snapshot_gs >= 0)
);

-- =============== Recordatorios y Deudas (antes de transactions por el FK debt_id) ===============
create table public.payment_reminders (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.clients(id) on delete cascade,
  appointment_id uuid references public.appointments(id) on delete set null,
  amount_gs bigint not null check (amount_gs > 0),
  note text,
  due_date date,
  status text not null default 'pending'
    check (status in ('pending','paid','converted_to_debt')),
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.debts (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.clients(id) on delete cascade,
  appointment_id uuid references public.appointments(id) on delete set null,
  original_amount_gs bigint not null check (original_amount_gs > 0),
  remaining_amount_gs bigint not null check (remaining_amount_gs >= 0),
  status text not null default 'open' check (status in ('open','partial','paid')),
  reminder_interval_days int not null default 3,
  next_reminder_at timestamptz,
  reminder_count int not null default 0,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index debts_open_idx on public.debts (status) where status <> 'paid';

-- =============== Finanzas ===============
create table public.expense_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  is_default boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('income','expense')),
  amount_gs bigint not null check (amount_gs > 0),
  category_id uuid references public.expense_categories(id) on delete set null,
  appointment_id uuid references public.appointments(id) on delete set null,
  debt_id uuid references public.debts(id) on delete set null,
  description text,
  device_recorded_at timestamptz not null,
  device_timezone text not null default 'America/Asuncion',
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index transactions_created_at_idx on public.transactions (created_at desc);
create index transactions_type_idx on public.transactions (type);

-- =============== RLS ===============
alter table public.profiles enable row level security;
alter table public.clients enable row level security;
alter table public.services enable row level security;
alter table public.appointments enable row level security;
alter table public.appointment_services enable row level security;
alter table public.expense_categories enable row level security;
alter table public.transactions enable row level security;
alter table public.payment_reminders enable row level security;
alter table public.debts enable row level security;

-- profiles
create policy profiles_read_own on public.profiles for select to authenticated using (id = auth.uid());
create policy profiles_read_staff on public.profiles for select to authenticated using (public.get_my_role() in ('admin','stylist'));
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid() and role = public.get_my_role());

-- clients: lectura para staff; escritura solo admin (Fase 1).
create policy clients_read_staff on public.clients for select to authenticated using (public.get_my_role() in ('admin','stylist'));
create policy clients_write_admin on public.clients for all to authenticated
  using (public.get_my_role() = 'admin') with check (public.get_my_role() = 'admin');
-- Fase 2: la clienta ve su propia ficha vinculada por telefono.
create policy clients_read_own_client on public.clients for select to authenticated using (user_id = auth.uid());

-- services: lectura para staff y clientas (solo activos); escritura solo admin.
create policy services_read_staff on public.services for select to authenticated using (public.get_my_role() in ('admin','stylist'));
create policy services_read_client on public.services for select to authenticated using (is_active and public.get_my_role() = 'client');
create policy services_write_admin on public.services for all to authenticated
  using (public.get_my_role() = 'admin') with check (public.get_my_role() = 'admin');

-- appointments: staff todo; clienta solo sus propias citas.
create policy appointments_read_staff on public.appointments for select to authenticated using (public.get_my_role() in ('admin','stylist'));
create policy appointments_write_staff on public.appointments for all to authenticated
  using (public.get_my_role() in ('admin','stylist')) with check (public.get_my_role() in ('admin','stylist'));
create policy appointments_read_own_client on public.appointments for select to authenticated using (
  client_id in (select id from public.clients where user_id = auth.uid())
);

-- appointment_services: mismo acceso que la cita padre.
create policy appt_services_read_staff on public.appointment_services for select to authenticated using (
  exists (select 1 from public.appointments a where a.id = appointment_id
    and (public.get_my_role() in ('admin','stylist')
      or a.client_id in (select id from public.clients where user_id = auth.uid())))
);
create policy appt_services_write_staff on public.appointment_services for all to authenticated
  using (public.get_my_role() in ('admin','stylist')) with check (public.get_my_role() in ('admin','stylist'));

-- expense_categories y transactions: solo staff.
create policy categories_staff on public.expense_categories for all to authenticated
  using (public.get_my_role() in ('admin','stylist')) with check (public.get_my_role() in ('admin','stylist'));
create policy transactions_staff on public.transactions for all to authenticated
  using (public.get_my_role() in ('admin','stylist')) with check (public.get_my_role() in ('admin','stylist'));

-- payment_reminders: solo staff.
create policy reminders_staff on public.payment_reminders for all to authenticated
  using (public.get_my_role() in ('admin','stylist')) with check (public.get_my_role() in ('admin','stylist'));

-- debts: staff todo; clienta solo lectura de las suyas.
create policy debts_read_staff on public.debts for select to authenticated using (public.get_my_role() in ('admin','stylist'));
create policy debts_write_staff on public.debts for all to authenticated
  using (public.get_my_role() in ('admin','stylist')) with check (public.get_my_role() in ('admin','stylist'));
create policy debts_read_own_client on public.debts for select to authenticated using (
  client_id in (select id from public.clients where user_id = auth.uid())
);

-- =============== RPCs ===============
-- Cita sin solapamiento para la misma peluquera (transaccional, con lock).
create or replace function public.book_appointment_safe(
  p_client_id uuid,
  p_stylist_id uuid,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_service_ids uuid[],
  p_notes text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_id uuid;
  v_total bigint := 0;
  v_svc record;
begin
  if public.get_my_role() not in ('admin','stylist') then
    raise exception 'No autorizado para agendar citas';
  end if;
  if p_ends_at <= p_starts_at then
    raise exception 'Horario invalido';
  end if;

  -- Bloquea la agenda de la peluquera para evitar doble reserva concurrente.
  perform 1 from public.profiles
    where id = p_stylist_id for update;

  if exists (
    select 1 from public.appointments
    where stylist_id = p_stylist_id
      and status = 'scheduled'
      and starts_at < p_ends_at
      and ends_at > p_starts_at
  ) then
    raise exception 'La peluquera ya tiene una cita en ese horario';
  end if;

  if p_service_ids is not null then
    for v_svc in select id, price_gs from public.services where id = any (p_service_ids) and is_active
    loop
      v_total := v_total + v_svc.price_gs;
    end loop;
  end if;

  insert into public.appointments (client_id, stylist_id, starts_at, ends_at, total_amount_gs, notes, source)
  values (p_client_id, p_stylist_id, p_starts_at, p_ends_at, v_total, p_notes, 'salon_app')
  returning id into v_id;

  if p_service_ids is not null then
    insert into public.appointment_services (appointment_id, service_id, price_snapshot_gs)
    select v_id, s.id, s.price_gs from public.services s where s.id = any (p_service_ids);
  end if;

  return v_id;
end;
$$;

-- Finalizar cita en 1 toque: paid crea ingreso real; reminder/debt crean Por Cobrar (nunca suman al Total Ganado).
-- p_amount_gs opcional: si la cita se agendo sin servicios (total 0), la UI confirma el monto final en Gs.
create or replace function public.complete_appointment(
  p_appointment_id uuid,
  p_payment_status text,
  p_amount_gs bigint default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  a public.appointments%rowtype;
  v_amount bigint;
begin
  if public.get_my_role() not in ('admin','stylist') then
    raise exception 'No autorizado';
  end if;
  if p_payment_status not in ('paid','reminder','debt') then
    raise exception 'Estado de pago invalido';
  end if;

  select * into a from public.appointments where id = p_appointment_id for update;
  if not found then raise exception 'Cita inexistente'; end if;

  v_amount := coalesce(nullif(p_amount_gs, 0), a.total_amount_gs);
  if v_amount is null or v_amount <= 0 then
    raise exception 'Defini el monto en Gs. para cerrar la cita';
  end if;

  update public.appointments
    set status = 'completed', payment_status = p_payment_status, total_amount_gs = v_amount
    where id = p_appointment_id;

  if p_payment_status = 'paid' then
    insert into public.transactions (type, amount_gs, appointment_id, description, device_recorded_at, created_by)
    values ('income', v_amount, a.id, 'Cobro de cita', now(), auth.uid());
  elsif p_payment_status = 'reminder' then
    insert into public.payment_reminders (client_id, appointment_id, amount_gs, note, created_by)
    values (a.client_id, a.id, v_amount, 'Pagara despues', auth.uid());
  else
    insert into public.debts (client_id, appointment_id, original_amount_gs, remaining_amount_gs,
      status, reminder_interval_days, next_reminder_at, created_by)
    values (a.client_id, a.id, v_amount, v_amount, 'open', 3,
      now() + interval '3 days', auth.uid());
  end if;
end;
$$;

-- Abono parcial/total de deuda: crea ingreso real y actualiza remaining/status atomicamente.
create or replace function public.apply_debt_payment(
  p_debt_id uuid,
  p_amount_gs bigint
) returns void
language plpgsql security definer set search_path = public as $$
declare
  d public.debts%rowtype;
begin
  if public.get_my_role() not in ('admin','stylist') then
    raise exception 'No autorizado';
  end if;
  if p_amount_gs is null or p_amount_gs <= 0 then
    raise exception 'El abono debe ser mayor a cero';
  end if;

  select * into d from public.debts where id = p_debt_id for update;
  if not found then raise exception 'Deuda inexistente'; end if;
  if d.status = 'paid' then raise exception 'La deuda ya esta saldada'; end if;
  if p_amount_gs > d.remaining_amount_gs then
    raise exception 'El abono excede el saldo pendiente';
  end if;

  insert into public.transactions (type, amount_gs, appointment_id, debt_id, description, device_recorded_at, created_by)
  values ('income', p_amount_gs, d.appointment_id, d.id, 'Abono de deuda', now(), auth.uid());

  update public.debts set
    remaining_amount_gs = d.remaining_amount_gs - p_amount_gs,
    status = case when d.remaining_amount_gs - p_amount_gs = 0 then 'paid' else 'partial' end,
    next_reminder_at = case when d.remaining_amount_gs - p_amount_gs = 0 then null
      else coalesce(next_reminder_at, now() + (reminder_interval_days || ' days')::interval) end
  where id = p_debt_id;
end;
$$;

-- Cobrar un recordatorio: crea ingreso real y lo marca pagado.
create or replace function public.settle_payment_reminder(p_reminder_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  r public.payment_reminders%rowtype;
begin
  if public.get_my_role() not in ('admin','stylist') then
    raise exception 'No autorizado'; end if;

  select * into r from public.payment_reminders where id = p_reminder_id for update;
  if not found then raise exception 'Recordatorio inexistente'; end if;
  if r.status <> 'pending' then raise exception 'El recordatorio ya fue procesado'; end if;

  insert into public.transactions (type, amount_gs, appointment_id, description, device_recorded_at, created_by)
  values ('income', r.amount_gs, r.appointment_id, 'Cobro de recordatorio', now(), auth.uid());

  update public.payment_reminders set status = 'paid' where id = p_reminder_id;
end;
$$;

-- Convertir recordatorio pendiente en deuda formal.
create or replace function public.convert_reminder_to_debt(p_reminder_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  r public.payment_reminders%rowtype;
begin
  if public.get_my_role() not in ('admin','stylist') then
    raise exception 'No autorizado'; end if;

  select * into r from public.payment_reminders where id = p_reminder_id for update;
  if not found then raise exception 'Recordatorio inexistente'; end if;
  if r.status <> 'pending' then raise exception 'El recordatorio ya fue procesado'; end if;

  insert into public.debts (client_id, appointment_id, original_amount_gs, remaining_amount_gs,
    status, reminder_interval_days, next_reminder_at, created_by)
  values (r.client_id, r.appointment_id, r.amount_gs, r.amount_gs, 'open', 3, now() + interval '3 days', auth.uid());

  update public.payment_reminders set status = 'converted_to_debt' where id = p_reminder_id;
end;
$$;

revoke all on function public.book_appointment_safe(uuid, uuid, timestamptz, timestamptz, uuid[], text) from public;
revoke all on function public.complete_appointment(uuid, text, bigint) from public;
revoke all on function public.apply_debt_payment(uuid, bigint) from public;
revoke all on function public.settle_payment_reminder(uuid) from public;
revoke all on function public.convert_reminder_to_debt(uuid) from public;
grant execute on function public.book_appointment_safe(uuid, uuid, timestamptz, timestamptz, uuid[], text) to authenticated;
grant execute on function public.complete_appointment(uuid, text, bigint) to authenticated;
grant execute on function public.apply_debt_payment(uuid, bigint) to authenticated;
grant execute on function public.settle_payment_reminder(uuid) to authenticated;
grant execute on function public.convert_reminder_to_debt(uuid) to authenticated;

-- =============== Seed ===============
insert into public.expense_categories (name, is_default) values
  ('Productos de peluqueria', true),
  ('Alquiler y servicios', true),
  ('Insumos y desechables', true),
  ('Mantenimiento y equipos', true),
  ('Otros', true)
on conflict (name) do nothing;
