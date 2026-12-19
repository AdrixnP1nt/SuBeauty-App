---
inclusion: always
description: Reglas de negocio, moneda (Gs.), caja real, RPCs, finanzas y panel admin de SuBeautyAPP (Flutter + Supabase).
---

# Reglas de Arquitectura y Negocio — SuBeautyAPP

## 1. Stack Real
- **Flutter (Dart, null safety) + Supabase (PostgreSQL, RLS, Auth, Edge Functions).**
- React Native / Expo eliminado. Prohibido introducir código TS/TSX/Expo.

## 2. Moneda y Formateo (Guaraníes - Gs.)
- `int` en Dart, `bigint` en PostgreSQL. Nunca `double`.
- UI: `formatGs(amount)` (`lib/core/utils/currency.dart`) → `Gs. 150.000`.
- Input: `GsInput` formatea automáticamente (`150000` → `150.000`).
- Validar `amount > 0` antes de guardar cualquier registro financiero.

## 3. Caja Real vs. Por Cobrar
- **Total Ganado:** `SUM(transactions.amount_gs WHERE type = 'income')`.
- **Total Gastado:** `SUM(transactions.amount_gs WHERE type = 'expense')`.
- **Balance Neto:** `Total Ganado - Total Gastado`.
- **Por Cobrar:** `payment_reminders(pending)` + `debts.remaining_amount_gs(open/partial)`. Nunca suma al Balance Neto.

## 4. Máquina de Estados de Citas y Cobros
- Al finalizar cita (`complete_appointment`), 1 toque elige:
  1. `paid` → crea `transaction(income)`.
  2. `reminder` → crea `payment_reminder(pending)`.
  3. `debt` → crea `debt(open)`.
- Abonos parciales: `apply_debt_payment(debt_id, amount_gs)` crea `transaction(income)` y actualiza `remaining_amount_gs` (`partial` o `paid`).
- Monto obligatorio (`> 0`) antes de finalizar.

## 5. RPCs en Supabase
| RPC | Uso |
|-----|-----|
| `book_appointment_safe` | Agenda cita con lock anti-solapamiento |
| `complete_appointment(id, status, amount_gs?)` | Finaliza cita → income / reminder / debt |
| `apply_debt_payment(debt_id, amount_gs)` | Abono parcial/total |
| `settle_payment_reminder(reminder_id)` | Cobra recordatorio → income |
| `convert_reminder_to_debt(reminder_id)` | Convierte recordatorio en deuda |
| `admin_delete_all(table)` | Borra tabla completa (solo admin) |

## 6. Módulos y UX
- **Inicio (Home operativo):** turnos hoy + recordatorios + deudas.
- **Finanzas (5 tabs):** Diario, Calendario, Mensual, Total, Nota (`fin_notes`). Formulario: Ingreso/Gasto/Transferencia. Cuenta y monto obligatorios.
- **Clientas/Admin:** tab Admin visible solo si `profiles.role == 'admin'`. Borrado requiere escribir `ELIMINAR`.
- **Fecha/Hora:** `device_recorded_at = DateTime.now().toUtc().toIso8601String()`, zona `America/Asuncion`.
- **Notificación diaria exacta:**
  ```text
  HOY LUNES DD/MM/YYYY - Agendas
  Clientas:
      Clienta 1 - horario HH:MM
  ```
- **Paleta:** crema `#F7F3EE`, carbón `#1E1B18`, dorado `#B8925A`, income `#2E7D32`, expense `#D9534F`, `tabular-nums`.
