---
name: git-release-workflow
description: >-
  Ramas, Conventional Commits, control CRLF en Windows y actualización de changelog para SuBeautyAPP.
---

# Skill: Git y Releases — SuBeautyAPP

1. **Ramas:** `feat/rfc-xxx-nombre`, `fix/nombre`, `chore/nombre`. Nunca commit directo de cambios riesgosos a `main`.
2. **Commits (Conventional Commits):**
   - `feat(finanzas): ...` | `fix(agenda): ...` | `db(rls): ...` | `chore(agents): ...` | `test(currency): ...`
   - Mensajes de 1 línea, claros y en minúsculas.
3. **Windows CRLF:** evitar diffs masivos por finales de línea; respetar el EOL existente del archivo.
4. **Pre-merge:** `check-secrets.ps1` limpio + reporte en `docs/changes/` si fue RFC.
