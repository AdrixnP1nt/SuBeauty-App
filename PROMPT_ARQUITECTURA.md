# Master Prompt & Especificación Técnica Completa: SuBeautyAPP

> **Instrucción de uso:** Copia o referencia este documento completo como prompt maestro para construir la arquitectura, base de datos, lógica de negocio y aplicación móvil **SuBeautyAPP** dentro de este repositorio.

---

## 1. Rol, Objetivo y Contexto del Producto

Actúa como un **Arquitecto de Software Senior y Desarrollador Full-Stack Mobile (React Native / Expo + Supabase)**.

Tu objetivo es construir **SuBeautyAPP**, una aplicación móvil **a medida (no genérica)** para la gestión operativa, financiera, de turnos y cobranzas de una peluquería que opera en **Guaraníes (Gs.)**, diseñada para ser mantenida por un desarrollador individual y preparada arquitectónicamente para escalar a una segunda app/versión descargable para clientas (Fase 2).

### Principios de Diseño Obligatorios
1. **Cero fricción operativa:** Registrar un gasto, cobrar una cita o crear un recordatorio debe tomar menos de 15 segundos.
2. **Moneda en Guaraníes (Gs.):** Sin decimales. Todo monto se almacena en `bigint` (enteros) y se formatea en UI con separador de miles por punto (ej. `Gs. 150.000`).
3. **Zona Horaria:** Operación principal en `America/Asuncion` (UTC-3), guardando siempre `timestamptz` en PostgreSQL y capturando la fecha/hora local del dispositivo cuando corresponda.
4. **Separación estricta entre Caja Real y Por Cobrar:** Los recordatorios y deudas **no** suman al "Total Ganado" hasta que el dinero ingresa efectivamente.

---

## 2. Stack Tecnológico y Dependencias Oficiales

### Frontend Móvil
* **Framework:** React Native con **Expo** (Managed Workflow, TypeScript estricto).
* **Navegación:** `expo-router` (rutas basadas en archivos con grupos `(auth)` y `(tabs)`).
* **Cliente Backend:** `@supabase/supabase-js` v2.
* **Persistencia de Sesión Segura:** `expo-secure-store` (adaptador personalizado para `SupabaseClient` auth storage).
* **Notificaciones:** `expo-notifications`, `expo-device`, `expo-constants`.
* **Estado / Caché / Formularios:** `@tanstack/react-query` (o estado ligero + hooks dedicados), `zod` para validación, `date-fns` (con locale `es`).
* **UI / Iconos:** `lucide-react-native`, `react-native-safe-area-context`, `react-native-gesture-handler`, `react-native-reanimated`.

### Backend & Infraestructura (Supabase)
* **Base de datos:** PostgreSQL 15+ con **Row Level Security (RLS)** habilitado en todas las tablas.
* **Autenticación:** Supabase Auth (Email/Password o Teléfono, con `persistSession: true` y `autoRefreshToken: true`).
* **Automatización / Cron:** `pg_cron` + `pg_net` (para invocar Edge Functions programadas).
* **Lógica Serverless:** Supabase Edge Functions (Deno / TypeScript) para envío de Push Notifications vía **Expo Push API** (`https://exp.host/--/api/v2/push/send`).

### Estructura Recomendada del Repositorio (Preparada para Fase 1 y Fase 2)
```text
SuBeautyAPP/
├── apps/
│   └── salon-app/                 # App principal (Peluquera y Admin) - Fase 1
│       ├── app/
│       │   ├── (auth)/            # Login y Register (Módulo 3)
│       │   ├── (tabs)/            # Inicio, Agenda, Finanzas, Clientas/Admin
│       │   └── _layout.tsx        # Auth Gate + Push Registration + Providers
│       ├── src/
│       │   ├── components/        # UI reutilizable (GsInput, StatusBadge, Modals)
│       │   ├── hooks/             # useAuth, useAppointments, useFinances, useDebts
│       │   ├── lib/               # supabase.ts (con SecureStore), notifications.ts
│       │   └── utils/             # formatGs.ts, dateHelpers.ts
│       └── package.json
├── packages/
│   └── shared/                    # Tipos TS, formateo Gs., validadores Zod (compartido con Fase 2)
│       └── src/
│           ├── types/database.ts
│           └── utils/currency.ts
└── supabase/
    ├── migrations/                # Scripts SQL versionados (tablas, RLS, RPCs, crons)
    └── functions/
        ├── daily-agenda-push/     # Notificación diaria consolidada (respaldo servidor)
        └── debt-reminder-push/    # Notificaciones periódicas de deuda (Fase 2)
```

---

