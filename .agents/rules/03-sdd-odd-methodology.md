---
inclusion: always
description: Metodología conjunta SDD (Spec-Driven) + ODD (Observability-Driven) adaptada a Flutter + Supabase.
---

# Metodología SDD + ODD — SuBeautyAPP

Todo cambio funcional o arquitectónico sigue **Especificación + Observabilidad** sin código improvisado.

## 1. SDD (Spec-Driven Development)
1. Especificación previa en `docs/specs/RFC-XXX-spec.md` usando `.agents/templates/SPEC_TEMPLATE.md`.
2. Criterios de aceptación en formato Gherkin (`Dado / Cuando / Entonces`).
3. Contrato de datos inmutable:
   - Esquema SQL / migraciones en `supabase/migrations/` (tablas, columnas `bigint` `_gs`, índices, RLS, RPCs).
   - Modelos Dart en `lib/core/models/models.dart` y providers Riverpod afectados.
4. Casos de borde explícitos: monto `<= 0`, nulos, sin sesión, rol insuficiente (`stylist`/`client`), doble reserva de turno, emoji multi-codepoint.

## 2. ODD (Observability-Driven Development)
1. **Trazabilidad en DB/RPC:** errores explícitos con mensajes accionables en RPCs PostgreSQL y Edge Functions (`daily-agenda-push`, `debt-reminder-push`).
2. **Logging estructurado en Edge Functions / Debug:** `console.log`/`console.error` JSON con `{ fn, action, userId, entityId, status }` sin secretos ni PII innecesaria. En Flutter, evitar `print()` sueltos; usar manejo de errores explícito hacia UI/estado de Riverpod.
3. **Auditoría operativa:** registrar eventos sensibles (borrados admin, cambios de rol, cobros y abonos con `device_recorded_at`).
4. **Verificación de salud:** validar RLS, integridad de montos `_gs` y que la app no exponga `service_role_key` (`.agents/scripts/check-secrets.ps1`).
