# SPEC — RFC-001: Notificaciones Locales de Agenda sin Firebase

- **RFC:** [RFC-001-notificaciones-locales.md](../rfcs/RFC-001-notificaciones-locales.md)
- **Estado:** APROBADO_AUTO (`skip_hitl`)

## 1. Requisitos Funcionales
- **RF-1:** Programar notificación local diaria consolidada a las **07:30 `America/Asuncion`** para los próximos 7 días (`IDs 1001..1007`).
- **RF-2:** Reutilizar `formatDailyAgendaTitle` y `formatDailyAgendaBody` de `lib/core/utils/date_helpers.dart` sin duplicar el formateo.
- **RF-3:** Solicitar permiso `POST_NOTIFICATIONS` en Android 13+ sin bloquear el arranque si se deniega.
- **RF-4:** Fallback automático a `AndroidScheduleMode.inexactAllowWhileIdle` si `exactAllowWhileIdle` no está permitido.
- **RF-5:** Reprogramar automáticamente al iniciar sesión/arrancar la app, y tras `book_appointment_safe`, `complete_appointment` y `admin_delete_all('appointments')`.
- **RF-6:** Cancelar notificaciones programadas al cerrar sesión o desactivar el toggle local persistido (`shared_preferences`).
- **RF-7:** Incluir en `_AdminPanel` un interruptor de aviso diario 07:30 y botón "Probar notificación" (`ID 1099`).

## 2. Requisitos No Funcionales / Reglas de Negocio
- Cero dependencias `firebase_*` y cero `google-services.json`.
- Sin mutaciones en Supabase productivo ni exposición de `service_role_key`.
- Sin impacto en Caja Real (`transactions`) ni Por Cobrar (`payment_reminders`/`debts`).
- `Scaffold` transparente preservado en todas las vistas.
- `profiles.push_token` y Edge Functions permanecen intactos para futura migración FCM opcional.

## 3. Criterios de Aceptación
1. `pubspec.yaml` incluye `flutter_local_notifications`, `timezone`, `shared_preferences` y cero `firebase_*`.
2. `AndroidManifest.xml` registra `SCHEDULE_EXACT_ALARM`, `ScheduledNotificationReceiver` y `ScheduledNotificationBootReceiver`.
3. Tests unitarios cubren `computeNextDailySchedule`, `formatDailyAgendaBody` y ventana de 7 días en `America/Asuncion`.
4. `flutter test --reporter compact`, `flutter analyze` y `check-secrets.ps1` finalizan sin errores.
