/** Tipos compartidos del esquema PostgreSQL de SuBeautyAPP (montos *_gs siempre enteros). */

export type Role = 'admin' | 'stylist' | 'client';
export type AppointmentStatus = 'scheduled' | 'completed' | 'cancelled' | 'no_show';
export type PaymentStatus = 'unpaid' | 'paid' | 'reminder' | 'debt';
export type TransactionType = 'income' | 'expense';
export type ReminderStatus = 'pending' | 'paid' | 'converted_to_debt';
export type DebtStatus = 'open' | 'partial' | 'paid';

export interface Profile {
  id: string;
  full_name: string | null;
  role: Role;
  phone: string | null;
  push_token: string | null;
  is_active: boolean;
  created_at: string;
}

export interface Client {
  id: string;
  user_id: string | null;
  full_name: string;
  nickname: string | null;
  phone: string | null;
  notes: string | null;
  created_by: string | null;
  created_at: string;
}

export interface Service {
  id: string;
  name: string;
  duration_minutes: number;
  price_gs: number;
  is_active: boolean;
  created_at: string;
}

export interface Appointment {
  id: string;
  client_id: string;
  stylist_id: string | null;
  starts_at: string;
  ends_at: string;
  status: AppointmentStatus;
  payment_status: PaymentStatus;
  total_amount_gs: number;
  notes: string | null;
  source: 'salon_app' | 'client_app';
  created_at: string;
}

export interface AppointmentService {
  id: string;
  appointment_id: string;
  service_id: string;
  price_snapshot_gs: number;
}

export interface ExpenseCategory {
  id: string;
  name: string;
  is_default: boolean;
  created_by: string | null;
  is_active: boolean;
}

export interface Transaction {
  id: string;
  type: TransactionType;
  amount_gs: number;
  category_id: string | null;
  appointment_id: string | null;
  debt_id: string | null;
  description: string | null;
  device_recorded_at: string;
  device_timezone: string;
  created_by: string | null;
  created_at: string;
}

export interface PaymentReminder {
  id: string;
  client_id: string;
  appointment_id: string | null;
  amount_gs: number;
  note: string | null;
  due_date: string | null;
  status: ReminderStatus;
  created_by: string | null;
  created_at: string;
}

export interface Debt {
  id: string;
  client_id: string;
  appointment_id: string | null;
  original_amount_gs: number;
  remaining_amount_gs: number;
  status: DebtStatus;
  reminder_interval_days: number;
  next_reminder_at: string | null;
  reminder_count: number;
  created_by: string | null;
  created_at: string;
}

/** Payload del RPC transaccional book_appointment_safe. */
export interface BookAppointmentSafeArgs {
  p_client_id: string;
  p_stylist_id: string;
  p_starts_at: string;
  p_ends_at: string;
  p_service_ids: string[];
  p_notes: string | null;
}

/** Payload del RPC complete_appointment (1 toque: estado + efecto financiero). */
export interface CompleteAppointmentArgs {
  p_appointment_id: string;
  p_payment_status: 'paid' | 'reminder' | 'debt';
  /** Opcional: monto final en Gs. cuando la cita se agendó sin servicios (total 0). */
  p_amount_gs?: number | null;
}

/** Payload del RPC apply_debt_payment (abono parcial o total). */
export interface ApplyDebtPaymentArgs {
  p_debt_id: string;
  p_amount_gs: number;
}
