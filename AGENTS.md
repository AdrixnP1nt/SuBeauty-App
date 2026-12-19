# AGENTS.md — SuBeautyAPP

Stack: **Flutter (Dart) + Supabase**. React Native/Expo eliminado completamente.

## Arranque Obligatorio
1. `PROMPT_ARQUITECTURA.md` — especificación completa del producto, DB y fases.
2. `.kiro/steering/reglas-negocio.md` — reglas de moneda, caja real, máquina de estados.
3. `.kiro/steering/codigo-y-seguridad.md` — build, credenciales, calidad de código Dart.

## Reglas No Negociables
- **Nunca** incluir `service_role_key` en código Dart o repositorio.
- **Moneda:** Guaraníes (`Gs.`) sin decimales. `int` en Dart, `bigint` en DB.
- **Caja Real vs Por Cobrar:** recordatorios y deudas no suman al Balance Neto.
- **Turnos:** siempre via RPC `book_appointment_safe`.
- **Build:** `flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`

## Configuración Kiro (`.kiro/`)
- **Steering:** `producto.md`, `reglas-negocio.md`, `codigo-y-seguridad.md`, `reglas-agente.md`.
- **Hooks:** `secret-leak-guard.json` (PostToolUse), `workspace-health-check.json` (Stop).
- **SQL:** migraciones en `supabase/migrations/` siguen siendo válidas.
