import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '../lib/supabase';
import { assertAmountGs } from '@subeauty/shared';
export function useClients(search) {
    return useQuery({
        queryKey: ['clients', search],
        queryFn: async () => {
            let q = supabase.from('clients').select('*').order('full_name');
            if (search.trim())
                q = q.ilike('full_name', `%${search.trim()}%`);
            const { data, error } = await q;
            if (error)
                throw new Error(error.message);
            return (data ?? []);
        },
    });
}
export function useServices() {
    return useQuery({
        queryKey: ['services'],
        queryFn: async () => {
            const { data, error } = await supabase.from('services').select('*').order('name');
            if (error)
                throw new Error(error.message);
            return (data ?? []);
        },
    });
}
export function useUpsertClient() {
    const qc = useQueryClient();
    return useMutation({
        mutationFn: async (c) => {
            const { id, ...rest } = c;
            const { data, error } = id
                ? await supabase.from('clients').update(rest).eq('id', id).select().single()
                : await supabase.from('clients').insert(rest).select().single();
            if (error)
                throw new Error(error.message);
            return data;
        },
        onSuccess: () => void qc.invalidateQueries({ queryKey: ['clients'] }),
    });
}
export function useUpsertService() {
    const qc = useQueryClient();
    return useMutation({
        mutationFn: async (s) => {
            assertAmountGs(Math.max(1, s.price_gs));
            const { id, ...rest } = s;
            const { data, error } = id
                ? await supabase.from('services').update(rest).eq('id', id).select().single()
                : await supabase.from('services').insert(rest).select().single();
            if (error)
                throw new Error(error.message);
            return data;
        },
        onSuccess: () => void qc.invalidateQueries({ queryKey: ['services'] }),
    });
}
