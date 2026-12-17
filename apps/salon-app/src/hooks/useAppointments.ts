import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Appointment, BookAppointmentSafeArgs, CompleteAppointmentArgs } from '@subeauty/shared';
import { supabase } from '../lib/supabase';
import { localDayBounds } from '../utils/dateHelpers';

export interface AppointmentWithClient extends Appointment {
  clients?: { full_name: string } | null;
}

export function useAppointmentsForDay(dayStart: Date, dayEnd: Date) {
  return useQuery({
    queryKey: ['appointments', dayStart.toISOString()],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('appointments')
        .select('*, clients(full_name)')
        .gte('starts_at', dayStart.toISOString())
        .lt('starts_at', dayEnd.toISOString())
        .order('starts_at');
      if (error) throw new Error(error.message);
      return (data ?? []) as AppointmentWithClient[];
    },
  });
}

export function useTodayAppointments() {
  const { start, end } = localDayBounds();
  return useAppointmentsForDay(start, end);
}

export function useBookAppointment() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (args: BookAppointmentSafeArgs) => {
      const { data, error } = await supabase.rpc('book_appointment_safe', {
        p_client_id: args.p_client_id,
        p_stylist_id: args.p_stylist_id,
        p_starts_at: args.p_starts_at,
        p_ends_at: args.p_ends_at,
        p_service_ids: args.p_service_ids,
        p_notes: args.p_notes,
      });
      if (error) throw new Error(error.message);
      return data as string;
    },
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['appointments'] }),
  });
}

export function useCompleteAppointment() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ p_appointment_id, p_payment_status, p_amount_gs }: CompleteAppointmentArgs) => {
      const { error } = await supabase.rpc('complete_appointment', {
        p_appointment_id,
        p_payment_status,
        p_amount_gs: p_amount_gs ?? null,
      });
      if (error) throw new Error(error.message);
    },
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['appointments'] });
      void qc.invalidateQueries({ queryKey: ['finances'] });
      void qc.invalidateQueries({ queryKey: ['reminders'] });
      void qc.invalidateQueries({ queryKey: ['debts'] });
    },
  });
}
