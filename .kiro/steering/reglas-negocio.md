# Reglas de Negocio y Arquitectura — SuBeautyAPP

Portado desde `.agents/rules/01-arquitectura-y-negocio.md`.

## 1. Moneda y Formateo (Guaraníes - Gs.)
- Todos los montos se almacenan como enteros (`bigint` en PostgreSQL, `number` entero en TypeScript). Nunca usar decimales ni `float`.
- En la UI mostrar siempre con prefijo `Gs.` y separador de miles con punto (ejemplo: `Gs. 150.000`).
- Validar siempre `amount_gs > 0` antes de guardar gastos, ingresos, recordatorios o deudas.

## 2. Caja Real vs. Por Cobrar
- **Total Ganado (Ingresos):** suma exclusiva de `transactions` donde `type = 'income'`.
- **Total Gastado:** suma de `transactions` donde `type = 'expense'`.
- **Balance Neto:** `Total Ganado - Total Gastado`.
- **Por Cobrar:** suma de `payment_reminders` (`status = 'pending'`) + `debts.remaining_amount_gs` (`status IN ('open','partial')`). Nunca suma al Balance Neto hasta que entre el dinero.

## 3. Máquina de Estados de Citas y Pagos
- Estados de cita (`appointments.status`): `scheduled`, `completed`, `cancelled`, `no_show`.
- Estados de pago (`appointments.payment_status`): `unpaid`, `paid`, `reminder`, `debt`.
- Al finalizar una cita (`status = 'completed'`), la peluquera elige en 1 toque:
  1. `paid`: inserta `transaction` (`type = 'income'`).
  2. `reminder`: inserta `payment_reminders` (`status = 'pending'`).
  3. `debt`: inserta `debts` (`status = 'open'`, `remaining_amount_gs = original_amount_gs`).
- **Abonos parciales:** cada entrega de dinero sobre una deuda crea una `transaction` (`type = 'income'`, `debt_id`) y resta `remaining_amount_gs`. Si queda saldo > 0, `debts.status = 'partial'`; si llega a 0, `debts.status = 'paid'` y se detienen los recordatorios.

## 4. Fecha/Hora y Notificaciones
- Al registrar gastos (Módulo 1), capturar automáticamente `new Date().toISOString()` como `device_recorded_at` y la zona horaria (`America/Asuncion` por defecto).
- La notificación diaria consolidada de la peluquera debe respetar exactamente este formato:
  ```text
  HOY LUNES XX/XX/XXXX - Agendas
  Clientas:
      Clienta 1 - horario xxxx
      Clienta 2 - horario xxxx
  ```

## 5. UX Principal (Home Operativo vs Módulo 1 Finanzas)
- La página principal (`Inicio`) NO es el dashboard de Finanzas: turnos de hoy con botón `[Finalizar / Cobrar]`, recordatorios de pago pendiente con `[Cobrar]` / `[Pasar a Deuda]` / `+ Nuevo`, y accesos rápidos (`+ Agendar Turno`, `+ Cobro Rápido`, `+ Nuevo Gasto`).
- Módulo 1 (Finanzas) vive en su propia pestaña (`Finanzas`) con estética de tarjeta oscura, gráfico por categorías y lista de transacciones.
- Paleta visual: crema suave (`#F7F3EE`), carbón (`#1E1B18` / `#2A2521`), dorado champagne (`#B8925A`), verde ingresos (`+Gs.`), rojo/coral gastos (`-Gs.`).
- Cero fricción: registrar un gasto, cobrar una cita o crear un recordatorio debe tomar menos de 15 segundos.
