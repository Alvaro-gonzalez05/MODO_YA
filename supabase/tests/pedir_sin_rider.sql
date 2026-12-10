-- No se puede pedir sin ningún rider conectado (0081).
--
-- Lo que tiene que pasar:
--   * sin riders, o con riders que cerraron la app, no hay rider disponible;
--   * con uno aprobado, conectado y con señal reciente, sí;
--   * uno de otra ciudad, suspendido o desconectado no cuenta;
--   * los dos triggers y el chequeo antes de cobrar están puestos.
--
-- Usa una ciudad propia: en Malargüe el resultado dependería de quién esté
-- conectado de verdad en el momento de correr el test.

create temporary table _r (paso text, resultado text);

do $$
declare
  u1 uuid := gen_random_uuid(); u2 uuid := gen_random_uuid();
  ciudad uuid; malargue uuid; r1 uuid; r2 uuid;
  pto constant extensions.geography := extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5846, -35.4757), 4326)::extensions.geography;
begin
  select id into malargue from public.ciudades where nombre = 'Malargue';
  insert into public.ciudades (nombre, provincia, centro)
  values ('Test sin rider', 'Test', pto) returning id into ciudad;

  insert into _r values ('01 ciudad sin riders: no hay disponible',
    case when not public.hay_rider_disponible(ciudad) then 'OK' else 'MAL' end);

  insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                          raw_app_meta_data, email_confirmed_at, created_at, updated_at)
  values
    (u1,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','sinrider-1@test.local','x','{"rol":"repartidor"}',now(),now(),now()),
    (u2,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','sinrider-2@test.local','x','{"rol":"repartidor"}',now(),now(),now());

  -- "Conectado" pero sin señal hace una hora: cerró la app.
  insert into public.repartidores (perfil_id, ciudad_id, nombre, telefono, vehiculo, estado_aprobacion, conectado,
                                   ultima_ubicacion, ultima_ubicacion_en)
  values (u1, ciudad, 'Sin señal', '2604444001', 'moto', 'aprobado', true, pto, now() - interval '1 hour')
  returning id into r1;
  insert into _r values ('02 conectado sin señal no cuenta',
    case when not public.hay_rider_disponible(ciudad) then 'OK' else 'MAL' end);

  -- De otra ciudad, con señal: tampoco le sirve a esta.
  insert into public.repartidores (perfil_id, ciudad_id, nombre, telefono, vehiculo, estado_aprobacion, conectado,
                                   ultima_ubicacion, ultima_ubicacion_en)
  values (u2, malargue, 'Otra ciudad', '2604444002', 'moto', 'aprobado', true, pto, now())
  returning id into r2;
  insert into _r values ('03 rider de otra ciudad no cuenta',
    case when not public.hay_rider_disponible(ciudad) then 'OK' else 'MAL' end);

  update public.repartidores set ultima_ubicacion_en = now() where id = r1;
  insert into _r values ('04 conectado con señal reciente: hay disponible',
    case when public.hay_rider_disponible(ciudad) then 'OK' else 'MAL' end);

  update public.repartidores set conectado = false where id = r1;
  insert into _r values ('05 desconectado no cuenta',
    case when not public.hay_rider_disponible(ciudad) then 'OK' else 'MAL' end);

  update public.repartidores set conectado = true, estado_aprobacion = 'suspendido' where id = r1;
  insert into _r values ('06 suspendido no cuenta',
    case when not public.hay_rider_disponible(ciudad) then 'OK' else 'MAL' end);

  insert into _r values ('07 el pedido y el mandado tienen el trigger',
    case when (select count(*) from pg_trigger
                where tgname in ('pedidos_exigir_rider', 'envios_exigir_rider') and not tgisinternal) = 2
         then 'OK' else 'MAL' end);

  insert into _r values ('08 tomar_el_cobro mira el rider antes de cobrar',
    case when (select prosrc from pg_proc where proname = 'tomar_el_cobro') like '%hay_rider_disponible%'
         then 'OK' else 'MAL' end);

  -- El cliente no puede usarla para ver cuántos riders hay: devuelve un sí o
  -- un no, y anon ni eso.
  insert into _r values ('09 anon no puede preguntar',
    case when not has_function_privilege('anon', 'public.hay_rider_disponible(uuid)', 'execute')
         then 'OK' else 'MAL' end);

  -- ---- Limpieza -------------------------------------------------------------
  delete from public.repartidores where id in (r1, r2);
  delete from auth.users where id in (u1, u2);
  delete from public.ciudades where id = ciudad;
end $$;

select * from _r order by paso;
