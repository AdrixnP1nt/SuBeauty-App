---
inclusion: always
description: Estándares Dart/Flutter, Riverpod, go_router, fondo animado, seguridad Supabase y RLS.
---

# Reglas de Código y Seguridad — SuBeautyAPP

## 1. Credenciales y Seguridad (Crítico)
- Prohibido `service_role_key` / `sb_secret_...` en Dart o archivos del cliente.
- Solo `SUPABASE_URL` y `SUPABASE_ANON_KEY` vía `--dart-define`.
- RLS obligatoria en toda tabla. Usar `public.get_my_role()` para evitar recursión en `profiles`.
- Roles válidos: `admin`, `stylist`, `client`. Solo `admin` administra `clients`, `services` y panel Admin.

## 2. Calidad Dart / Flutter
- Null safety estricto. No usar `!` sin verificación previa.
- Montos siempre `int`. Nunca `double`.
- Estado con Riverpod (`FutureProvider`, `StateProvider`, `FutureProvider.family`).
- Navegación con `go_router` y `_AuthNotifier` (`onAuthStateChange` → `refreshListenable`). No usar `Navigator.push`.
- Turnos siempre vía `supabase.rpc('book_appointment_safe', ...)`.
- Emoji de categoría: `name.characters.first` y `name.replaceFirst(name.characters.first, '').trimLeft()`. Nunca `name[0]` ni `RegExp(r'^.')`.

## 3. Fondo Animado
- `AnimatedBackground` vive solo en `main.dart` envolviendo `MaterialApp.router`.
- Todos los `Scaffold` usan `backgroundColor: Colors.transparent`.

## 4. Invalidación de Providers
- Tras cualquier escritura/borrado, invalidar todos los providers afectados (`todayAppointmentsProvider`, `pendingRemindersProvider`, `activeDebtsProvider`, `monthTransactionsProvider`, `finAccountsProvider`, y listas de clientas/servicios).
- Providers que se importen entre archivos deben ser públicos (sin `_`).
