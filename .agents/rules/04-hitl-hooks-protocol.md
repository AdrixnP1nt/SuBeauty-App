---
inclusion: always
description: Protocolo Human-in-the-Loop (HITL) y Lifecycle Handhooks para SuBeautyAPP.
---

# Protocolo HITL y Handhooks — SuBeautyAPP

## 1. Handhooks de Ciclo de Vida
1. `HOOK_ON_CHANGE_REQUEST`: PO/Usuario → `analyst_agent` (RFC).
2. `HOOK_ON_SPEC_READY`: `analyst_agent` → HITL 1 (`docs/specs/RFC-XXX-spec.md`).
3. `HOOK_ON_SPEC_APPROVED`: HITL 1 → `architect_agent`.
4. `HOOK_ON_ARCH_PLAN_READY`: `architect_agent` → HITL 2 (`docs/architecture/RFC-XXX-design.md`).
5. `HOOK_ON_ARCH_APPROVED`: HITL 2 → `implementer_agent` / `supabase_db_agent`.
6. `HOOK_ON_DB_READY`: `supabase_db_agent` → HITL 3 (migración SQL/RLS/RPC/Edge Function).
7. `HOOK_ON_CODE_READY`: `implementer_agent` → HITL 3 (diff Dart/Flutter + providers invalidados + tests).
8. `HOOK_ON_PREVALIDATION_PASSED`: HITL 3 → `reviewer_agent`.
9. `HOOK_ON_AUDIT_REPORT_READY`: `reviewer_agent` → HITL 4 (reporte QA/seguridad).
10. `HOOK_ON_CYCLE_COMPLETED`: Orquestador → `docs/changes/RFC-XXX-report.md` + cierre.

## 2. Modos de Ejecución
| Modo | Comportamiento HITL 1–3 | Uso |
| :--- | :--- | :--- |
| **`skip_hitl` (Autónomo)** | Transición automática en cadena | Features estándar, fixes, UI, mejoras continuas |
| **`full_hitl` (Gobernanza)** | Pausa obligatoria en cada compuerta | Migraciones destructivas, RLS, Auth, pagos/deudas |

- **Parada de emergencia (`skip_hitl`):** si `reviewer_agent` detecta fallo en tests, regresión, violación RLS o fuga de secretos, detiene el pipeline y escala al humano.

## 3. Comunicación Compacta en Compuertas
- En `full_hitl`, indicar en máximo 3 líneas: estado actual, ruta del archivo a aprobar y respuesta esperada (`Aprobado` / cambios).
- En `skip_hitl`, cero narración intermedia; solo emitir resultado final o bloqueo real.
- Tras HITL 4 aprobado, cerrar ciclo y ejecutar `manage_subagents: kill_all` si se usaron subagentes.