## 3. Reglas de Negocio y Máquina de Estados

### A. Ciclo de Vida de la Cita y su Impacto Financiero
```text
[scheduled] ──(Atendida)──▶ [completed]
                                ├──(Pagó total)──────────▶ payment_status = 'paid'     ──▶ Crea transaction ('income')
                                ├──(Paga después)────────▶ payment_status = 'reminder' ──▶ Crea payment_reminder
                                └──(No pagó / venció)────▶ payment_status = 'debt'     ──▶ Crea debt ('open')
```
* **Estados de cita (`status`):** `scheduled`, `completed`, `cancelled`, `no_show`.
* **Estados de pago (`payment_status`):** `unpaid`, `paid`, `reminder`, `debt`.
* **Regla de Caja Real:**
  * `Total Ganado` = `SUM(transactions.amount_gs WHERE type = 'income')`.
  * `Total Gastado` = `SUM(transactions.amount_gs WHERE type = 'expense')`.
  * `Balance Neto` = `Total Ganado - Total Gastado`.
  * `Por Cobrar` = suma de `payment_reminders` (`pending`) + `debts.remaining_amount_gs` (`open` / `partial`). Se muestra como alerta/indicador informativo, nunca dentro del Balance Neto.

### B. Abonos Parciales de Deuda
* Si una clienta debe `Gs. 120.000` y abona `Gs. 50.000`:
  1. Se registra una `transaction` de tipo `income` por `Gs. 50.000` vinculada a `debt_id`.
  2. `debts.remaining_amount_gs` baja a `70.000` y `status` pasa a `'partial'`.
  3. Solo cuando `remaining_amount_gs = 0`, `debts.status` pasa a `'paid'` y se detienen los recordatorios periódicos.

---

## 4. Especificación de Base de Datos (PostgreSQL / Supabase)

### Tablas Clave
1. **`profiles`** (extiende `auth.users`):
   * `id` (uuid PK -> `auth.users.id`), `full_name` (text), `role` (`'admin' | 'stylist' | 'client'`), `phone` (text), `push_token` (text), `is_active` (boolean), `created_at` (timestamptz).
2. **`clients`** (fichas creadas por Admin en Módulo 4; en Fase 2 se vinculan a `profiles.id` por teléfono):
   * `id` (uuid PK), `user_id` (uuid FK -> `profiles.id`, nullable), `full_name` (text NOT NULL), `nickname` (text), `phone` (text), `notes` (text), `created_by` (uuid FK -> `profiles.id`), `created_at` (timestamptz).
3. **`services`** (catálogo para referencia en Fase 1 y autogestión en Fase 2):
   * `id` (uuid PK), `name` (text NOT NULL), `duration_minutes` (int NOT NULL DEFAULT 30), `price_gs` (bigint NOT NULL CHECK `>= 0`), `is_active` (boolean DEFAULT true), `created_at`.
4. **`appointments`** (Módulo 2):
   * `id` (uuid PK), `client_id` (uuid FK -> `clients.id`), `stylist_id` (uuid FK -> `profiles.id`), `starts_at` (timestamptz NOT NULL), `ends_at` (timestamptz NOT NULL), `status` (text CHECK IN `('scheduled','completed','cancelled','no_show')`), `payment_status` (text CHECK IN `('unpaid','paid','reminder','debt')`), `total_amount_gs` (bigint DEFAULT 0), `notes` (text), `source` (text DEFAULT `'salon_app'` CHECK IN `('salon_app','client_app')`), `created_at` (timestamptz).
5. **`appointment_services`** (N:M):
   * `id` (uuid PK), `appointment_id` (uuid FK -> `appointments.id` ON DELETE CASCADE), `service_id` (uuid FK -> `services.id`), `price_snapshot_gs` (bigint NOT NULL).
6. **`expense_categories`** (Módulo 1):
   * `id` (uuid PK), `name` (text NOT NULL), `is_default` (boolean DEFAULT false), `created_by` (uuid FK -> `profiles.id`, nullable), `is_active` (boolean DEFAULT true).
   * *Seed obligatorio:* `Productos de peluquería`, `Alquiler y servicios`, `Insumos y desechables`, `Mantenimiento y equipos`, `Otros`.
7. **`transactions`** (Módulo 1 - Ingresos y Gastos):
   * `id` (uuid PK), `type` (text CHECK IN `('income','expense')`), `amount_gs` (bigint NOT NULL CHECK `> 0`), `category_id` (uuid FK -> `expense_categories.id`, nullable), `appointment_id` (uuid FK, nullable), `debt_id` (uuid FK, nullable), `description` (text), `device_recorded_at` (timestamptz NOT NULL), `device_timezone` (text DEFAULT `'America/Asuncion'`), `created_by` (uuid FK -> `profiles.id`), `created_at` (timestamptz DEFAULT `now()`).
