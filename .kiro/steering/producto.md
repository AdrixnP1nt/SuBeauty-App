# SuBeautyAPP — Contexto del Producto

**SuBeautyAPP** es una app móvil a medida para la gestión operativa, financiera, de turnos y cobranzas de una peluquería que opera en **Guaraníes (Gs.)**. Stack: **React Native + Expo (TypeScript estricto) + Supabase (PostgreSQL, RLS, Auth, pg_cron, Edge Functions)**.

## Estructura del repositorio
```text
apps/salon-app/        # Fase 1: app de la peluquera y admin (expo-router: (auth), (tabs))
apps/client-app/       # Fase 2: app descargable para clientas
packages/shared/       # Tipos TS, formateo Gs., validadores Zod compartidos
supabase/migrations/   # SQL versionado: tablas, RLS, RPCs, crons
supabase/functions/    # Edge Functions (daily-agenda-push, debt-reminder-push)
```

## Documentos maestros (leer antes de implementar)
- Especificación completa de producto, DB y fases: `PROMPT_ARQUITECTURA.md` (raíz).
- Plantillas base de código: `.agents/templates/` (`screen-template.tsx`, `supabase-hook-template.ts`, `currency-gs.ts`).
- Scripts de verificación: `.agents/scripts/check-secrets.ps1` y `.agents/scripts/verify-workspace.ps1`.

## Reglas no negociables
- **Moneda:** Guaraníes (`Gs.`) sin decimales. Montos como `bigint` / `number` entero; UI con formato `Gs. 150.000`.
- **Caja Real vs Por Cobrar:** recordatorios y deudas NO suman al "Total Ganado" hasta existir un pago real (`transactions.type = 'income'`).
- **Seguridad:** nunca `sb_secret_...` en el cliente móvil; solo `EXPO_PUBLIC_SUPABASE_URL` y `EXPO_PUBLIC_SUPABASE_ANON_KEY`. RLS en toda tabla.
- **Sesión:** `expo-secure-store` como storage adapter con `persistSession: true` y `autoRefreshToken: true`.
- **Zona horaria:** `America/Asuncion`; guardar `timestamptz` y capturar `device_recorded_at` del dispositivo.
- **Turnos:** crear citas siempre vía RPC `book_appointment_safe` (previene solapamientos); nunca insert directo.
- **Home operativo:** la pestaña `Inicio` es operativa del salón (turnos de hoy, recordatorios, acciones rápidas), no el dashboard contable. El dashboard vive en la pestaña `Finanzas`.
