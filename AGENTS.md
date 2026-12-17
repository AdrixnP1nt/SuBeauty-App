# AGENTS.md — SuBeautyAPP

Este repositorio contiene **SuBeautyAPP**, una aplicación móvil a medida para peluquería y salón de belleza (operación en Guaraníes `Gs.`, React Native + Expo + TypeScript + Supabase).

## Arranque Obligatorio para Cualquier Agente
Antes de proponer o escribir código, lee en orden:
1. [PROMPT_ARQUITECTURA.md](./PROMPT_ARQUITECTURA.md) — Especificación maestra del producto, DB y fases.
2. [.agents/rules/01-arquitectura-y-negocio.md](./.agents/rules/01-arquitectura-y-negocio.md) — Reglas de negocio y moneda (`Gs.`).
3. [.agents/rules/02-codigo-y-seguridad.md](./.agents/rules/02-codigo-y-seguridad.md) — Estándares de código, RLS y manejo de llaves.
4. Skills disponibles en `.agents/skills/` y plantillas en `.agents/templates/`.

## Reglas No Negociables
- **Nunca** incluir `sb_secret_...` en el código de la app móvil ni en `.env` del cliente (`apps/*`). Solo usar `EXPO_PUBLIC_SUPABASE_URL` y `EXPO_PUBLIC_SUPABASE_ANON_KEY` (publishable key).
- **Moneda:** Guaraníes (`Gs.`) sin decimales. Almacenar siempre como `bigint` / `number` entero.
- **Caja Real vs Por Cobrar:** Los recordatorios y deudas **no** suman al "Total Ganado" hasta que exista un pago real en `transactions`.
- **Persistencia de Sesión:** Usar `expo-secure-store` con `persistSession: true` y `autoRefreshToken: true`.

## Configuración para Kiro (`.kiro/`)
La configuración de `.agents/` está portada a las estructuras nativas de Kiro, manteniendo una única fuente de verdad:
- **Steering siempre incluido:** `.kiro/steering/producto.md` (contexto del producto y reglas no negociables), `.kiro/steering/reglas-negocio.md` (portado de `.agents/rules/01`) y `.kiro/steering/codigo-y-seguridad.md` (portado de `.agents/rules/02`).
- **Steering bajo demanda (`inclusion: auto`):** `.kiro/steering/arquitectura-completa.md` incluye por referencia `#[[file:PROMPT_ARQUITECTURA.md]]`, la especificación maestra.
- **Skills:** `.kiro/skills/subeauty-modulo-builder/SKILL.md` y `.kiro/skills/supabase-db-workflow/SKILL.md` (portadas de `.agents/skills/`).
- **Hooks:** `.kiro/hooks/secret-leak-guard.json` (PostToolUse sobre herramientas de escritura → ejecuta `.agents/scripts/check-secrets.ps1`) y `.kiro/hooks/workspace-health-check.json` (Stop → ejecuta `.agents/scripts/verify-workspace.ps1`).
- Las plantillas siguen viviendo en `.agents/templates/` y los scripts de verificación en `.agents/scripts/`; ambas rutas son compartidas por todos los agentes.
