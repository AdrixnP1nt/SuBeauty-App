---
name: supabase-db-workflow
description: >-
  Flujo para migraciones PostgreSQL, RLS, RPCs y Edge Functions (Deno + pg_cron) en SuBeautyAPP.
---

# Skill: Base de Datos y Backend Supabase

1. **Esquema (`supabase/migrations/`):**
   - Montos siempre sufijo `_gs` y tipo `bigint` (`>= 0` o `> 0`).
   - Migraciones numeradas secuencialmente (`0006_...sql`).
2. **Seguridad RLS:**
   - Toda tabla nueva incluye `alter table ... enable row level security;`.
   - Usar `public.get_my_role()` para evitar recursión en `profiles`.
   - Solo `admin` administra `clients`, `services` y `admin_delete_all(table)`.
3. **RPCs obligatorias:**
   - `book_appointment_safe` (anti-solapamiento).
   - `complete_appointment(id, status, amount_gs?)`.
   - `apply_debt_payment(debt_id, amount_gs)`.
   - `settle_payment_reminder(reminder_id)`.
   - `convert_reminder_to_debt(reminder_id)`.
4. **Edge Functions (`supabase/functions/`):**
   - `daily-agenda-push` (07:30 `America/Asuncion`, formato exacto).
   - `debt-reminder-push` (deudas `open`/`partial`).
   - Logs JSON estructurados sin secretos ni PII innecesaria.
5. **Seguridad cliente:** nunca exponer `service_role_key` fuera de Edge Functions/entorno seguro.
