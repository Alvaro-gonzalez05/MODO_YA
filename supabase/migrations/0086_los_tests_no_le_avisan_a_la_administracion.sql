-- 0086 - Los tests no le avisan a la administración
--
-- Los tests SQL corren contra esta misma base y crean reclamos, papeles e
-- inscripciones de mentira. Con los avisos de la 0085, cada corrida le hacía
-- sonar el celular a la administración de verdad.
--
-- `modoya.probar_avisos` es para el test que prueba justamente estos avisos.

create or replace function public.avisos_del_panel()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare quien text;
begin
  -- Lo cargado directo en la base (los tests, una corrección a mano) no es una
  -- novedad. La app y la landing entran como `authenticator`, nunca `postgres`.
  if session_user = 'postgres' and coalesce(current_setting('modoya.probar_avisos', true), '') <> 'si' then
    return null;
  end if;

  if tg_table_name = 'reclamos' then
    select nombre into quien from public.perfiles where id = new.abierto_por;
    perform public.avisar_a_la_administracion('reclamo', 'Nuevo reclamo',
      coalesce(quien || ': ', '') || new.motivo, '/admin/reclamos', 'reclamo:' || new.id);

  elsif tg_table_name = 'preinscripciones' then
    perform public.avisar_a_la_administracion('web',
      case when new.tipo::text = 'local' then 'Un local quiere sumarse' else 'Un rider quiere sumarse' end,
      new.nombre || ' se anotó en la web',
      case when new.tipo::text = 'local' then '/admin/locales' else '/admin/riders' end, 'web:' || new.id);

  elsif tg_table_name = 'solicitudes_rider' then
    select nombre into quien from public.comercios where id = new.comercio_id;
    perform public.avisar_a_la_administracion('solicitud', 'Un local pide sumar un rider',
      coalesce(quien, 'Un local') || ' quiere sumar a ' || new.nombre, '/admin/riders', 'solicitud:' || new.id);

  elsif tg_table_name = 'documentos_repartidor' then
    if new.estado <> 'pendiente' or new.archivo_url is null then return null; end if;
    if tg_op = 'UPDATE' and new.archivo_url is not distinct from old.archivo_url then return null; end if;
    select nombre into quien from public.repartidores where id = new.repartidor_id;
    -- Uno por rider y por día: sube cuatro fotos seguidas y es una sola noticia.
    perform public.avisar_a_la_administracion('documento', 'Papeles para revisar',
      coalesce(quien, 'Un rider') || ' subió su documentación', '/admin/riders',
      'documento:' || new.repartidor_id || ':' || public.hoy());

  elsif tg_table_name = 'abandonos_envio' then
    select nombre into quien from public.repartidores where id = new.repartidor_id;
    perform public.avisar_a_la_administracion('abandono', 'Un rider se bajó de un envío',
      coalesce(quien, 'Un rider') || coalesce(': ' || nullif(trim(new.motivo), ''), ''),
      '/admin/riders', 'abandono:' || new.id);
  end if;
  return null;
exception when others then
  raise warning 'avisos_del_panel %: %', tg_table_name, sqlerrm;
  return null;
end;
$$;
