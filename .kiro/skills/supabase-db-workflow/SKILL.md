---
name: supabase-db-workflow
description: Procedimiento para trabajar con el esquema PostgreSQL de SuBeautyAPP, políticas RLS, RPCs y Edge Functions.
---

# Skill: Flujo de Base de Datos y Backend Supabase

## Reglas del esquema
1. Todo campo monetario termina en `_gs` y usa `bigint` (`> 0` o `>= 0`).
2. Toda tabla nueva: `ALTER TABLE ... ENABLE ROW LEVEL SECURITY`.
3. Usar `public.get_my_role()` en políticas sobre `profiles` para evitar recursión.
4. Nuevas migraciones en `supabase/migrations/` con número secuencial (`0006_...`).

## Tablas actuales (resumen)
| Tabla | Descripción |
|-------|-------------|
| `profiles` | Extiende auth.users. Trigger crea admin al primer registro. |
| `clients` | Fichas de clientas creadas por admin. |
| `services` | Catálogo de servicios con `price_gs`. |
| `appointments` | Citas (solo via RPC). |
| `appointment_services` | N:M citas-servicios. |
| `expense_categories` | Categorías con emoji. UNIQUE en `name`. |
| `transactions` | type: income/expense/transfer. `account_id`, `to_account_id`, `tag`. |
| `payment_reminders` | Por cobrar rápido. |
| `debts` | Deudas formales con abonos parciales. |
| `fin_accounts` | Cuentas financieras: cash/bank/card. |
| `fin_notes` | Notas libres por fecha. |

## RPCs disponibles
- `book_appointment_safe(client_id, stylist_id, starts_at, ends_at, service_ids[], notes?)` → uuid
- `complete_appointment(appointment_id, payment_status, amount_gs?)` → void
- `apply_debt_payment(debt_id, amount_gs)` → void
- `settle_payment_reminder(reminder_id)` → void
- `convert_reminder_to_debt(reminder_id)` → void
- `admin_delete_all(table)` → void (solo admin)
- `get_my_role()` → text (helper interno)

## Edge Functions (Fase 2)
- `daily-agenda-push`: 07:30 Asunción, notificación consolidada a peluquera.
- `debt-reminder-push`: diario, deudas `open/partial` con `next_reminder_at <= now()`.
- Ambas usan `SUPABASE_SERVICE_ROLE_KEY` del lado servidor (nunca en cliente).
