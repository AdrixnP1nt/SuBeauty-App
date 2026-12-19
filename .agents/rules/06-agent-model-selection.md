---
inclusion: always
description: Asignación de modelos IA por rol para maximizar calidad y minimizar costo de tokens.
---

# Selección de Modelos por Rol — SuBeautyAPP

| Agente | Rol | Modelo | Justificación |
| :--- | :--- | :---: | :--- |
| `analyst_agent` | Analista SDD | `pro` | Desglosa requerimientos, reglas Gs./caja real y bordes |
| `architect_agent` | Arquitecto ODD + Datos | `pro` | Diseña esquema SQL/RLS/RPC, modelos Dart y providers |
| `implementer_agent` | Flutter/Dart Engineer | `flash` (`pro` si refactor complejo) | Velocidad y precisión en pantallas, widgets y Riverpod |
| `supabase_db_agent` | Supabase SQL & Edge Fn | `flash` (`pro` si RLS/RPC crítico) | Migraciones PostgreSQL, RPCs y Deno Edge Functions |
| `reviewer_agent` | QA, Seguridad & ODD | `flash` | Ejecución rápida de checks, `check-secrets` y reportes |

## Configuración `invoke_subagent`
```json
{
  "analyst": { "TypeName": "analyst_agent", "Model": "pro", "Role": "SuBeauty Domain Analyst" },
  "architect": { "TypeName": "architect_agent", "Model": "pro", "Role": "Flutter & Supabase Architect" },
  "implementer": { "TypeName": "implementer_agent", "Model": "flash", "Role": "Flutter Dart Implementer" },
  "supabase_db": { "TypeName": "supabase_db_agent", "Model": "flash", "Role": "Supabase DB & Edge Engineer" },
  "reviewer": { "TypeName": "reviewer_agent", "Model": "flash", "Role": "QA Security & ODD Auditor" }
}
```
- Usar `flash_lite` solo para búsquedas/clasificaciones triviales de alto volumen.
- Nunca usar `pro` cuando `flash` cumple el contrato.