8. **`payment_reminders`** (Recordatorios rápidos desde Panel Principal):
   * `id` (uuid PK), `client_id` (uuid FK -> `clients.id`), `appointment_id` (uuid FK, nullable), `amount_gs` (bigint NOT NULL CHECK `> 0`), `note` (text), `due_date` (date), `status` (text DEFAULT `'pending'` CHECK IN `('pending','paid','converted_to_debt')`), `created_by` (uuid FK), `created_at`.
9. **`debts`** (Deudas formales con notificación periódica):
   * `id` (uuid PK), `client_id` (uuid FK -> `clients.id`), `appointment_id` (uuid FK, nullable), `original_amount_gs` (bigint NOT NULL), `remaining_amount_gs` (bigint NOT NULL), `status` (text DEFAULT `'open'` CHECK IN `('open','partial','paid')`), `reminder_interval_days` (int DEFAULT 3), `next_reminder_at` (timestamptz), `reminder_count` (int DEFAULT 0), `created_by` (uuid FK), `created_at`.

### Reglas de Seguridad (RLS) y RPCs Críticos
* **RLS:**
  * `admin` y `stylist` pueden leer/operar sobre citas, transacciones, recordatorios, deudas y clientes del salón (solo `admin` puede crear/editar/eliminar en `clients` y `services`, aunque `stylist` puede leerlos para agendar).
  * `client` (Fase 2) solo puede leer/crear sus propias citas (`client_id` vinculado a su `user_id`), leer servicios activos y leer sus propias deudas. Jamás accede a `transactions` ni datos de otras clientas.
* **RPC `book_appointment_safe`:** Función PostgreSQL transaccional que verifica antes de insertar que no exista solapamiento de horarios (`starts_at < existing_ends_at AND ends_at > existing_starts_at`) para la misma peluquera en citas con `status = 'scheduled'`.

---

## 5. Especificación Funcional y UX/UI por Módulos

### Identidad Visual y Navegación Principal (Regla UX Crítica)
* **Paleta del Salón (basada en el concepto visual):** Fondo crema suave (`#F7F3EE`), tarjetas/headers oscuros elegantes en carbón (`#1E1B18` / `#2A2521`), acentos dorado champagne (`#B8925A`), verde para ingresos (`+Gs.`) y rojo/coral para gastos (`-Gs.`).
* **La Página Principal (`Inicio`) NO es Finanzas:** Al abrir la app, la pantalla principal debe ser **100% operativa de la peluquería**, enfocada en el trabajo diario del salón:
  * **Turnos de Hoy:** Próximas clientas del día con hora, servicio y botón directo `[Finalizar / Cobrar]`.
  * **Recordatorios de Pago Pendiente:** Lista rápida de clientas que indicaron "pagará después" con botones `[Cobrar]` y `[Pasar a Deuda]`, más `+ Nuevo`.
  * **Acciones Rápidas del Salón:** Botón flotante o accesos directos para `+ Agendar Turno`, `+ Cobro Rápido` y `+ Nuevo Gasto`.
  * **Resumen breve del día** (ej. cantidad de citas hoy / pendientes de cobro), sin convertir el Home en un dashboard contable.
* **Barra de Navegación Inferior (4 pestañas):** `Inicio` (Operativa Peluquería) | `Agenda` (Módulo 2) | `Finanzas` (Módulo 1) | `Clientas / Admin` (Módulo 4).

### Módulo 1: Gestión Financiera (Pestaña `Finanzas`)
* **Registro de gastos:** Input numérico gigante en Gs., selector de categoría por chips (predeterminadas + personalizadas), botón rápido `+ Nueva Categoría`, nota opcional y visualización informativa de la **fecha y hora exacta del dispositivo** que se guardará automáticamente (`device_recorded_at`).
* **Dashboard Financiero (estética tarjeta oscura + gráfico de categorías):**
  * Filtro temporal (`Hoy | Semana | Mes | Rango`).
  * KPIs claros: **Total Ganado** (`+Gs.`), **Total Gastado** (`-Gs.`), **Balance Neto**.
  * Desglose visual de gastos por categoría (gráfico donut/barras + lista ordenada de mayor a menor gasto con porcentaje y monto en Gs.) y listado de transacciones recientes con su hora.

