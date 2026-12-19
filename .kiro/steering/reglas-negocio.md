# Reglas de Negocio — SuBeautyAPP (Flutter + Supabase)

## 1. Moneda y Formateo (Guaraníes - Gs.)
- Montos como `int` en Dart, `bigint` en PostgreSQL. Nunca `double` ni decimales.
- UI: `formatGs(amount)` de `lib/core/utils/currency.dart` → `Gs. 150.000`.
- Validar `amount > 0` antes de guardar gastos, ingresos, recordatorios o deudas.

## 2. Caja Real vs. Por Cobrar
- **Total Ganado:** `SUM(transactions.amount_gs WHERE type = 'income')`.
- **Total Gastado:** `SUM(transactions.amount_gs WHERE type = 'expense')`.
- **Balance Neto:** `Total Ganado - Total Gastado`.
- **Por Cobrar:** `payment_reminders` (`pending`) + `debts.remaining_amount_gs` (`open/partial`). Nunca suma al Balance Neto.

## 3. Máquina de Estados de Citas y Pagos
- Al finalizar una cita (`status = 'completed'`), la peluquera elige en 1 toque:
  1. `paid` → RPC `complete_appointment` crea `transaction(income)`.
  2. `reminder` → RPC crea `payment_reminder(pending)`.
  3. `debt` → RPC crea `debt(open)`.
- Abonos parciales: `apply_debt_payment` crea `transaction(income)` y actualiza `remaining_amount_gs`.

## 4. Fecha/Hora
- `device_recorded_at`: `DateTime.now().toUtc().toIso8601String()`.
- Zona horaria operativa: `America/Asuncion`.

## 5. Notificación Diaria (formato estricto)
```
HOY LUNES DD/MM/YYYY - Agendas
Clientas:
    Clienta 1 - horario HH:MM
    Clienta 2 - horario HH:MM
```

## 6. UX
- Home (`/`): turnos de hoy + recordatorios + deudas + acciones rápidas. NO es el dashboard contable.
- Finanzas (`/finanzas`): KPIs de caja real + registro de gastos + desglose por categoría.
- Paleta: crema `#F7F3EE`, carbón `#1E1B18`, dorado `#B8925A`, income `#2E7D32`, expense `#D9534F`.
