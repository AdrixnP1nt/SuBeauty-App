# Master Prompt & Especificación Técnica Completa: SuBeautyAPP

> Stack migrado a **Flutter + Supabase**. React Native/Expo eliminado completamente.

---

## 1. Rol, Objetivo y Contexto del Producto

Actúa como un **Arquitecto de Software Senior y Desarrollador Full-Stack Mobile (Flutter + Dart + Supabase)**.

Tu objetivo es construir **SuBeautyAPP**, una aplicación móvil **a medida** para la gestión operativa, financiera, de turnos y cobranzas de una peluquería que opera en **Guaraníes (Gs.)**.

### Principios de Diseño Obligatorios
1. **Cero fricción operativa:** Registrar un gasto, cobrar una cita o crear un recordatorio debe tomar menos de 15 segundos.
2. **Moneda en Guaraníes (Gs.):** Sin decimales. Todo monto se almacena en `int` (Dart) / `bigint` (PostgreSQL) y se formatea con `formatGs()` de `lib/core/utils/currency.dart`.
3. **Zona Horaria:** `America/Asuncion`. Guardar siempre `timestamptz` en PostgreSQL y capturar `device_recorded_at` con `DateTime.now().toUtc().toIso8601String()`.
4. **Separación estricta entre Caja Real y Por Cobrar.**

---

## 2. Stack Tecnológico

### Frontend Móvil
* **Framework:** Flutter (Dart, null safety).
* **Estado:** `flutter_riverpod` + `riverpod_annotation`.
* **Navegación:** `go_router`.
* **UI:** Material 3, paleta personalizada en `lib/core/theme/app_theme.dart`.

### Backend (Supabase)
* **Base de datos:** PostgreSQL 15+ con RLS.
* **Autenticación:** Supabase Auth (`supabase_flutter`).
* **Credenciales (compile-time):**
  ```
  SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co
  SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
  ```
  Pasadas via `--dart-define` en build. Nunca hardcodeadas en código.

### Estructura del Repositorio
```
lib/
  main.dart
  core/
    models/models.dart          # Tipos de dominio (montos como int)
    router/app_router.dart      # go_router con guard de auth
    supabase/supabase_client.dart
    theme/app_theme.dart        # Paleta: cream, carbon, gold, income, expense
    utils/currency.dart         # formatGs(), parseGsInput()
    utils/date_helpers.dart     # formatTime, formatDate, buildDailyAgendaMessage
    widgets/
      gs_input.dart             # Input numérico gigante Gs.
      main_scaffold.dart        # BottomNavigationBar 4 pestañas
      status_badge.dart         # Badges de estado
  features/
    auth/screens/               # login_screen.dart, register_screen.dart
    home/                       # Home operativo (turnos hoy, recordatorios, deudas)
    agenda/                     # Selector de días, booking via RPC
    finanzas/                   # Dashboard KPIs + registro gastos
    clientas/                   # CRUD clientas/servicios (admin), cerrar sesión
supabase/
  migrations/                   # SQL: tablas, RLS, RPCs, seed
  functions/                    # Edge Functions (daily-agenda-push, debt-reminder-push)
```

---

## 3. Reglas de Negocio (sin cambios respecto al diseño original)

*(Idénticas: máquina de estados citas/pagos, Caja Real vs Por Cobrar, abonos parciales, notificación diaria consolidada con formato estricto `HOY <DÍA> <DD/MM/YYYY> - Agendas`.)*

Ver sección 3 del diseño original para detalle completo.

---

## 4. Base de Datos

Sin cambios. Las migraciones SQL en `supabase/migrations/` siguen siendo válidas y aplicadas.

RPCs disponibles: `book_appointment_safe`, `complete_appointment`, `apply_debt_payment`, `settle_payment_reminder`, `convert_reminder_to_debt`.

---

## 5. Build Android

```bash
flutter build apk --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```

APK en: `build/app/outputs/flutter-apk/app-release.apk`

---

## 6. Criterios de Aceptación
- [ ] Abrir la app redirige a Login si no hay sesión activa.
- [ ] El primer usuario registrado queda como `admin` (trigger DB).
- [ ] Registrar un gasto guarda `device_recorded_at` con hora exacta del dispositivo.
- [ ] Finalizar cita con monto 0 muestra validación antes de continuar.
- [ ] Recordatorios y deudas no suman al Balance Neto.
- [ ] `book_appointment_safe` previene solapamiento de horarios.
