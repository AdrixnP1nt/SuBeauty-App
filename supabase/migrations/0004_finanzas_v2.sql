-- SuBeautyAPP: extensión del módulo finanzas
-- Cuentas múltiples, transferencias, notas y categorías con emoji.

-- ── Cuentas financieras ────────────────────────────────────────────────────
create table if not exists public.fin_accounts (
  id uuid primary key default gen_random_uuid(),
  created_by uuid references public.profiles(id) on delete set null,
  name text not null,
  type text not null default 'cash' check (type in ('cash','bank','card')),
  balance_gs bigint not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.fin_accounts enable row level security;
drop policy if exists fin_accounts_staff on public.fin_accounts;
create policy fin_accounts_staff on public.fin_accounts for all to authenticated
  using (public.get_my_role() in ('admin','stylist'))
  with check (public.get_my_role() in ('admin','stylist'));

-- Seed cuentas por defecto
insert into public.fin_accounts (name, type)
select name, type from (values
  ('Efectivo', 'cash'),
  ('Cuenta bancaria', 'bank'),
  ('Tarjeta de crédito', 'card')
) as v(name, type)
where not exists (select 1 from public.fin_accounts where fin_accounts.name = v.name);

-- ── Notas libres ────────────────────────────────────────────────────────────
create table if not exists public.fin_notes (
  id uuid primary key default gen_random_uuid(),
  created_by uuid references public.profiles(id) on delete set null,
  title text,
  body text,
  date date not null default current_date,
  color text default '#B8925A',
  pinned boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.fin_notes enable row level security;
drop policy if exists fin_notes_staff on public.fin_notes;
create policy fin_notes_staff on public.fin_notes for all to authenticated
  using (public.get_my_role() in ('admin','stylist'))
  with check (public.get_my_role() in ('admin','stylist'));

-- ── Extender transactions con nuevas columnas ──────────────────────────────
alter table public.transactions
  add column if not exists account_id uuid references public.fin_accounts(id) on delete set null,
  add column if not exists to_account_id uuid references public.fin_accounts(id) on delete set null,
  add column if not exists tag text;

-- Permitir type = 'transfer' además de income/expense
alter table public.transactions drop constraint if exists transactions_type_check;
alter table public.transactions add constraint transactions_type_check
  check (type in ('income','expense','transfer'));

-- Para transferencias el amount_gs puede ser 0 si se anula, pero la restricción
-- existente (> 0) se mantiene para income y expense.
-- Las transferencias entre cuentas no afectan el P&L del salón.

-- ── Categorías con emoji y seed completo ───────────────────────────────────
insert into public.expense_categories (name, is_default)
select name, true from (values
  ('🍔 Comida'),
  ('🎉 Entretenimiento'),
  ('🚌 Transporte'),
  ('🎭 Cultura'),
  ('🛋️ Mantenimiento del hogar'),
  ('👕 Ropa'),
  ('💄 Productos de belleza'),
  ('🏥 Salud'),
  ('📚 Educación'),
  ('🎁 Regalos'),
  ('💈 Productos de peluquería'),
  ('🏠 Alquiler y servicios'),
  ('🧴 Insumos y desechables'),
  ('🔧 Mantenimiento y equipos'),
  ('📦 Otros')
) as v(name)
where not exists (select 1 from public.expense_categories where expense_categories.name = v.name);
