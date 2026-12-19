-- SuBeautyAPP: cron y push server-side (respaldo Fase 2).
-- Requiere pg_cron/pg_net habilitados en el proyecto Supabase y las Edge Functions desplegadas.

create extension if not exists pg_cron;
create extension if not exists pg_net;

-- Programa daily-agenda-push a las 07:30 America/Asuncion (UTC 10:30, sin DST).
-- Descomentar tras desplegar Edge Functions y configurar app.service_role_key o Vault:
-- select cron.schedule(
--   'subeauty-daily-agenda-push',
--   '30 10 * * *',
--   $$
--   select net.http_post(
--     url := 'https://jmkplkfmhkotiuhxzwoj.supabase.co/functions/v1/daily-agenda-push',
--     headers := jsonb_build_object('Authorization', 'Bearer ' || current_setting('app.service_role_key', true)),
--     body := '{}'::jsonb
--   );
--   $$
-- );

-- Programa debt-reminder-push diario (11:00 UTC = 08:00 America/Asuncion).
-- select cron.schedule(
--   'subeauty-debt-reminder-push',
--   '0 11 * * *',
--   $$
--   select net.http_post(
--     url := 'https://jmkplkfmhkotiuhxzwoj.supabase.co/functions/v1/debt-reminder-push',
--     headers := jsonb_build_object('Authorization', 'Bearer ' || current_setting('app.service_role_key', true)),
--     body := '{}'::jsonb
--   );
--   $$
-- );

-- Indice de soporte para debt-reminder-push (deudas con recordatorio vencido).
create index if not exists debts_next_reminder_idx
  on public.debts (next_reminder_at)
  where status in ('open','partial') and next_reminder_at is not null;
