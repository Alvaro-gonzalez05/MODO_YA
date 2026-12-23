-- 0087 - Cada uno borra las notificaciones que ya no quiere ver
--
-- Se marcan, no se borran de la tabla. La fila es también la memoria del reloj:
-- `notificaciones_automaticas()` mira a quién ya le escribió para no insistir, y
-- `avisos.clave` evita mandar dos veces lo mismo. Borrándola de verdad, limpiar
-- la campanita hacía volver el recordatorio.

alter table public.notificacion_envios add column borrada_en timestamptz;
alter table public.avisos add column borrado_en timestamptz;

create or replace view public.v_notificaciones
with (security_invoker = true)
as
select
  e.id            as envio_id,
  e.perfil_id,
  e.leida_en,
  e.creado_en,
  e.pedido_id,
  n.id            as notificacion_id,
  replace(n.titulo, '{nombre}', coalesce(nullif(p.nombre, ''), 'Hola')) as titulo,
  replace(n.cuerpo, '{nombre}', coalesce(nullif(p.nombre, ''), 'Hola')) as cuerpo,
  n.destino,
  n.destino_id
from public.notificacion_envios e
join public.notificaciones n on n.id = e.notificacion_id
join public.perfiles p on p.id = e.perfil_id
where (n.estado = 'enviada' or n.disparador is not null)
  and e.borrada_en is null;

-- La campanita del panel lee la tabla directo: el filtro va en la política, así
-- también vale para la versión de la app que no sabe borrar.
drop policy avisos_leer_los_mios on public.avisos;
create policy avisos_leer_los_mios on public.avisos
  for select to authenticated
  using (perfil_id = (select auth.uid()) and (select public.es_admin()) and borrado_en is null);

-- Sin parámetro, todas las propias.
create or replace function public.borrar_mis_notificaciones(p_envio uuid default null)
returns void
language sql security definer set search_path = public
as $$
  update public.notificacion_envios set borrada_en = now()
   where perfil_id = auth.uid() and borrada_en is null and (p_envio is null or id = p_envio);
$$;

create or replace function public.borrar_mis_avisos(p_aviso uuid default null)
returns void
language sql security definer set search_path = public
as $$
  update public.avisos set borrado_en = now()
   where perfil_id = auth.uid() and borrado_en is null and (p_aviso is null or id = p_aviso);
$$;

revoke execute on function public.borrar_mis_notificaciones(uuid) from public, anon;
revoke execute on function public.borrar_mis_avisos(uuid) from public, anon;
grant execute on function public.borrar_mis_notificaciones(uuid) to authenticated;
grant execute on function public.borrar_mis_avisos(uuid) to authenticated;
