-- Happy Prints — Colecciones del catálogo (por ocasión, temporada y empresas)
-- Ejecutar una sola vez en Supabase -> Editor SQL -> Run
--
-- Una colección agrupa productos que YA existen, sin duplicarlos: la misma
-- Taza Mágica puede estar en "Tazas" (su categoría), en "Regalos de Navidad",
-- en "Para Mamá" y en "Regalos corporativos" a la vez.
--
-- tipo:
--   'temporada' -> solo se ve en el sitio entre sus fechas (ej. Navidad).
--   'ocasion'   -> siempre visible en "Por ocasión". Si tiene fechas, además
--                  se destaca en la franja grande del inicio durante esas fechas.
--   'empresa'   -> sección "Para empresas".
-- Las fechas son mes/día y se repiten cada año (pueden cruzar de año,
-- ej. 1 de diciembre -> 6 de enero). Una colección sin productos activos
-- no se muestra en el sitio, y el panel admin avisa ~3 semanas antes de que
-- empiece cada temporada para revisarla.

create table colecciones (
  id bigint generated always as identity primary key,
  nombre text not null,
  slug text not null unique,
  tipo text not null default 'ocasion' check (tipo in ('ocasion', 'temporada', 'empresa')),
  descripcion text,
  imagen_url text,
  inicio_mes int check (inicio_mes between 1 and 12),
  inicio_dia int check (inicio_dia between 1 and 31),
  fin_mes int check (fin_mes between 1 and 12),
  fin_dia int check (fin_dia between 1 and 31),
  activo boolean not null default true,
  orden int not null default 1,
  creado_en timestamptz not null default now()
);

create table producto_colecciones (
  producto_id bigint not null references productos(id) on delete cascade,
  coleccion_id bigint not null references colecciones(id) on delete cascade,
  primary key (producto_id, coleccion_id)
);
create index producto_colecciones_coleccion_idx on producto_colecciones(coleccion_id);

-- RLS: lectura pública (el catálogo la necesita sin login), escritura solo la administradora
alter table colecciones enable row level security;
create policy "Lectura publica colecciones" on colecciones
  for select using (true);
create policy "Escritura admin colecciones" on colecciones
  for insert with check (exists (select 1 from perfiles where id = auth.uid() and rol = 'admin'));
create policy "Actualizacion admin colecciones" on colecciones
  for update using (exists (select 1 from perfiles where id = auth.uid() and rol = 'admin'));
create policy "Borrado admin colecciones" on colecciones
  for delete using (exists (select 1 from perfiles where id = auth.uid() and rol = 'admin'));

alter table producto_colecciones enable row level security;
create policy "Lectura publica producto_colecciones" on producto_colecciones
  for select using (true);
create policy "Escritura admin producto_colecciones" on producto_colecciones
  for insert with check (exists (select 1 from perfiles where id = auth.uid() and rol = 'admin'));
create policy "Actualizacion admin producto_colecciones" on producto_colecciones
  for update using (exists (select 1 from perfiles where id = auth.uid() and rol = 'admin'));
create policy "Borrado admin producto_colecciones" on producto_colecciones
  for delete using (exists (select 1 from perfiles where id = auth.uid() and rol = 'admin'));

-- ── Colecciones iniciales (fechas sugeridas, se cambian desde el panel) ──
insert into colecciones (nombre, slug, tipo, descripcion, imagen_url, inicio_mes, inicio_dia, fin_mes, fin_dia, orden) values
  ('Regalos de Navidad', 'navidad', 'temporada', 'Personalizados con su nombre, su foto o su frase favorita. Hechos en Toluca.', null, 12, 1, 1, 6, 1),
  ('San Valentín', 'san-valentin', 'temporada', 'Detalles para tu persona favorita, con su foto o su nombre.', null, 1, 20, 2, 14, 2),
  ('Fiestas Patrias', 'fiestas-patrias', 'temporada', 'Todo para tu noche mexicana: vasos, playeras y recuerdos.', null, 8, 20, 9, 16, 3),
  ('Día de Muertos', 'dia-de-muertos', 'temporada', 'Recuerdos y detalles de temporada personalizados.', null, 10, 15, 11, 2, 4),
  ('Graduación', 'graduacion', 'ocasion', 'Recuerdos para la generación: tazas, vasos y botellas con su nombre.', '/assets/images/celeb-graduaciones.webp', 5, 20, 7, 20, 10),
  ('Fiesta de Niños', 'fiesta-de-ninos', 'ocasion', 'Dulceros, box lunch, invitaciones y recuerdos.', '/assets/images/celeb-cumpleanos.webp', null, null, null, null, 11),
  ('Para Mamá', 'para-mama', 'ocasion', 'Regalos con su foto o su frase favorita.', null, 4, 15, 5, 10, 12),
  ('Para Papá', 'para-papa', 'ocasion', 'Termos, tazas y más con su nombre.', null, 5, 20, 6, 21, 13),
  ('Día del Maestro', 'dia-del-maestro', 'ocasion', 'Un detalle para agradecer todo el año.', null, 5, 1, 5, 15, 14),
  ('Día del Niño', 'dia-del-nino', 'ocasion', 'Botellas, vasos y playeras con su personaje favorito.', null, 4, 1, 4, 30, 15),
  ('Bautizo', 'bautizo', 'ocasion', 'Recuerdos e invitaciones.', '/assets/images/celeb-baby-showers.webp', null, null, null, null, 16),
  ('Despedida de Soltera', 'despedida-de-soltera', 'ocasion', 'Vasos, playeras y detalles para el grupo.', '/assets/images/celeb-bodas.webp', null, null, null, null, 17),
  ('Despedida de Soltero', 'despedida-de-soltero', 'ocasion', 'Vasos, tarros y playeras para el grupo.', null, null, null, null, null, 18),
  ('Jubilación', 'jubilacion', 'ocasion', 'Un recuerdo para celebrar una carrera.', null, null, null, null, null, 19),
  ('Regalos corporativos', 'regalos-corporativos', 'empresa', 'Termos, plumas y agendas con tu logo.', null, null, null, null, null, 30),
  ('Uniformes', 'uniformes', 'empresa', 'Playeras tipo polo y sudaderas bordadas o estampadas.', null, null, null, null, null, 31),
  ('Papelería con tu marca', 'papeleria-con-tu-marca', 'empresa', 'Sellos, tarjetas de presentación, etiquetas y credenciales.', null, null, null, null, null, 32);

-- ── Productos iniciales de cada colección (los mismos de la vista previa) ──
-- Navidad: Taza Mágica, Taza Pareja, Termo Yeti, Sudadera con Capucha, Tarro Satinado, Agenda Semanal, Termo Bala
insert into producto_colecciones (producto_id, coleccion_id)
  select p.id, c.id from productos p, colecciones c
  where c.slug = 'navidad' and p.id in (5, 9, 21, 15, 68, 28, 63);

-- Graduación y Fiesta de Niños: los productos que ya tienen esas categorías
insert into producto_colecciones (producto_id, coleccion_id)
  select p.id, c.id from productos p
  join categorias cat on cat.id = p.categoria_id
  join colecciones c on c.slug = 'graduacion'
  where cat.nombre = 'Graduación';
insert into producto_colecciones (producto_id, coleccion_id)
  select p.id, c.id from productos p
  join categorias cat on cat.id = p.categoria_id
  join colecciones c on c.slug = 'fiesta-de-ninos'
  where cat.nombre = 'Fiesta de Niños';

-- Empresas
insert into producto_colecciones (producto_id, coleccion_id)
  select p.id, c.id from productos p, colecciones c
  where c.slug = 'regalos-corporativos' and (p.categoria_id in (4, 6, 7));   -- termos, libretas/agendas, plumas
insert into producto_colecciones (producto_id, coleccion_id)
  select p.id, c.id from productos p, colecciones c
  where c.slug = 'uniformes' and p.categoria_id in (2, 3, 13);              -- playeras, sudaderas, bordados
insert into producto_colecciones (producto_id, coleccion_id)
  select p.id, c.id from productos p, colecciones c
  where c.slug = 'papeleria-con-tu-marca' and p.categoria_id in (26, 27, 28, 30); -- sellos, etiquetas, credenciales, publicidad
