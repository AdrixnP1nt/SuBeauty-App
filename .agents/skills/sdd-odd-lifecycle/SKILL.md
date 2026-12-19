---
name: sdd-odd-lifecycle
description: >-
  Orquesta el ciclo SDD + ODD en SuBeautyAPP con Analista, Arquitecto, Implementador,
  Supabase DB y Revisor en modo autónomo (skip_hitl) o gobernanza (full_hitl).
---

# Runbook SDD + ODD — SuBeautyAPP

## Modos
- **`skip_hitl` (Autónomo):** `"Ejecutar docs/rfcs/RFC-XXX-nombre.md en modo autónomo"` — encadena fases 1→4 sin pausas; si falla test/RLS/secreto, parada de emergencia.
- **`full_hitl` (Gobernanza):** `"Ejecutar docs/rfcs/RFC-XXX-nombre.md con HITL"` — pausa obligatoria en HITL 1, 2, 3 y 4.

## Fases
1. **Análisis (`analyst_agent`, `pro`):** genera `docs/specs/RFC-XXX-spec.md` (`SPEC_TEMPLATE.md`). → HITL 1.
2. **Arquitectura (`architect_agent`, `pro`):** genera `docs/architecture/RFC-XXX-design.md` (`ODD_TEMPLATE.md`). → HITL 2.
3. **Implementación:**
   - Si hay cambios SQL/RLS/RPC/Edge: `supabase_db_agent` (`flash` o `pro` si RLS crítico).
   - Código Dart/Riverpod/UI + tests: `implementer_agent` (`flash` o `pro` si refactor complejo).
   - → HITL 3.
4. **QA/Seguridad (`reviewer_agent`, `flash`):** corre tests, `check-secrets.ps1`, valida checklist SDD/ODD/token-opt y emite `docs/qa/RFC-XXX-audit.md` (`REVIEW_REPORT_TEMPLATE.md`).
5. **Cierre:** genera `docs/changes/RFC-XXX-report.md` (`CYCLE_COMPLETION_REPORT_TEMPLATE.md`). Tras HITL 4, ejecutar `manage_subagents: kill_all`.

## Disciplina de Tokens
- Prompts cortos con rutas exactas y límite de retorno.
- No releer archivos ya analizados por un subagente.
- 0 comentarios explicativos en código generado.
