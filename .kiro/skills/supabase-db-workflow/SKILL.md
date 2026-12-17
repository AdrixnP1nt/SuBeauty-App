---
name: supabase-db-workflow
description: >-
  Procedimiento para trabajar con el esquema PostgreSQL de SuBeautyAPP, políticas RLS,
  RPC book_appointment_safe y Edge Functions de notificaciones (pg_cron).
---

# Skill: Flujo de Base de Datos y Backend Supabase

Usa esta skill cuando trabajes con migraciones SQL, RLS, RPCs o Edge Functions en `supabase/`.

## Reglas del Esquema
1. **Integridad de montos:** todo campo monetario termina en `_gs` y usa tipo `bigint` (`>= 0` o `> 0`).
2. **Seguridad RLS:**
   - Toda tabla nueva debe incluir `alter table ... enable row level security;`.
   - Usar `public.get_my_role()` para evitar recursión en políticas sobre `profiles`.
   - En Fase 2, `client` solo accede a registros donde `clients.user_id = auth.uid()`.
3. **Creación de citas sin doble reserva:**
   - Llamar siempre a `supabase.rpc('book_appointment_safe', { ... })` en lugar de `insert` directo cuando se agenda un turno.
4. **Notificaciones Programadas (Fase 2):**
   - `daily-agenda-push`: Edge Function invocada por `pg_cron` a las 07:30 (`America/Asuncion`).
   - `debt-reminder-push`: Edge Function diaria que busca `debts` con `status IN ('open','partial')` y `next_reminder_at <= now()`, envía Push vía Expo Push API (`https://exp.host/--/api/v2/push/send`) y actualiza `next_reminder_at`.
