---
description: Reglas de negocio, moneda (Gs.), máquina de estados de citas/cobros y notificaciones de SuBeautyAPP.
---

# Reglas de Arquitectura y Negocio — SuBeautyAPP

## 1. Moneda y Formateo (Guaraníes - Gs.)
- Todos los montos se almacenan como enteros (`bigint` en PostgreSQL, `number` entero en TypeScript). **Nunca usar decimales** ni `float`.
- En la UI mostrar siempre con prefijo `Gs.` y separador de miles con punto (ejemplo: `Gs. 150.000`).
- Validar siempre `amount_gs > 0` antes de guardar gastos, ingresos, recordatorios o deudas.

## 2. Caja Real vs. Por Cobrar
- **Total Ganado (Ingresos):** Suma exclusiva de `transactions` donde `type = 'income'`.
- **Total Gastado:** Suma de `transactions` donde `type = 'expense'`.
- **Balance Neto:** `Total Ganado - Total Gastado`.
- **Por Cobrar:** Suma de `payment_reminders` (`status = 'pending'`) + `debts.remaining_amount_gs` (`status IN ('open', 'partial')`). Nunca debe sumarse al Balance Neto hasta que entre el dinero.

## 3. Máquina de Estados de Citas y Pagos
- Al finalizar una cita (`status = 'completed'`), la peluquera elige en 1 toque:
  1. `paid`: Inserta `transaction` (`type = 'income'`).
  2. `reminder`: Inserta `payment_reminders` (`status = 'pending'`).
  3. `debt`: Inserta `debts` (`status = 'open'`, `remaining_amount_gs = original_amount_gs`).
- **Abonos parciales:** Cada entrega de dinero sobre una deuda crea una `transaction` (`type = 'income'`, `debt_id`) y resta `remaining_amount_gs`. Si queda saldo > 0, `debts.status = 'partial'`; si llega a 0, `debts.status = 'paid'`.

## 4. Fecha/Hora y Notificaciones
- Al registrar gastos en el Módulo 1, capturar automáticamente `new Date().toISOString()` como `device_recorded_at` y la zona horaria (`America/Asuncion` por defecto).
- La notificación diaria consolidada de la peluquera debe respetar exactamente este formato:
  ```text
  HOY LUNES XX/XX/XXXX - Agendas
  Clientas:
      Clienta 1 - horario xxxx
      Clienta 2 - horario xxxx
  ```

## 5. UX Principal (Home Operativo vs Módulo 1 Finanzas)
- **La página principal (`Inicio`) NO es el Dashboard de Finanzas.** Debe centrarse en la operativa diaria de la peluquería: turnos de hoy, recordatorios de pago pendiente, cobros rápidos y accesos directos del salón.
- **Módulo 1 (Finanzas)** vive en su propia pestaña dedicada (`Finanzas`) con la estética de tarjeta oscura, gráfico por categorías y lista de transacciones.
- **Paleta visual:** Crema suave (`#F7F3EE`), carbón elegante (`#1E1B18`), dorado champagne (`#B8925A`).
