# AGENTS.md — SuBeautyAPP (Flutter + Supabase + Kiro)

Stack: **Flutter (Dart, null safety) + Supabase (PostgreSQL, RLS, Auth, Edge Functions)**. React Native/Expo eliminado completamente.

Metodología: **SDD (Spec-Driven)** + **ODD (Observability-Driven)** con **Handhooks** y compuertas **HITL**, bajo **optimización extrema de tokens**.

---

## 1. Lectura obligatoria al iniciar (Kiro + Agentes)
1. `.kiro/steering/producto.md` — estructura del repo, credenciales, build.
2. `.kiro/steering/reglas-negocio.md` — Gs., caja real, RPCs, finanzas, panel admin.
3. `.kiro/steering/codigo-y-seguridad.md` — fondo animado, providers, calidad Dart.
4. `.kiro/steering/reglas-agente.md` — cero ruido, 0 comentarios, mínimo tokens.

*(No releer archivos ya cargados en la sesión salvo tras edición. No explorar el repo preventivamente.)*

---

## 2. Roles, Modelos de IA y Responsabilidades

| Agente | Rol | Modelo | Enfoque | Responsabilidad Clave |
| :--- | :--- | :---: | :---: | :--- |
| **Analista** (`analyst_agent`) | Domain & Requirements Analyst | `pro` | **SDD** | Analiza RFC, reglas Gs./Caja Real, impacto DB/RLS y genera `docs/specs/RFC-XXX-spec.md`. |
| **Arquitecto** (`architect_agent`) | Flutter & Supabase Architect | `pro` | **ODD + SDD** | Diseña contratos Dart/Riverpod, migraciones SQL/RPC/RLS y plan ODD en `docs/architecture/RFC-XXX-design.md`. |
| **Implementador** (`implementer_agent`) | Flutter/Dart Engineer | `flash` / `pro` | **SDD / Minimal Diff** | Implementa UI, providers y tests Flutter respetando `Colors.transparent`, `int` Gs. y 0 comentarios. |
| **Supabase DB** (`supabase_db_agent`) | PostgreSQL, RLS & Edge Fn | `flash` / `pro` | **SQL / Seguridad** | Crea migraciones `bigint` `_gs`, RLS con `get_my_role()`, RPCs y Edge Functions Deno. |
| **Revisor** (`reviewer_agent`) | QA, Security & ODD Auditor | `flash` | **Verificación** | Ejecuta `flutter test --reporter compact`, `check-secrets.ps1` y audita reglas en `docs/qa/RFC-XXX-audit.md`. |

---

## 3. Modos de Ejecución

- **Autónomo / Fast-Track (`skip_hitl` — Recomendado):**
  `Ejecutar docs/rfcs/RFC-XXX-nombre.md en modo autónomo`
  Encadena Fases 1 → 2 → 3 → 4 sin pausas intermedias y cierra en `docs/changes/RFC-XXX-report.md`. Si falla un test, RLS o secreto, **parada de emergencia** inmediata.
- **Gobernanza Estricta (`full_hitl` — Críticos: Auth/RLS/Pagos):**
  `Ejecutar docs/rfcs/RFC-XXX-nombre.md con HITL`
  Se detiene en HITL 1, 2, 3 y 4 esperando aprobación humana.
- **On-Demand:** invocar un rol puntual (ej. `"Agente Revisor, audita y corre tests"`).

---

## 4. Flujo Handhooks + HITL

```mermaid
flowchart TD
    Start(["RFC / Cambio"]) -->|HOOK_ON_CHANGE_REQUEST| A["1. analyst_agent (pro)"]
    A -->|HOOK_ON_SPEC_READY| H1{{"HITL 1: Spec SDD"}}
    H1 -->|OK| B["2. architect_agent (pro)"]
    H1 -->|Ajustes| A
    B -->|HOOK_ON_ARCH_PLAN_READY| H2{{"HITL 2: Diseño + ODD"}}
    H2 -->|OK| C["3. implementer_agent / supabase_db_agent"]
    H2 -->|Ajustes| B
    C -->|HOOK_ON_CODE_READY / DB_READY| H3{{"HITL 3: Diff preliminar"}}
    H3 -->|OK| D["4. reviewer_agent (flash)"]
    H3 -->|Ajustes| C
    D -->|HOOK_ON_AUDIT_REPORT_READY| H4{{"HITL 4: Merge / Build"}}
    H4 -->|OK| R["docs/changes/RFC-XXX-report.md"]
    D -->|Fallo| C
```

---

## 5. Reglas No Negociables
- Moneda `int` en Dart / `bigint` (`_gs`) en PostgreSQL. `formatGs()` en UI. Nunca `double`.
- Caja Real (`transactions`) separada de Por Cobrar (`payment_reminders` + `debts`).
- `Scaffold` siempre `backgroundColor: Colors.transparent` (`AnimatedBackground` solo en `main.dart`).
- Turnos siempre vía `book_appointment_safe`. Nunca insert directo a `appointments`.
- Nunca `service_role_key` / `sb_secret_` en código Dart. RLS en toda tabla.
- Tras escritura/borrado: invalidar todos los providers afectados.
- Emoji de categoría con `name.characters.first` (grapheme cluster).

---

## 6. Optimización Extrema de Tokens (Absoluta)
Detalle completo en `.agents/rules/07-token-optimization.md` y `.kiro/steering/reglas-agente.md`.
- **Outputs:** cero narración, cero relleno, no pegar código ya escrito en disco; máx. 1 línea si todo OK.
- **Inputs:** cero lectura preventiva ni relectura innecesaria; leer solo rangos necesarios; preferir búsqueda exacta.
- **Código:** **0 comentarios explicativos**; diff mínimo (`edit_file` exacto); ediciones paralelas.
- **Comandos/Tests:** un comando por objetivo, salida filtrada, `flutter run`/`build`/`analyze`/`test` **solo** en `reviewer_agent`, release o petición explícita (`--reporter compact`).
- **Subagentes:** usar `flash` por defecto (`pro` solo análisis/arquitectura); prompts cortos; `kill_all` al cerrar ciclo RFC.

---

## 7. Estructura de Configuración
- **`.kiro/steering/`:** fuente de verdad de producto, reglas de negocio, seguridad y comportamiento de agente.
- **`.kiro/hooks/`:** `secret-leak-guard.json` (`enabled: true`, PostToolUse), `workspace-health-check.json` (`enabled: false`, Stop bajo demanda).
- **`.agents/rules/`:** `01` arquitectura/negocio, `02` código/seguridad, `03` SDD+ODD, `04` HITL/handhooks, `05` testing, `06` modelos, `07` optimización de tokens.
- **`.agents/templates/`:** `RFC_REQUEST`, `SPEC`, `ODD`, `REVIEW_REPORT`, `CYCLE_COMPLETION_REPORT`.
- **`.agents/skills/`** *(espejado en `.kiro/skills/`)*: `subeauty-modulo-builder`, `supabase-db-workflow`, `sdd-odd-lifecycle`, `flutter-regression-testing`, `git-release-workflow`, `flutter-apk-build`.
- **`.agents/scripts/`:** `check-secrets.ps1`, `verify-workspace.ps1`.
- **`.agents/hooks.json`:** handhooks SDD/ODD + hooks de scripts.
- **`docs/`:** `rfcs/`, `specs/`, `architecture/`, `implementation/`, `qa/`, `changes/`.
