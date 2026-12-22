-- SuBeautyAPP 0010: preparación arquitectónica para refactor UX
-- - Categorías de gasto alineadas al negocio de peluquería
-- - Campo origin en appointments (peluquera / auto_agenda)
-- - Campo hair_notes en clients (notas técnicas de cabello/coloración)
-- - Campo pending_balance_gs en clients (saldo calculado, desnormalizado para lectura rápida)

-- ── clients: agregar campos para ficha técnica ─────────────────────────────
ALTER TABLE public.clients
  ADD COLUMN IF NOT EXISTS hair_notes text,
  ADD COLUMN IF NOT EXISTS pending_balance_gs bigint NOT NULL DEFAULT 0;

-- ── appointments: agregar campo origin ────────────────────────────────────
ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS origin text NOT NULL DEFAULT 'peluquera'
    CHECK (origin IN ('peluquera', 'auto_agenda'));

-- ── Limpiar categorías y reemplazar por las del negocio ───────────────────
UPDATE public.transactions SET category_id = NULL
  WHERE category_id IN (SELECT id FROM public.expense_categories);

DELETE FROM public.expense_categories;

INSERT INTO public.expense_categories (name, is_default) VALUES
  ('Productos y tinturas',          true),
  ('Insumos y desechables',         true),
  ('Alquiler',                      true),
  ('Luz / Agua / Internet',         true),
  ('Equipos y mantenimiento',       true),
  ('Comisiones y ayudante',         true),
  ('Publicidad',                    true),
  ('Otros',                         true);
