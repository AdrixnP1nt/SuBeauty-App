# Reglas de Código y Seguridad — SuBeautyAPP

Portado desde `.agents/rules/02-codigo-y-seguridad.md`.

## 1. Seguridad de Credenciales (Crítico)
- **Prohibido** escribir `sb_secret_...` (Service Role / Secret Key) en cualquier archivo dentro de `apps/`, `.env` del cliente o código TypeScript móvil.
- El cliente móvil solo puede usar:
  - `EXPO_PUBLIC_SUPABASE_URL`
  - `EXPO_PUBLIC_SUPABASE_ANON_KEY` (la *publishable key*).
- Todo acceso a datos desde la app debe estar protegido por **Row Level Security (RLS)** en Supabase.

## 2. Persistencia Real de Sesión (Módulo 3)
- Configurar el cliente Supabase con `expo-secure-store` como `storage` adapter.
- Mantener `persistSession: true` y `autoRefreshToken: true`.
- La sesión nunca se cierra al cerrar la app; solo se cierra al invocar `supabase.auth.signOut()` explícitamente.

## 3. Roles y Control de Acceso (Módulo 4)
- Roles válidos en `profiles.role`: `'admin' | 'stylist' | 'client'`.
- Solo `admin` puede crear/editar/eliminar en `clients` y `services`.
- `stylist` puede leer `clients` y `services`, agendar citas, cobrar, registrar gastos y gestionar recordatorios/deudas.
- `client` (Fase 2) solo accede a sus propias citas, servicios activos y deudas; jamás a `transactions` ni datos de otras clientas.

## 4. Calidad de Código (TypeScript & React Native)
- TypeScript en modo `strict`. Evitar `any`.
- Usar `book_appointment_safe` (RPC de PostgreSQL) para crear citas y prevenir solapamiento de horarios.
- Reutilizar utilidades compartidas (`formatGs`, tipos de DB) desde `packages/shared` para mantener compatibilidad entre Fase 1 (`salon-app`) y Fase 2 (`client-app`).
- Navegación con `expo-router` (grupos `(auth)` y `(tabs)`); estado con `@tanstack/react-query`; validación con `zod`; fechas con `date-fns` (locale `es`).
