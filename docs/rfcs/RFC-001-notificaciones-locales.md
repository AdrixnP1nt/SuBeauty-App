# RFC-001 — Notificaciones Locales de Agenda sin Firebase

- **Solicitante:** Propietario SuBeautyAPP | **Fecha:** 2026-12-19 | **Prioridad:** Alta | **Estado:** PENDIENTE_ANALISIS
- **Módulo:** Agenda / Home / Admin / Core

## 1. Problema
SuBeautyAPP no tiene Firebase configurado (`pubspec.yaml` no incluye `firebase_core` ni `firebase_messaging`, no existe `google-services.json` y `profiles.push_token` tiene `0` registros). Por lo tanto, las Edge Functions `daily-agenda-push` y `debt-reminder-push` no pueden entregar notificaciones push reales a los dispositivos.

El salón necesita recibir en el teléfono el resumen consolidado diario de la agenda a las **07:30 (`America/Asuncion`)** sin depender de una cuenta de Firebase, sin exponer `service_role_key` y sin costo adicional de infraestructura.

## 2. Resultado Esperado
1. **Resumen diario consolidado a las 07:30 PY (`America/Asuncion`)** programado localmente en el dispositivo Android mediante `flutter_local_notifications` + `timezone`.
2. **Formato exacto de la notificación:**
   - Título: `HOY <DIA> DD/MM/AAAA - Agendas` (días en mayúsculas: `DOMINGO`, `LUNES`, `MARTES`, `MIERCOLES`, `JUEVES`, `VIERNES`, `SABADO`).
   - Cuerpo con citas `scheduled` del día:
     ```text
     HOY LUNES 21/12/2026 - Agendas
     Clientas:
         Nombre Clienta - horario HH:MM
     ```
   - Cuerpo sin citas:
     ```text
     HOY LUNES 21/12/2026 - Agendas
     Clientas:
         Sin clientas agendadas hoy
     ```
3. **Reprogramación automática:**
   - Al iniciar sesión o arrancar la app (`main.dart` / provider de sesión).
   - Al crear, editar, completar o cancelar una cita desde Agenda (invalidación / resync).
   - Al reiniciar el teléfono (`ScheduledNotificationBootReceiver` en Android).
   - Botón opcional **"Probar notificación"** en Panel Admin / Ajustes para verificación manual inmediata.
4. **Control de permisos y toggle local:**
   - Solicitud explícita de `POST_NOTIFICATIONS` en Android 13+ sin bloquear el uso de la app si el usuario la rechaza.
   - Fallback a `inexactAllowWhileIdle` si no se concede alarma exacta en Android 12+/14+.
   - Toggle local (`shared_preferences` o estado persistido) para activar/desactivar el aviso diario (default: activado para `admin`/`stylist`).
5. **Compatibilidad con Supabase actual:**
   - Las Edge Functions `daily-agenda-push` y `debt-reminder-push` permanecen desplegadas y sin errores (retornan `skipped: true` mientras no exista `FCM_SERVICE_ACCOUNT_JSON`).
   - No se eliminan columnas (`profiles.push_token`) ni migraciones para no bloquear una futura migración a Firebase FCM.

## 3. Alcance Técnico

### Dependencias (`pubspec.yaml`)
- `flutter_local_notifications`
- `timezone`
- `shared_preferences` (si se persiste el toggle/última fecha de sync local)

### Android (estado actual vs cambios)
- **Ya presente:**
  - `isCoreLibraryDesugaringEnabled = true` y `desugar_jdk_libs:2.1.4` en `android/app/build.gradle.kts`.
  - Permisos `INTERNET`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `POST_NOTIFICATIONS` en `android/app/src/main/AndroidManifest.xml`.
