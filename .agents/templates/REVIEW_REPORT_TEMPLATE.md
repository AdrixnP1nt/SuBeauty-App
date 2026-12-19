# AUDIT [RFC-XXXX] — [Nombre]

- **Revisor:** `reviewer_agent` (`flash`) | **Fecha:** YYYY-MM-DD | **Dictamen:** APROBADO / RECHAZADO

## 1. Pruebas (No-Regresión + Nuevas)
| Suite / Test | Escenario | Resultado |
| :--- | :--- | :---: |
| `test/widget_test.dart` (existentes) | No-regresión | ✅ / ❌ |
| `test/[nuevo_test].dart` | Happy path / Borde / Error | ✅ / ❌ |

## 2. Checklist Seguridad, Negocio y ODD
- [ ] Sin `service_role_key` / `sb_secret_` (`check-secrets.ps1` OK).
- [ ] Montos `int`/`bigint` + `formatGs()`; Caja Real separada de Por Cobrar.
- [ ] Turnos solo vía `book_appointment_safe`; RLS en tablas nuevas.
- [ ] `Scaffold` transparente; providers invalidados tras escritura/borrado.
- [ ] 0 comentarios explicativos innecesarios en el diff.
- [ ] Logs/errores ODD claros sin `print()` sueltos.

## HITL 4
- [ ] Merge / Build autorizado — Dictamen:
