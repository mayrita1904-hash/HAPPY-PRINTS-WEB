-- Precio total por nivel (tipo de precio "Por cantidad: el precio baja con más piezas").
-- La administradora captura "a partir de N piezas → $total por esas N piezas" (ej. 12 → $500).
-- Guardar el total tal cual evita redondeos ($41.67 × 12 = $500.04). El precio por pieza
-- (columna precio) se sigue guardando como respaldo y para niveles viejos sin total.
-- RLS: la tabla precios_niveles ya tiene sus políticas (supabase_rls.sql); una columna nueva no
-- necesita políticas adicionales.
alter table precios_niveles add column if not exists precio_total numeric(12,2);
