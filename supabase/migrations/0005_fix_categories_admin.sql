-- SuBeautyAPP: categorías sin duplicados + panel admin

-- Agregar constraint UNIQUE en name si no existe
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'expense_categories_name_key'
      AND conrelid = 'public.expense_categories'::regclass
  ) THEN
    ALTER TABLE public.expense_categories ADD CONSTRAINT expense_categories_name_key UNIQUE (name);
  END IF;
END;
$$;

-- Limpiar duplicados dejando solo la copia con el id menor
DELETE FROM public.expense_categories a
USING public.expense_categories b
WHERE a.id > b.id AND a.name = b.name;

-- Seed limpio
INSERT INTO public.expense_categories (name, is_default) VALUES
  ('🍔 Comida', true),
  ('🎉 Entretenimiento', true),
  ('🚌 Transporte', true),
  ('🎭 Cultura', true),
  ('🛋️ Mantenimiento del hogar', true),
  ('👕 Ropa', true),
  ('💄 Productos de belleza', true),
  ('🏥 Salud', true),
  ('📚 Educación', true),
  ('🎁 Regalos', true),
  ('💈 Productos de peluquería', true),
  ('🏠 Alquiler y servicios', true),
  ('🧴 Insumos y desechables', true),
  ('🔧 Mantenimiento y equipos', true),
  ('📦 Otros', true)
ON CONFLICT (name) DO NOTHING;

-- Función RPC para que solo el admin pueda borrar todo
CREATE OR REPLACE FUNCTION public.admin_delete_all(p_table text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF public.get_my_role() <> 'admin' THEN
    RAISE EXCEPTION 'Solo el administrador puede realizar esta acción';
  END IF;
  CASE p_table
    WHEN 'appointments'    THEN DELETE FROM public.appointments;
    WHEN 'transactions'    THEN DELETE FROM public.transactions;
    WHEN 'clients'         THEN DELETE FROM public.clients;
    WHEN 'services'        THEN DELETE FROM public.services;
    WHEN 'payment_reminders' THEN DELETE FROM public.payment_reminders;
    WHEN 'debts'           THEN DELETE FROM public.debts;
    WHEN 'fin_notes'       THEN DELETE FROM public.fin_notes;
    ELSE RAISE EXCEPTION 'Tabla no permitida: %', p_table;
  END CASE;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_delete_all(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_all(text) TO authenticated;
