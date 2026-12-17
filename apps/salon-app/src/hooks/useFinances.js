import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { assertAmountGs } from '@subeauty/shared';
import { supabase } from '../lib/supabase';
import { TZ } from '../utils/dateHelpers';
export function useTransactions(from, to) {
    return useQuery({
        queryKey: ['finances', from.toISOString(), to.toISOString()],
        queryFn: async () => {
            const { data, error } = await supabase
                .from('transactions')
                .select('*, expense_categories(name)')
                .gte('created_at', from.toISOString())
                .lte('created_at', to.toISOString())
                .order('created_at', { ascending: false });
            if (error)
                throw new Error(error.message);
            return (data ?? []);
        },
    });
}
/** Balance Neto solo con Caja Real: income - expense. Por Cobrar nunca entra acá. */
export function useFinanceSummary(from, to) {
    const q = useTransactions(from, to);
    const summary = { totalIncome: 0, totalExpense: 0, balance: 0 };
    for (const t of q.data ?? []) {
        if (t.type === 'income')
            summary.totalIncome += t.amount_gs;
        else
            summary.totalExpense += t.amount_gs;
    }
    summary.balance = summary.totalIncome - summary.totalExpense;
    return { ...q, summary };
}
export function useExpenseCategories() {
    return useQuery({
        queryKey: ['expense-categories'],
        queryFn: async () => {
            const { data, error } = await supabase
                .from('expense_categories')
                .select('*')
                .eq('is_active', true)
                .order('is_default', { ascending: false });
            if (error)
                throw new Error(error.message);
            return (data ?? []);
        },
    });
}
export function useCreateCategory() {
    const qc = useQueryClient();
    return useMutation({
        mutationFn: async (name) => {
            const { error } = await supabase.from('expense_categories').insert({ name: name.trim() });
            if (error)
                throw new Error(error.message);
        },
        onSuccess: () => void qc.invalidateQueries({ queryKey: ['expense-categories'] }),
    });
}
export function useRegisterTransaction() {
    const qc = useQueryClient();
    return useMutation({
        mutationFn: async (vars) => {
            const amount = assertAmountGs(vars.amount_gs);
            const { error } = await supabase.from('transactions').insert({
                type: vars.type,
                amount_gs: amount,
                category_id: vars.category_id ?? null,
                description: vars.description ?? null,
                device_recorded_at: new Date().toISOString(),
                device_timezone: TZ,
            });
            if (error)
                throw new Error(error.message);
        },
        onSuccess: () => void qc.invalidateQueries({ queryKey: ['finances'] }),
    });
}
