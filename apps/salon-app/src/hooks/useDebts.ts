import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ApplyDebtPaymentArgs, Debt, PaymentReminder } from '@subeauty/shared';
import { assertAmountGs } from '@subeauty/shared';
import { supabase } from '../lib/supabase';

export interface ReminderWithClient extends PaymentReminder {
  clients?: { full_name: string } | null;
}

export interface DebtWithClient extends Debt {
  clients?: { full_name: string } | null;
}

export function usePendingReminders() {
  return useQuery({
    queryKey: ['reminders'],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('payment_reminders')
        .select('*, clients(full_name)')
        .eq('status', 'pending')
        .order('created_at', { ascending: false });
      if (error) throw new Error(error.message);
      return (data ?? []) as ReminderWithClient[];
    },
  });
}

export function useActiveDebts() {
  return useQuery({
    queryKey: ['debts'],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('debts')
        .select('*, clients(full_name)')
        .in('status', ['open', 'partial'])
        .order('created_at', { ascending: false });
      if (error) throw new Error(error.message);
      return (data ?? []) as DebtWithClient[];
    },
  });
}

export function useCreateReminder() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (vars: { client_id: string; amount_gs: number; note?: string; due_date?: string | null }) => {
      assertAmountGs(vars.amount_gs);
      const { error } = await supabase.from('payment_reminders').insert({
        client_id: vars.client_id,
        amount_gs: vars.amount_gs,
        note: vars.note ?? null,
        due_date: vars.due_date ?? null,
      });
      if (error) throw new Error(error.message);
    },
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['reminders'] }),
  });
}

export function useSettleReminder() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (reminder_id: string) => {
      const { error } = await supabase.rpc('settle_payment_reminder', { p_reminder_id: reminder_id });
      if (error) throw new Error(error.message);
    },
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['reminders'] });
      void qc.invalidateQueries({ queryKey: ['finances'] });
    },
  });
}

export function useConvertReminderToDebt() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (reminder_id: string) => {
      const { error } = await supabase.rpc('convert_reminder_to_debt', { p_reminder_id: reminder_id });
      if (error) throw new Error(error.message);
    },
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['reminders'] });
      void qc.invalidateQueries({ queryKey: ['debts'] });
    },
  });
}

export function useApplyDebtPayment() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ p_debt_id, p_amount_gs }: ApplyDebtPaymentArgs) => {
      assertAmountGs(p_amount_gs);
      const { error } = await supabase.rpc('apply_debt_payment', {
        p_debt_id,
        p_amount_gs: Math.trunc(p_amount_gs),
      });
      if (error) throw new Error(error.message);
    },
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['debts'] });
      void qc.invalidateQueries({ queryKey: ['finances'] });
    },
  });
}

export function useUpdateDebtInterval() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ debt_id, interval_days }: { debt_id: string; interval_days: number }) => {
      const { error } = await supabase
        .from('debts')
        .update({
          reminder_interval_days: Math.max(1, Math.trunc(interval_days)),
          next_reminder_at: new Date(Date.now() + Math.max(1, interval_days) * 86400000).toISOString(),
        })
        .eq('id', debt_id);
      if (error) throw new Error(error.message);
    },
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['debts'] }),
  });
}
