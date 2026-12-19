# DESIGN & ODD [RFC-XXXX] — [Nombre]

- **Arquitecto:** `architect_agent` (`pro`) | **Fecha:** YYYY-MM-DD | **Estado:** PENDIENTE_HITL2 / APROBADO

## 1. ADR (Decisión Técnica)
[Patrón elegido, archivos Dart (`lib/...`) y SQL/Edge (`supabase/...`) impactados.]

## 2. Contratos
- **Modelos Dart:** cambios en `lib/core/models/models.dart` (`int` para Gs.).
- **Providers Riverpod:** públicos si se importan entre archivos.
- **Migración SQL:** `supabase/migrations/000X_nombre.sql` (tablas, índices, `enable row level security`, RPCs).
- **UI:** `Scaffold(backgroundColor: Colors.transparent)`, `formatGs()`, `GsInput`, grapheme cluster para emojis.

## 3. Plan ODD (Observabilidad)
- **Logs Edge / RPC:** errores explícitos y JSON `{ fn, action, userId, entityId, status }` sin PII/secretos.
- **Auditoría:** `device_recorded_at` UTC y registro de acciones admin/cobro/deuda.
- **Checks de salud:** RLS verificada, `check-secrets.ps1` limpio.

## HITL 2
- [ ] Aprobado — Comentarios:
