# CYCLE REPORT [RFC-XXXX] — [Nombre]

- **Fecha:** YYYY-MM-DD | **Estado:** LISTO PARA MERGE / BLOQUEADO | **HITL 4:** PENDIENTE / AUTORIZADO

## 1. Agentes y Modelos
| Fase | Agente | Modelo | Resultado |
| :--- | :--- | :---: | :--- |
| Análisis | `analyst_agent` | `pro` | `docs/specs/RFC-XXXX-spec.md` |
| Arquitectura | `architect_agent` | `pro` | `docs/architecture/RFC-XXXX-design.md` |
| DB/Edge *(si aplica)* | `supabase_db_agent` | `flash`/`pro` | `supabase/...` |
| Implementación | `implementer_agent` | `flash`/`pro` | `lib/...` + `test/...` |
| Revisión | `reviewer_agent` | `flash` | `docs/qa/RFC-XXXX-audit.md` |

## 2. Resumen
- **Problema:** [1 línea]
- **Solución:** [1-2 líneas]
- **Archivos:** [lista breve]

## 3. Pruebas
- Existentes: [OK/FAIL] | Nuevas: [lista breve OK/FAIL]

## 4. Runbook Despliegue
- [ ] Migración SQL aplicada en Supabase: `[No / archivo]`
- [ ] Edge Function desplegada: `[No / nombre]`
- [ ] Release APK build (`--dart-define`): `[No / Sí]`

## 5. Entrada CHANGELOG
```markdown
### [Unreleased] - YYYY-MM-DD
- [RFC-XXXX] [descripción breve]
```

## HITL 4
- [ ] AUTORIZAR MERGE — Comentarios:
