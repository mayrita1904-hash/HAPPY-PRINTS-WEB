-- Happy Prints — Solo la cuenta happyprints.contacto@gmail.com puede administrar
-- Ejecutar una sola vez en Supabase -> SQL Editor -> Run. Se puede volver a correr sin problema.
--
-- Por qué: las primeras tablas (productos, categorias, precios, fotos, cotizaciones, etc.) se
-- crearon cuando la única cuenta era la de la administradora, y sus políticas decían
-- "cualquiera con sesión puede escribir". Desde que los clientes pueden crear cuenta, eso
-- dejaba a cualquier cliente registrado editar el catálogo y LEER las cotizaciones. Además,
-- la política de perfiles dejaba que cada cliente cambiara su propio "rol" a 'admin'.
--
-- Qué hace:
--   1. Verifica que exista la cuenta happyprints.contacto@gmail.com (si no, no cambia nada).
--   2. perfiles.rol ya no lo puede elegir nadie: un trigger lo calcula siempre a partir del
--      correo ('admin' solo para ese correo, 'cliente' para todos los demás). Así quedan
--      protegidas también las políticas que ya usaban rol = 'admin' (pedidos, colecciones,
--      cursos, pruebas de diseño, Storage).
--   3. Función es_admin() y políticas de escritura solo-admin en todas las tablas del catálogo.
--      La lectura pública del catálogo NO cambia.
--   4. cotizaciones / cotizacion_renglones: lectura y escritura solo admin (datos de clientes).
--   5. inscripciones: un cliente ya no puede insertarse a sí mismo como 'pagado'
--      (las inscripciones las crea api/mp-crear-preferencia.js con la service_role key).

begin;

-- 1) Seguro: si la cuenta no existe, se aborta todo y nadie pierde acceso
do $$
begin
  if not exists (select 1 from auth.users where lower(email) = 'happyprints.contacto@gmail.com') then
    raise exception 'No existe una cuenta con happyprints.contacto@gmail.com en Authentication -> Users. No se cambió nada.';
  end if;
end $$;

-- 2) ¿La sesión actual es la administradora? (se usa en todas las políticas de abajo)
create or replace function public.es_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from auth.users
    where id = auth.uid() and lower(email) = 'happyprints.contacto@gmail.com'
  );
$$;
revoke all on function public.es_admin() from public;
grant execute on function public.es_admin() to anon, authenticated;

-- perfiles.rol siempre se calcula por correo, sin importar lo que mande el navegador
create or replace function public.perfiles_fijar_rol()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.rol := case
    when exists (select 1 from auth.users u
                 where u.id = new.id and lower(u.email) = 'happyprints.contacto@gmail.com')
    then 'admin' else 'cliente' end;
  return new;
end;
$$;

drop trigger if exists perfiles_fijar_rol on public.perfiles;
create trigger perfiles_fijar_rol
  before insert or update on public.perfiles
  for each row execute function public.perfiles_fijar_rol();

-- Asegura que la administradora tenga su fila en perfiles y recalcula el rol de todos
insert into public.perfiles (id, nombre)
select id, 'Happy Prints' from auth.users where lower(email) = 'happyprints.contacto@gmail.com'
on conflict (id) do nothing;
update public.perfiles set rol = rol;

-- 3) Catálogo y contenido: lectura pública intacta, escritura solo admin
do $$
declare
  t text;
  pol record;
begin
  foreach t in array array[
    'categorias', 'productos', 'precios_niveles', 'producto_imagenes', 'cotizacion_items',
    'experience_paquetes', 'webdev_paquetes', 'webdev_extras',
    'cursos', 'curso_temas', 'curso_tema_videos', 'colecciones', 'producto_colecciones'
  ] loop
    if to_regclass('public.' || t) is null then continue; end if;
    for pol in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = t and cmd in ('INSERT', 'UPDATE', 'DELETE', 'ALL')
    loop
      execute format('drop policy %I on public.%I', pol.policyname, t);
    end loop;
    execute format('create policy %I on public.%I for insert with check (public.es_admin())', 'admin_insert_' || t, t);
    execute format('create policy %I on public.%I for update using (public.es_admin()) with check (public.es_admin())', 'admin_update_' || t, t);
    execute format('create policy %I on public.%I for delete using (public.es_admin())', 'admin_delete_' || t, t);
  end loop;

  -- 4) Registro de cotizaciones: nadie más que la admin lo puede ni leer
  foreach t in array array['cotizaciones', 'cotizacion_renglones'] loop
    if to_regclass('public.' || t) is null then continue; end if;
    for pol in
      select policyname from pg_policies where schemaname = 'public' and tablename = t
    loop
      execute format('drop policy %I on public.%I', pol.policyname, t);
    end loop;
    execute format('create policy %I on public.%I for all using (public.es_admin()) with check (public.es_admin())', 'admin_todo_' || t, t);
  end loop;

  -- 5) Inscripciones a cursos: el cliente solo puede crear filas 'pendiente' a su nombre
  if to_regclass('public.inscripciones') is not null then
    for pol in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = 'inscripciones' and cmd = 'INSERT'
    loop
      execute format('drop policy %I on public.inscripciones', pol.policyname);
    end loop;
    create policy "Alta propia pendiente inscripciones" on public.inscripciones
      for insert with check (auth.uid() = user_id and estatus = 'pendiente');
  end if;
end $$;

commit;

-- Para revisar después (opcional): debe salir solo 1 fila, la de happyprints.contacto@gmail.com
-- select u.email, p.rol from perfiles p join auth.users u on u.id = p.id where p.rol = 'admin';
