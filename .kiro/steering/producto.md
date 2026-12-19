# SuBeautyAPP — Contexto del Producto

**SuBeautyAPP** es una app móvil a medida para la gestión operativa, financiera, de turnos y cobranzas de una peluquería que opera en **Guaraníes (Gs.)**. Stack: **Flutter (Dart) + Supabase (PostgreSQL, RLS, Auth, Edge Functions)**.

## Estructura del repositorio
```
lib/
  main.dart                     # Inicializa Supabase + Riverpod + GoRouter
  core/                         # Modelos, tema, router, utils, widgets comunes
  features/                     # auth, home, agenda, finanzas, clientas
supabase/
  migrations/                   # SQL: tablas, RLS, RPCs, seed
  functions/                    # Edge Functions
```

## Credenciales Supabase (compile-time via --dart-define)
- `SUPABASE_URL`: `https://jmkplkfmhkotiuhxzwoj.supabase.co`
- `SUPABASE_ANON_KEY`: publishable key (nunca service role en cliente)

## Reglas no negociables
- **Moneda:** Guaraníes (`Gs.`) sin decimales. Montos como `int` en Dart / `bigint` en DB. UI con `formatGs()`.
- **Caja Real vs Por Cobrar:** recordatorios y deudas NO suman al Balance Neto hasta existir un pago real.
- **Seguridad:** nunca `service_role_key` en el cliente. RLS en toda tabla.
- **Zona horaria:** `America/Asuncion`. Guardar `device_recorded_at` con `DateTime.now().toUtc().toIso8601String()`.
- **Turnos:** crear citas siempre vía RPC `book_appointment_safe`. Nunca insert directo.
- **Home operativo:** la pestaña `Inicio` muestra turnos de hoy, recordatorios y deudas activas. El dashboard contable vive en `Finanzas`.

## Build
```bash
flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```
