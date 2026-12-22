-- SuBeautyAPP: reemplaza todas las categorías con emoji por versiones solo texto.
-- Las transacciones que apuntan a categorías viejas quedan con category_id = NULL
-- (la columna ya admite NULL), lo cual es el comportamiento correcto para registros históricos.

-- 1. Desligar transacciones de las categorías que se van a borrar
UPDATE public.transactions SET category_id = NULL
WHERE category_id IN (SELECT id FROM public.expense_categories);

-- 2. Borrar todas las categorías (incluyendo las personalizadas con emoji)
DELETE FROM public.expense_categories;

-- 3. Reinsertar solo con texto, sin emoji
INSERT INTO public.expense_categories (name, is_default) VALUES
  ('Comida',                    true),
  ('Entretenimiento',           true),
  ('Transporte',                true),
  ('Cultura',                   true),
  ('Mantenimiento del hogar',   true),
  ('Ropa',                      true),
  ('Productos de belleza',      true),
  ('Salud',                     true),
  ('Educacion',                 true),
  ('Regalos',                   true),
  ('Productos de peluqueria',   true),
  ('Alquiler y servicios',      true),
  ('Insumos y desechables',     true),
  ('Mantenimiento y equipos',   true),
  ('Otros',                     true);