- **Por agregar en `android/app/src/main/AndroidManifest.xml`:**
  - `<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>` (opcional con fallback inexacto si el sistema lo deniega).
  - Receivers `com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver` y `com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver` (con `android:exported="false"` y `intent-filter` de `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `QUICKBOOT_POWERON`).

### Código Flutter (`lib/`)
- Nuevo servicio `lib/core/services/local_notification_service.dart`:
  - Inicialización de `timezone` con `America/Asuncion`.
  - Inicialización de `FlutterLocalNotificationsPlugin` y canal Android `subeauty_daily_agenda` (importancia alta, sonido default, vibración).
  - Función pura de formateo `formatDailyAgendaNotification(DateTime localDate, List<Appointment> appts)` (fácil de testear con `flutter test`).
  - `scheduleDailyAgendaSummary(List<Appointment> todayAndUpcoming)` — cancela ID fijo previo (`1001`) y programa los próximos **7 días** (07:30 `America/Asuncion`) con el contenido actualizado al momento de la última sincronización.
  - `showTestNotification()` para prueba inmediata.
  - `cancelAllAgendaNotifications()` al cerrar sesión o desactivar toggle.
- Nuevo provider Riverpod `lib/core/providers/notification_provider.dart` para toggle persistido, permiso y resync.
- Integración en `lib/main.dart` (inicialización segura sin romper arranque si falla plugin/permisos) y hooks tras operaciones de escritura en Agenda (`book_appointment_safe`, `complete_appointment`, cancelación/edición).
- UI mínima en módulo Admin/Ajustes: interruptor de notificación diaria 07:30 + botón "Probar notificación" (con `Scaffold` transparente respetando `AnimatedBackground`).

### Tests (`test/`)
- Test unitario de `formatDailyAgendaNotification` (0 citas, 1 cita, múltiples citas ordenadas, cambio de día/mes/año en `America/Asuncion`, días sin tilde en mayúsculas).
- Test unitario del cálculo de próxima ejecución `07:30 America/Asuncion` (antes de las 07:30 vs después de las 07:30).
- Sin mutar Supabase productivo.

## 4. Restricciones
- **Seguridad y RLS:** solo lectura de citas autorizadas por la sesión actual (`admin`/`stylist`). Nunca usar `service_role_key` ni `sb_secret_` en Dart.
- **Sin Firebase:** cero dependencias `firebase_*`, cero `google-services.json`.
- **Negocio / Moneda:** no afecta Caja Real (`transactions`) ni Por Cobrar (`payment_reminders` / `debts`). No manipula montos ni usa `double`.
- **UI:** `Scaffold` siempre `backgroundColor: Colors.transparent` (`AnimatedBackground` solo en `main.dart`).
- **Calidad:** 0 comentarios explicativos nuevos, diff mínimo, `check-secrets.ps1` OK y `flutter test --reporter compact` en verde.
- **Limitaciones conocidas (aceptadas en esta fase):**
  - Las notificaciones solo se actualizan con los datos sincronizados la última vez que la app tuvo conexión y fue abierta.
  - No envía recordatorios automáticos a teléfonos de clientas externas (para eso se requeriría Firebase FCM en una fase posterior).

## 5. Criterios de Aceptación
1. La app compila en Android sin errores de Gradle ni de desugaring.
2. No existe ninguna dependencia `firebase_*` en `pubspec.yaml`.
3. Al abrir la app como `admin`/`stylist`, solicita permiso de notificaciones en Android 13+ y programa el resumen de las 07:30 `America/Asuncion`.
4. Al presionar "Probar notificación", se muestra una notificación inmediata con el formato exacto del día actual.
5. Al agendar, completar o cancelar una cita, la notificación programada se reprograma con la lista actualizada.
6. Al cerrar sesión o desactivar el toggle, se cancelan las notificaciones programadas (IDs `1001..1007`).
7. Tests unitarios y `check-secrets.ps1` pasan sin errores.

## 6. Riesgos y Mitigación
- **Ahorro de batería OEM (Xiaomi/Samsung/Huawei):** puede retrasar alarmas; documentar en UI activar "Sin restricciones" si la notificación no llega puntual.
- **Permiso de alarma exacta denegado (Android 14+):** usar `AndroidScheduleMode.inexactAllowWhileIdle` como fallback automático en lugar de lanzar excepción.
- **Datos desactualizados si pasan >7 días sin abrir la app:** programar hasta 7 días con el estado conocido; el día 8 deja de mostrar listas viejas.

## Comando
```text
Ejecutar docs/rfcs/RFC-001-notificaciones-locales.md en modo autónomo
```
*(Con compuertas: `Ejecutar docs/rfcs/RFC-001-notificaciones-locales.md con HITL`)*
