# SuBeautyAPP

App móvil para peluquería/salón en Guaraníes (`Gs.`). React Native + Expo (TypeScript estricto) + Supabase (RLS, RPCs, Edge Functions).

## Estructura
- `apps/salon-app` — Fase 1: app de peluquera/admin (expo-router: `(auth)`, `(tabs)`).
- `packages/shared` — tipos DB y utilidades `Gs.` compartidas (Fase 1 y 2).
- `supabase/migrations` — esquema, RLS, RPCs (`book_appointment_safe`, `complete_appointment`, `apply_debt_payment`, `settle_payment_reminder`, `convert_reminder_to_debt`), seed y cron (comentado hasta desplegar Edge Functions).
- `supabase/functions` — `daily-agenda-push` y `debt-reminder-push`.

## Puesta en marcha
1. Aplicar migraciones en orden (`0001`, `0002`, `0003`) en el proyecto Supabase (SQL Editor o `supabase db push`).
2. Copiar `.env.example` a `apps/salon-app/.env` con `EXPO_PUBLIC_SUPABASE_URL` y `EXPO_PUBLIC_SUPABASE_ANON_KEY` (publishable key; nunca `sb_secret_...`).
3. Instalar: `npm install` en la raíz (workspaces).
4. Ejecutar la app: `npm start --workspace @subeauty/salon-app`.

El primer usuario registrado queda con rol `admin` (trigger `handle_new_user`).

## Verificaciones
- `npm run check:secrets` — detecta claves privadas expuestas en `apps/` o `packages/`.
- `npm run typecheck` — TypeScript estricto de shared y salon-app.

Reglas de negocio detalladas: `PROMPT_ARQUITECTURA.md`, `.kiro/steering/` y `.agents/rules/`.
