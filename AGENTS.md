# AGENTS.md — SuBeautyAPP

Stack: **Flutter (Dart) + Supabase**. React Native/Expo eliminado completamente.

## Lectura obligatoria al iniciar
1. `.kiro/steering/producto.md` — estructura del repo, credenciales, build.
2. `.kiro/steering/reglas-negocio.md` — Gs., caja real, RPCs, finanzas, panel admin.
3. `.kiro/steering/codigo-y-seguridad.md` — fondo animado, providers, calidad Dart.

## Reglas no negociables
- Moneda `int` en Dart / `bigint` en DB. `formatGs()` en UI.
- `Scaffold` siempre `backgroundColor: Colors.transparent`.
- Turnos siempre vía `book_appointment_safe`.
- Nunca `service_role_key` en código Dart.
- Tras borrar datos: invalidar todos los providers afectados.

## Hooks activos (`.kiro/hooks/`)
- `secret-leak-guard.json` — PostToolUse en escrituras → detecta `service_role_key`.
- `workspace-health-check.json` — Stop → verifica estructura.

## Skills disponibles
- `subeauty-modulo-builder` — reglas de implementación por módulo.
- `supabase-db-workflow` — esquema, RPCs, tablas, edge functions.
