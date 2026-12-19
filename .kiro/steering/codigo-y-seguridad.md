---
inclusion: always
---

# Reglas de Código y Seguridad — SuBeautyAPP (Flutter)

## 1. Credenciales (Crítico)
- Prohibido escribir `service_role_key` en código Dart o en el repositorio.
- Solo `SUPABASE_URL` y `SUPABASE_ANON_KEY` (publishable) vía `--dart-define`.
- `main.dart` tiene `defaultValue` como fallback para desarrollo local.
- RLS habilitada en todas las tablas.

## 2. Autenticación
- `supabase_flutter` maneja sesión. Persistencia automática.
- Router usa `_AuthNotifier extends ChangeNotifier` que escucha `onAuthStateChange` → `refreshListenable`.
- Redirige a `/login` si `currentSession == null`.

## 3. Roles
- `admin`, `stylist`, `client` en `profiles.role`.
- Solo `admin`: crear/editar/eliminar `clients`, `services`, acceder al panel Admin.
- Helper `get_my_role()` en PostgreSQL para evitar recursión en RLS.

## 4. Calidad de Código (Dart/Flutter)
- Null safety estricto. No usar `!` sin verificación previa.
- Montos siempre `int`. Nunca `double` para Guaraníes.
- Estado con Riverpod (`FutureProvider`, `StateProvider`, `FutureProvider.family`).
- Navegación con `go_router`. No usar `Navigator.push` directamente.
- Turnos siempre via `supabase.rpc('book_appointment_safe', ...)`.
- Extraer emoji de categoría con `name.characters.first` (grapheme cluster), no `name[0]`.
- Regex para stripear emoji: `name.replaceFirst(name.characters.first, '').trimLeft()`.
- Nunca `RegExp(r'^.')` para emojis (solo stripea un code unit, no grapheme cluster).

## 5. Fondo Animado
- `AnimatedBackground` vive en `main.dart` wrapping `MaterialApp.router`.
- NO poner `AnimatedBackground` en cada pantalla individual.
- Todos los `Scaffold` usan `backgroundColor: Colors.transparent` (definido en `AppTheme.theme.copyWith(...)`).
- NO usar `AppColors.cream` ni `AppColors.carbon` como `backgroundColor` en ningún `Scaffold`.

## 6. Providers y Refresco
- Tras cualquier operación de escritura, invalidar TODOS los providers afectados.
- El panel Admin debe invalidar: `todayAppointmentsProvider`, `pendingRemindersProvider`, `activeDebtsProvider`, `monthTransactionsProvider`, `finAccountsProvider`, `_clientListProvider`, `_serviceListProvider`.
- `monthTransactionsProvider` y `finAccountsProvider` son públicos (sin prefijo `_`) para poder importarlos desde otros archivos.

## 7. Build
```bash
# Debug
flutter run --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW

# Release APK
flutter build apk --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```
