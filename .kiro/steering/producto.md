---
inclusion: always
---

# SuBeautyAPP — Contexto del Producto

**Stack:** Flutter (Dart, null safety) + Supabase (PostgreSQL, RLS, Auth, Edge Functions).

## Estructura del repositorio
```
lib/
  main.dart                          # Supabase.initialize + ProviderScope + AnimatedBackground global
  core/
    models/models.dart               # Todos los tipos de dominio (montos como int)
    router/app_router.dart           # go_router con _AuthNotifier (escucha onAuthStateChange)
    supabase/supabase_client.dart    # getter supabase
    theme/app_theme.dart             # AppColors + AppTheme (scaffoldBg transparent)
    utils/currency.dart              # formatGs(), parseGsInput()
    utils/date_helpers.dart          # formatTime, formatDate, buildDailyAgendaMessage
    widgets/
      animated_background.dart       # Fondo animado global (RadialGradient que rota)
      gs_input.dart                  # Input Gs. con formato automático 150000 → 150.000
      main_scaffold.dart             # BottomNav 4 pestañas, bg transparent
      status_badge.dart              # Badges de estado (StatusBadge.appointment/payment/debt)
  features/
    auth/screens/                    # login_screen.dart, register_screen.dart
    home/
      providers/home_providers.dart  # todayAppointmentsProvider, pendingRemindersProvider, activeDebtsProvider
      screens/home_screen.dart       # Home operativo: turnos hoy + recordatorios + deudas
    agenda/screens/agenda_screen.dart
    finanzas/screens/finanzas_screen.dart  # 5 tabs: Diario/Calendario/Mensual/Total/Nota
    clientas/screens/clientas_screen.dart  # Clientas + Servicios + Panel Admin
supabase/
  migrations/
    0001_init.sql                    # Tablas, RLS, RPCs, seed categorías
    0002_cron_push.sql               # pg_cron (comentado hasta deploy Edge Functions)
    0003_rpc_helpers.sql             # increment_debt_reminder_count
    0004_finanzas_v2.sql             # fin_accounts, fin_notes, ALTER transactions, categorías emoji
    0005_fix_categories_admin.sql    # UNIQUE en expense_categories.name, admin_delete_all RPC
  functions/
    daily-agenda-push/               # Deno Edge Function (notificación diaria 07:30 Asunción)
    debt-reminder-push/              # Deno Edge Function (recordatorios de deuda)
```

## Credenciales Supabase (compile-time via --dart-define)
- `SUPABASE_URL`: `https://jmkplkfmhkotiuhxzwoj.supabase.co`
- `SUPABASE_ANON_KEY`: publishable key (nunca service role en cliente)
- En `main.dart` tienen `defaultValue` hardcodeado como fallback.

## Build
```bash
flutter build apk --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```

## Reglas no negociables
- **Moneda:** `int` en Dart / `bigint` en DB. `formatGs()` en UI. Nunca `double`.
- **Caja Real vs Por Cobrar:** recordatorios y deudas NO suman al Balance Neto.
- **Seguridad:** nunca `service_role_key` en código Dart. RLS en toda tabla.
- **Turnos:** siempre vía RPC `book_appointment_safe`. Nunca insert directo a `appointments`.
- **Home operativo:** `Inicio` = turnos hoy + recordatorios + deudas. Dashboard contable = `Finanzas`.
- **Fondo animado:** vive en `main.dart` wrapping `MaterialApp.router`. Todos los scaffolds usan `backgroundColor: Colors.transparent`.
- **Autenticación reactiva:** el router escucha `supabase.auth.onAuthStateChange` via `_AuthNotifier`.
