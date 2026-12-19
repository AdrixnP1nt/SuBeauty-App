# Reglas de Código y Seguridad — SuBeautyAPP (Flutter)

## 1. Credenciales (Crítico)
- **Prohibido** escribir `service_role_key` o cualquier clave privada de Supabase en código Dart o en el repositorio.
- El cliente Flutter solo usa `SUPABASE_URL` y `SUPABASE_ANON_KEY` pasadas via `--dart-define`.
- Toda tabla tiene RLS habilitada.

## 2. Autenticación
- `supabase_flutter` maneja la sesión. Persistencia automática via `SharedPreferences`.
- El router (`go_router`) redirige a `/login` si `Supabase.instance.client.auth.currentSession == null`.

## 3. Roles
- Roles: `admin`, `stylist`, `client` en `profiles.role`.
- Solo `admin` puede crear/editar/eliminar `clients` y `services`.
- Control de acceso verificado en UI leyendo `profiles.role` via `_profileProvider`.

## 4. Calidad de Código (Dart/Flutter)
- Dart null safety estricto. No usar `!` sin verificación previa.
- Montos siempre `int`. Nunca `double` para Guaraníes.
- Estado con Riverpod (`FutureProvider`, `StateProvider`). No usar `setState` para estado global.
- Navegación con `go_router`. No usar `Navigator.push` directamente.
- Crear citas siempre via `supabase.rpc('book_appointment_safe', ...)`. Nunca insert directo a `appointments`.

## 5. Build
```bash
# Debug (desarrollo)
flutter run --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW

# Release APK
flutter build apk --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```