### Módulo 2: Gestión de Turnos y Notificación Diaria
* **Agenda:** Selector horizontal de días y lista cronológica. Permite asignar clienta (de las cargadas por Admin), día, hora y servicios opcionales.
* **Botón "Finalizar / Cobrar"** directo en cada cita para ejecutar la máquina de estados en 1 toque.
* **Notificación Diaria Consolidada:**
  * Programada localmente en el dispositivo de la peluquera (ej. 07:30 AM) y recalculada cada vez que se agrega/edita/cancela una cita del día.
  * **Formato estricto:**
    ```text
    HOY LUNES XX/XX/XXXX - Agendas
    Clientas:
        Clienta 1 - horario xxxx
        Clienta 2 - horario xxxx
    ```

### Módulo 3: Cuentas y Persistencia de Sesión
* Pantallas de **Login** y **Register** limpias.
* **Persistencia real:** Al abrir la app, `AuthGate` verifica sesión en `SecureStore` / Supabase Auth y redirige directo a `(tabs)` sin pedir credenciales de nuevo. La sesión solo termina al pulsar **"Cerrar sesión"**.

### Módulo 4: Roles y Panel de Administrador
* Control de acceso por `profiles.role` (`admin` vs `stylist`).
* **Panel Admin:** Exclusivo para crear/editar clientas (`full_name`, `nickname`, `phone`, `notes`) y gestionar catálogo de servicios (`services`). La peluquera ve inmediatamente a estas clientas en su buscador al agendar en el Módulo 2.

### Funciones Adicionales: Recordatorios Rápidos y Deudas
* **En Panel Principal (Inicio):** Sección visible **"Recordatorios de Pago"** con botón `+ Nuevo` para anotar rápidamente quién pagará después y cuánto debe. Cada tarjeta tiene acciones rápidas: `[Cobrar]` (pasa a ingreso real) y `[Pasar a Deuda]`.
* **Gestión de Deudas:** Pestaña o sección para ver todas las deudas activas, registrar **abonos parciales o totales**, y configurar el intervalo de recordatorio (`cada X días`).

### Fase 2: App / Versión Descargable para Clientas
* Segunda app en `apps/client-app` (o modo separado) compartiendo `packages/shared` y el mismo proyecto Supabase.
* Flujo: Registro/Login -> Vinculación automática con ficha de `clients` por teléfono -> Wizard de reserva (1. Elegir servicios -> 2. Elegir día y hueco libre calculado según duración -> 3. Confirmar vía `book_appointment_safe`) -> Vista de "Mis Deudas" + recepción de Push Notifications periódicas enviadas por la Edge Function `debt-reminder-push`.

---

## 6. Plan de Implementación Paso a Paso (Orden de Ejecución)

1. **Setup del Monorepo / Expo + Supabase:** Inicializar `apps/salon-app` con `expo-router`, TypeScript, `packages/shared` y cliente Supabase con `expo-secure-store`.
2. **Migración SQL y Seed:** Aplicar tablas, RLS, `book_appointment_safe` y categorías predeterminadas.
3. **Módulo 3 (Auth + Roles):** Login, Register, Auth Gate persistente y lectura de perfil/rol.
4. **Módulo 4 (Panel Admin):** Alta/edición de clientas y servicios (protegido por rol `admin`).
5. **Módulo 1 (Finanzas):** Registro de gastos con `device_recorded_at`, gestión de categorías y Dashboard financiero.
6. **Módulo 2 (Turnos + Notificación Diaria):** Agenda, asignación de citas, flujo de cobro rápido y servicio de notificación local consolidada.
7. **Recordatorios y Deudas:** CRUD en Panel Principal, conversión a Deuda, abonos parciales y Edge Functions (`daily-agenda-push`, `debt-reminder-push`) listas para Fase 2.
8. **Fase 2 (App Clientas):** Creación de `apps/client-app` consumiendo `packages/shared` y el mismo backend.

---

## 7. Criterios de Aceptación (Checklist de Verificación)
- [ ] Cerrar la app por completo y volver a abrirla mantiene la sesión activa sin volver al Login.
- [ ] Registrar un gasto guarda `device_recorded_at` con la fecha/hora exacta del teléfono y actualiza el Dashboard en Gs. sin decimales.
- [ ] Un usuario con rol `stylist` puede ver y agendar clientas creadas por `admin`, pero no acceder al Panel exclusivo de creación de Admin.
- [ ] La notificación diaria muestra el formato exacto `HOY <DÍA> <DD/MM/YYYY> - Agendas` listando todas las clientas del día.
- [ ] Un recordatorio marcado como "pagará después" o "deuda" no infla el Balance Neto hasta registrar el cobro real (total o parcial).
- [ ] El esquema y RLS permiten conectar la futura app de clientas sin rehacer la base de datos.
