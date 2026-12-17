import { useCallback, useEffect, useState } from 'react';
// Ajustar import según ubicación real: import { supabase } from '../lib/supabase';

interface UseResourceState<T> {
  data: T[];
  loading: boolean;
  error: string | null;
  refresh: () => Promise<void>;
}

/**
 * Plantilla estándar para hooks de lectura desde Supabase con manejo de carga y error.
 */
export function useSupabaseResource<T>(
  fetcher: () => Promise<{ data: T[] | null; error: { message: string } | null }>
): UseResourceState<T> {
  const [data, setData] = useState<T[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const refresh = useCallback(async () => {
    setLoading(true);
    setError(null);
    const result = await fetcher();
    if (result.error) {
      setError(result.error.message);
    } else {
      setData(result.data ?? []);
    }
    setLoading(false);
  }, [fetcher]);

  useEffect(() => {
    void refresh();
  }, [refresh]);

  return { data, loading, error, refresh };
}
