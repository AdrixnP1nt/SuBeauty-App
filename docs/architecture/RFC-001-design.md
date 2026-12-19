# ODD & Diseño — RFC-001: Notificaciones Locales de Agenda sin Firebase

- **RFC:** [RFC-001-notificaciones-locales.md](../rfcs/RFC-001-notificaciones-locales.md)
- **Spec:** [RFC-001-spec.md](../specs/RFC-001-spec.md)

## 1. Arquitectura de Componentes
- **`lib/core/services/local_notification_service.dart`**
  - Singleton / servicio inyectable (`LocalNotificationService`).
  - Helpers puros testeables sin platform channels:
    - `computeDailyScheduleSlots(DateTime nowLocal, {int days = 7, int hour = 7, int minute = 30})`: retorna los próximos 7 `DateTime` cuya hora objetivo es posterior a `nowLocal`.
    - `buildDailyAgendaPayload(DateTime day, List<Appointment> appointments)`: filtra `status == scheduled` del día local, ordena por `startsAt` y delega a `formatDailyAgendaTitle` / `formatDailyAgendaBody` de `date_helpers.dart`.
  - Métodos de plataforma:
    - `init()`: inicializa `tzdata.initializeTimeZones()`, fija `America/Asuncion` y configura `FlutterLocalNotificationsPlugin` (canal `subeauty_daily_agenda`, importancia alta).
    - `requestPermission()`: solicita permiso Android 13+ de forma segura (sin lanzar excepciones en entornos sin canal).
    - `scheduleNextDays(List<Appointment> appointments)`: cancela IDs `1001..1007` y programa cada slot en `TZDateTime`; usa `exactAllowWhileIdle` con fallback a `inexactAllowWhileIdle`.
    - `showTestNotification(List<Appointment> todayAppointments)`: dispara notificación inmediata `ID 1099` con el formato exacto del día.
    - `cancelAgendaNotifications()`: cancela IDs `1001..1007`.
- **`lib/core/providers/notification_provider.dart`**
  - `localNotificationServiceProvider`: instancia de `LocalNotificationService`.
  - `dailyAgendaNotifEnabledProvider`: `StateNotifierProvider<DailyAgendaNotifNotifier, bool>` persistido en `SharedPreferences` (`daily_agenda_notif_enabled`, default `true`).
  - `syncDailyAgendaNotifications(Ref ref)`: consulta en Supabase citas `scheduled` de los próximos 8 días (solo lectura RLS), solo si el usuario tiene sesión y toggle activo; si no, cancela notificaciones.

## 2. Integración Mínima
- `lib/main.dart`: inicializa `LocalNotificationService.instance.init()` en `main()` dentro de `try/catch` para no bloquear arranque.
- `lib/features/agenda/screens/agenda_screen.dart`: invoca `syncDailyAgendaNotifications` tras `_book()` y `_completeAppointment()`.
- `lib/features/home/screens/home_screen.dart`: invoca `syncDailyAgendaNotifications` tras `_completeAppointment()`.
- `lib/features/clientas/screens/clientas_screen.dart`:
  - Cancela notificaciones en `_signOut()`.
  - En `_AdminPanel`: agrega tarjeta compacta con toggle de notificación diaria 07:30 y botón "Probar notificación", y resync tras `admin_delete_all('appointments')`.

## 3. Plan ODD (Observabilidad & Verificación)
- Logs locales mínimos en `debugPrint` solo ante error de inicialización/programación (sin PII ni tokens).
- Verificación automatizada:
  - `test/local_notification_service_test.dart`: tests puros de slots 07:30 `America/Asuncion` y payload formateado (0, 1, N citas).
  - `flutter analyze` sobre archivos modificados/nuevos.
  - `flutter test --reporter compact`.
  - `.agents/scripts/check-secrets.ps1`.
