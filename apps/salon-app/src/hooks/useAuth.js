import { useEffect } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '../lib/supabase';
export function useSession() {
    const qc = useQueryClient();
    const query = useQuery({
        queryKey: ['session'],
        queryFn: async () => (await supabase.auth.getSession()).data.session,
        staleTime: Infinity,
    });
    // Mantiene la caché al día con refresh de token, login/logout y TOKEN_REFRESHED.
    useEffect(() => {
        const { data: { subscription } } = supabase.auth.onAuthStateChange((_event, session) => {
            qc.setQueryData(['session'], session);
        });
        return () => subscription.unsubscribe();
    }, [qc]);
    return query;
}
export function useMyProfile() {
    const { data: session } = useSession();
    return useQuery({
        queryKey: ['my-profile', session?.user.id],
        enabled: !!session?.user.id,
        queryFn: async () => {
            const { data, error } = await supabase
                .from('profiles')
                .select('id, full_name, role, phone, push_token, is_active, created_at')
                .eq('id', session.user.id)
                .single();
            if (error)
                throw new Error(error.message);
            return data;
        },
    });
}
export function useSignIn() {
    const qc = useQueryClient();
    return useMutation({
        mutationFn: async ({ email, password }) => {
            const { error } = await supabase.auth.signInWithPassword({ email, password });
            if (error)
                throw new Error(error.message);
        },
        onSuccess: () => void qc.invalidateQueries({ queryKey: ['session'] }),
    });
}
export function useSignUp() {
    const qc = useQueryClient();
    return useMutation({
        mutationFn: async ({ email, password, full_name, phone, }) => {
            const { error } = await supabase.auth.signUp({
                email,
                password,
                options: { data: { full_name, phone: phone ?? null } },
            });
            if (error)
                throw new Error(error.message);
        },
        onSuccess: () => void qc.invalidateQueries({ queryKey: ['session'] }),
    });
}
export function useSignOut() {
    const qc = useQueryClient();
    return useMutation({
        mutationFn: async () => {
            await supabase.auth.signOut();
            qc.clear();
        },
    });
}
