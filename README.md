# SuBeautyAPP

App móvil para peluquería/salón en Guaraníes (`Gs.`). **Flutter + Dart + Supabase**.

## Estructura
- `lib/` — código Flutter (main, core, features)
- `supabase/migrations/` — esquema PostgreSQL, RLS, RPCs, seed
- `supabase/functions/` — Edge Functions (daily-agenda-push, debt-reminder-push)

## Requisitos
- Flutter SDK ≥ 3.3.0
- Dart ≥ 3.3.0

## Puesta en marcha

### 1. Instalar dependencias
```bash
flutter pub get
```

### 2. Aplicar migraciones SQL
En el SQL Editor de tu proyecto Supabase, ejecutar en orden:
1. `supabase/migrations/0001_init.sql`
2. `supabase/migrations/0002_cron_push.sql`
3. `supabase/migrations/0003_rpc_helpers.sql`
4. `supabase/migrations/0004_finanzas_v2.sql`
5. `supabase/migrations/0005_fix_categories_admin.sql`

### 3. Correr en desarrollo
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```

### 4. Build APK de producción
```bash
flutter build apk \
  --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```

APK en: `build/app/outputs/flutter-apk/app-release.apk`

El primer usuario registrado queda con rol `admin` automáticamente (trigger `handle_new_user`).
