# SuBeautyAPP

> Aplicación móvil de gestión integral para peluquerías y salones de belleza pequeños, desarrollada en Paraguay con moneda local **Guaraníes (Gs.)**.

---

## ¿Por qué existe este proyecto?

Los salones de belleza pequeños en Paraguay operan casi en su totalidad con anotaciones en papel, mensajes de WhatsApp y memoria. No existe una solución de software local, accesible y pensada para la realidad de un negocio unipersonal o de equipo reducido que opere en Guaraníes, sin conexión permanente a internet y sin necesidad de conocimientos técnicos.

**SuBeautyAPP** nació para cubrir esa brecha: una herramienta construida específicamente para la dueña de un salón, que le permita llevar la operación diaria desde el celular en segundos, sin formularios innecesarios ni curvas de aprendizaje.

---

## El problema que resuelve

| Problema real | Solución en la app |
|---|---|
| Turnos anotados en papel o WhatsApp, fáciles de olvidar o solapar | Agenda diaria con bloqueo de horarios y notificación local a las 07:30 |
| No saben cuánto ganaron ni cuánto gastaron en el mes | Módulo de finanzas con ingresos, gastos, transferencias y balance neto |
| Clientes que "pagan después" y la deuda se pierde | Sistema de recordatorios y deudas separado de la caja real |
| No distinguen lo que cobraron de lo que aún les deben | Separación estricta entre **Caja Real** y **Por Cobrar** |
| Fichas de clientas en papel o en la cabeza | Perfil de clienta con notas técnicas de cabello, coloración y alergias |
| Sin historial financiero mensual ni anual | Vistas Diario, Calendario, Mensual y Total con filtros |
| Gestión de servicios mezclada con todo lo demás | Catálogo de servicios propio con precio en Gs. y duración |
| Sin control de qué hay en caja, banco o tarjeta | Cuentas múltiples con saldo actualizado en cada movimiento |

---

## Funcionalidades principales

- **Agenda** — turnos por día con hora, duración, clienta, servicios y estado. Finalización en un toque con elección de cobro inmediato, recordatorio o deuda.
- **Inicio / Tablero** — resumen operativo del día: turnos de hoy, próximo turno, resumen semanal, recordatorios pendientes y deudas activas.
- **Finanzas** — cinco vistas (Diario, Calendario, Mensual, Total, Notas). Registro de ingresos por servicio del salón, gastos por categoría, transferencias entre cuentas y notas libres.
- **Clientas** — ficha técnica con notas de cabello y coloración, teléfono, apodo y saldo pendiente.
- **Servicios** — catálogo del salón con nombre, precio en Gs. y duración, disponible tanto en la agenda como en el registro de ingresos.
- **Ajustes / Admin** — notificaciones locales configurables, panel de eliminación de datos con confirmación por texto, cierre de sesión.

---

## Stack tecnológico

### Frontend móvil
| Tecnología | Uso |
|---|---|
| **Flutter 3** (Dart, null safety) | Framework de UI multiplataforma |
| **Riverpod** (`flutter_riverpod`) | Gestión de estado reactivo con providers |
| **go_router** | Navegación declarativa con guard de autenticación |
| **Material 3** | Sistema de diseño base, extendido con paleta oscura cálida |

### Backend
| Tecnología | Uso |
|---|---|
| **Supabase** | Backend as a Service: PostgreSQL, Auth, Storage, Edge Functions |
| **PostgreSQL 15** | Base de datos relacional con RLS (Row Level Security) por rol |
| **Supabase Auth** | Autenticación por email, sesión persistente, roles `admin` / `stylist` |
| **Edge Functions** (Deno) | Notificaciones push diarias y recordatorios de deuda |
| **pg_cron** | Tareas programadas en base de datos |

### Seguridad
- RLS habilitada en todas las tablas
- Helper `get_my_role()` sin recursión en PostgreSQL
- Credenciales pasadas en tiempo de compilación via `--dart-define`, nunca hardcodeadas
- `service_role_key` nunca expuesta en código cliente

### Herramientas
| Herramienta | Uso |
|---|---|
| `flutter_local_notifications` | Notificación local diaria a las 07:30 con resumen de turnos |
| `intl` | Formato de fechas y montos en Guaraníes |
| `shared_preferences` | Preferencias de notificación persistidas localmente |
| `characters` | Manejo correcto de grapheme clusters para emojis |

---

## Arquitectura del proyecto

```
lib/
  main.dart                        # Inicialización Supabase + AnimatedBackground global
  core/
    models/models.dart             # Entidades de dominio (montos siempre int)
    router/app_router.dart         # go_router con _AuthNotifier reactivo
    supabase/supabase_client.dart  # Singleton del cliente Supabase
    theme/app_theme.dart           # Paleta oscura cálida + tokens de color
    utils/                         # formatGs(), parseGsInput(), date helpers
    widgets/                       # AppSectionCard, EmptyStateView, MoneyText,
                                   # GlassSheet, PressableScale, GsInput, StatusBadge
  features/
    home/                          # Tablero operativo + providers de resumen
    agenda/                        # Agenda diaria con booking via RPC
    finanzas/                      # 5 tabs de gestión financiera
    clientas/                      # Clientas, Servicios y Ajustes/Admin
    auth/                          # Login y registro
supabase/
  migrations/                      # 10 migraciones SQL aplicadas en orden
  functions/                       # Edge Functions Deno (push notifications)
```

---

## Instalación y puesta en marcha

### Requisitos
- Flutter SDK ≥ 3.3.0 · Dart ≥ 3.3.0
- Cuenta en [supabase.com](https://supabase.com) con proyecto creado

### 1. Dependencias
```bash
flutter pub get
```

### 2. Correr en desarrollo
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```

### 3. Build APK de producción
```bash
# O simplemente ejecutar build_apk.bat desde la raíz del proyecto
flutter build apk \
  --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
```

APK generado en: `build/app/outputs/flutter-apk/app-release.apk`

> El primer usuario registrado queda con rol `admin` automáticamente via trigger `handle_new_user` en PostgreSQL.

---

## Decisiones de diseño clave

- **Moneda entera:** todos los montos son `int` en Dart y `bigint` en PostgreSQL. Nunca `double`. Los Guaraníes no tienen centavos.
- **Caja Real vs. Por Cobrar:** los recordatorios y deudas no suman al balance neto. Son entidades separadas con su propio flujo de cobro.
- **Turnos siempre vía RPC:** `book_appointment_safe` previene solapamientos con un lock de fila en PostgreSQL. Nunca se hace insert directo a `appointments`.
- **Fondo animado global:** `AnimatedBackground` vive en `main.dart`. Todos los `Scaffold` usan `backgroundColor: Colors.transparent`.
- **Autenticación reactiva:** el router escucha `onAuthStateChange` via `_AuthNotifier extends ChangeNotifier`, sin polling.

---

## Sobre el desarrollador

<table>
<tr>
<td width="72" align="center">👨‍💻</td>
<td>

**Jesús Pintos**
Estudiante de **Ingeniería Informática**

Desarrollador mobile y full-stack con interés en crear soluciones tecnológicas accesibles para pequeños negocios locales en Paraguay. Este proyecto nació de una necesidad real observada en el entorno cercano y fue construido íntegramente como proyecto personal, desde el diseño de la base de datos hasta la interfaz de usuario.

</td>
</tr>
</table>

---

## Licencia

Proyecto de uso privado. Todos los derechos reservados © Jesús Pintos.
