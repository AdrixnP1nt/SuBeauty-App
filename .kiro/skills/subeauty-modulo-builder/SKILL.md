---
name: subeauty-modulo-builder
description: >-
  Guía paso a paso para implementar módulos de SuBeautyAPP (Auth, Admin, Finanzas,
  Turnos/Notificaciones, Recordatorios y Deudas) respetando UX rápida en Gs. y Supabase.
---

# Skill: Construcción de Módulos SuBeautyAPP

Usa esta skill cada vez que vayas a crear o modificar pantallas, hooks o flujos de un módulo de **SuBeautyAPP**.

## Pasos de Ejecución
1. **Identifica el módulo y fase:**
   - **Módulo 1 (Finanzas):** `transactions`, `expense_categories`, `device_recorded_at`, Dashboard (Ganado, Gastado, Desglose, Balance Neto).
   - **Módulo 2 (Turnos + Notificación diaria):** `appointments`, `book_appointment_safe`, `expo-notifications` con formato consolidado diario.
   - **Módulo 3 (Auth):** `(auth)/login`, `(auth)/register`, `SecureStore` persistence, `AuthGate`.
   - **Módulo 4 (Admin):** CRUD `clients` y `services` protegido por `role === 'admin'`.
   - **Recordatorios y Deudas:** `payment_reminders`, `debts`, abonos parciales.
2. **Usa las plantillas base:**
   - Para pantallas: toma `.agents/templates/screen-template.tsx`.
   - Para acceso a datos: toma `.agents/templates/supabase-hook-template.ts`.
   - Para formateo de moneda: toma `.agents/templates/currency-gs.ts`.
3. **Aplica UX de Salón (Cero Fricción):**
   - Inputs numéricos de montos con teclado numérico y formato `Gs.`.
   - Acciones principales alcanzables en 1-2 toques (ej. botón `Cobrar` directo en tarjeta de cita o recordatorio).
   - Estados vacíos y carga claros en español.
4. **Verifica antes de cerrar:**
   - Ejecuta `.agents/scripts/check-secrets.ps1` y `.agents/scripts/verify-workspace.ps1` (PowerShell en la raíz del workspace).
