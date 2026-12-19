---
inclusion: always
---

# Reglas de Negocio — SuBeautyAPP (Flutter + Supabase)

## 1. Moneda — Guaraníes (Gs.)
- `int` en Dart, `bigint` en PostgreSQL. Nunca `double`.
- UI: `formatGs(amount)` de `lib/core/utils/currency.dart` → `Gs. 150.000`.
- Input: `GsInput` widget formatea automáticamente mientras se escribe (150000 → 150.000).
- Validar `amount > 0` antes de guardar cualquier registro financiero.

## 2. Caja Real vs. Por Cobrar
- **Total Ganado:** `SUM(transactions.amount_gs WHERE type = 'income')`.
- **Total Gastado:** `SUM(transactions.amount_gs WHERE type = 'expense')`.
- **Balance Neto:** `Total Ganado - Total Gastado`.
- **Por Cobrar:** `payment_reminders(pending)` + `debts.remaining_amount_gs(open/partial)`. Nunca suma al Balance Neto.

## 3. Máquina de Estados de Citas
- Al finalizar una cita, 1 toque elige:
  1. `paid` → RPC `complete_appointment` → crea `transaction(income)`.
  2. `reminder` → RPC → crea `payment_reminder(pending)`.
  3. `debt` → RPC → crea `debt(open)`.
- Abonos parciales: RPC `apply_debt_payment` crea `transaction(income)` y actualiza `remaining_amount_gs`.
- Monto obligatorio antes de finalizar (no puede ser 0).

## 4. RPCs disponibles en Supabase
| RPC | Descripción |
|-----|-------------|
| `book_appointment_safe` | Crea cita con lock anti-solapamiento |
| `complete_appointment(id, status, amount_gs?)` | Finaliza cita → income / reminder / debt |
| `apply_debt_payment(debt_id, amount_gs)` | Abono parcial/total de deuda |
| `settle_payment_reminder(reminder_id)` | Cobra recordatorio → income |
| `convert_reminder_to_debt(reminder_id)` | Convierte recordatorio en deuda formal |
| `admin_delete_all(table)` | Borra todos los registros de una tabla (solo admin) |

## 5. Módulo Finanzas — 5 vistas
- **Diario:** movimientos agrupados por día con emoji de categoría.
- **Calendario:** grid mensual con montos por día.
- **Mensual:** historial 12 meses.
- **Total:** cuentas (Efectivo/Banco/Tarjeta) + desglose por categoría.
- **Nota:** notas libres por fecha (`fin_notes`).
- Formulario: 3 tipos (Ingreso/Gasto/Transferencia). Cuenta y monto son obligatorios.
- Ingresos: selección de servicios del salón (pre-llena monto) o ingreso personalizado libre.
- Gastos: grid 2 columnas de categorías con emoji + campo para nueva categoría personalizada permanente.

## 6. Panel Admin
- Tab `⚙️ Admin` visible solo para `profiles.role == 'admin'`.
- Botones de borrado son `IconButton(Icons.delete_outline)` discretos.
- Confirmación requiere escribir "ELIMINAR" en el diálogo.
- Tras borrar: invalida todos los providers (finanzas, home, clientas, servicios).

## 7. Fecha/Hora
- `device_recorded_at`: `DateTime.now().toUtc().toIso8601String()`.
- Zona horaria operativa: `America/Asuncion`.
- Notificación diaria formato exacto:
  ```
  HOY LUNES DD/MM/YYYY - Agendas
  Clientas:
      Clienta 1 - horario HH:MM
  ```

## 8. UX / Paleta
- Crema `#F7F3EE`, carbón `#1E1B18`, dorado `#B8925A`, income `#2E7D32`, expense `#D9534F`.
- Fondo animado RadialGradient global (dorado → crema → crema oscuro → carbón).
- Todos los `Scaffold` usan `backgroundColor: Colors.transparent`.
- Estética editorial/boutique: sin sombras pesadas, bordes 1px, tipografía clara con `tabular-nums` para montos.
