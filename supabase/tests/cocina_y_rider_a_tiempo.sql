-- La cocina tiene dos pasos y el rider sale antes de que esté listo (0084).
--
-- Aceptar deja el pedido en preparación con su hora estimada; el cron lo saca
-- a buscar rider diez minutos antes de esa hora y no antes; el rider que llega
-- no lo puede retirar hasta que la cocina toque "Listo".
--
-- Todo va dentro de un solo `do`: es una sola transacción, así que los crons
-- reales (que corren en otra sesión) nunca ven estos envíos y ningún rider de
-- verdad recibe una oferta de prueba.

create temporary table _r (paso text, resultado text);

do $$
declare
  u_com uuid := gen_random_uuid();
  u_cli uuid := gen_random_uuid();
  u_rid uuid := gen_random_uuid();
  ciudad uuid; com uuid; cli uuid; dir uuid; sec uuid; prod uuid; rid uuid;
  ped    public.pedidos;
  env    public.envios;
  n      integer;
  ok     boolean;
begin
  select id into ciudad from public.ciudades where nombre = 'Malargue';

  insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                          raw_app_meta_data, email_confirmed_at, created_at, updated_at)
  values
    (u_com,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','atiempo-com@test.local','x','{"rol":"comercio"}',now(),now(),now()),
    (u_cli,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','atiempo-cli@test.local','x','{"provider":"email"}',now(),now(),now()),
    (u_rid,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','atiempo-rid@test.local','x','{"rol":"repartidor"}',now(),now(),now());

  insert into public.comercios (perfil_id, ciudad_id, nombre, rubro, telefono, calle, ubicacion,
                                estado_aprobacion, demora_estimada_min)
  values (u_com, ciudad, 'ATiempo Local', 'Pizzeria', '2604000092', 'Roca 960',
          extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5846, -35.4757), 4326)::extensions.geography,
          'aprobado', 30)
  returning id into com;

  insert into public.horarios_comercio (comercio_id, dia, abre, cierra)
  select com, d, '00:00', '23:59' from generate_series(0, 6) d;
  insert into public.secciones_menu (comercio_id, nombre) values (com, 'Pizzas') returning id into sec;
  insert into public.productos (comercio_id, seccion_id, nombre, precio, disponible)
  values (com, sec, 'Muzzarella', 10000, true) returning id into prod;

  insert into public.repartidores (perfil_id, ciudad_id, nombre, telefono, vehiculo,
                                   estado_aprobacion, conectado, ultima_ubicacion)
  values (u_rid, ciudad, 'Rider ATiempo', '2604111092', 'moto', 'aprobado', true,
          extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5840, -35.4750), 4326)::extensions.geography)
  returning id into rid;

  select id into cli from public.clientes where perfil_id = u_cli;
  insert into public.direcciones_cliente (cliente_id, alias, calle, ubicacion, predeterminada)
  values (cli, 'Casa', 'San Martin 560',
          extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5800, -35.4700), 4326)::extensions.geography, true)
  returning id into dir;

  perform set_config('request.jwt.claims', json_build_object('sub', u_cli)::text, true);
  ped := public.crear_pedido(com, dir,
    jsonb_build_array(jsonb_build_object('producto_id', prod, 'cantidad', 1)), null, 'mercado_pago');
  perform set_config('request.jwt.claims', null, true);

  ped := public.confirmar_pago_online(ped.id, 'PAY-ATIEMPO', 'acreditado'::public.estado_pago,
    1::smallint, null, 'simulado-orden-atiempo');

  -- ---- 1. Aceptar ya es "en preparación" ------------------------------------
  perform set_config('request.jwt.claims', json_build_object('sub', u_com)::text, true);
  begin
    set local role authenticated;
    ped := public.aceptar_pedido(ped.id);
    reset role;
  exception when others then
    reset role;
    insert into _r values ('01 aceptar lo deja en preparacion', 'MAL  ' || left(sqlerrm, 60));
  end;
  perform set_config('request.jwt.claims', null, true);

  insert into _r values ('01 aceptar lo deja en preparacion',
    case when ped.estado = 'en_preparacion' and ped.aceptado_en is not null
         then 'OK' else 'MAL  ' || ped.estado end);

  insert into _r values ('02 con la hora estimada de la demora del local',
    case when ped.listo_estimado_en between now() + interval '29 minutes' and now() + interval '31 minutes'
         then 'OK  30 minutos' else 'MAL  ' || coalesce(ped.listo_estimado_en::text, 'null') end);

  insert into _r values ('03 el historial tiene los dos pasos',
    (select case when count(*) filter (where estado_nuevo = 'aceptado') = 1
                  and count(*) filter (where estado_nuevo = 'en_preparacion') = 1
                 then 'OK' else 'MAL  ' || count(*) end
       from public.pedido_eventos where pedido_id = ped.id));

  insert into _r values ('04 al cliente le llega un solo aviso',
    (select case when count(*) = 1 then 'OK  "aceptó tu pedido"' else 'MAL  ' || count(*) || ' avisos' end
       from public.avisos where perfil_id = u_cli and tipo in ('pedido_aceptado', 'pedido_en_preparacion')));

  -- La app vieja sigue mostrando "Empezar a preparar".
  perform set_config('request.jwt.claims', json_build_object('sub', u_com)::text, true);
  begin
    ped := public.avanzar_pedido(ped.id, 'en_preparacion');
    insert into _r values ('05 "Empezar a preparar" de la app vieja no rompe',
      case when ped.estado = 'en_preparacion' then 'OK' else 'MAL  ' || ped.estado end);
  exception when others then
    insert into _r values ('05 "Empezar a preparar" de la app vieja no rompe', 'MAL  ' || left(sqlerrm, 60));
  end;
  perform set_config('request.jwt.claims', null, true);

  -- ---- 2. El cron sale a buscar a tiempo, no antes --------------------------
  n := public.salir_a_buscar_rider_a_tiempo();
  insert into _r values ('06 a 30 minutos todavia no busca',
    (select case when estado = 'cotizado' then 'OK' else 'MAL  ' || estado end
       from public.envios where id = ped.envio_id));

  update public.pedidos set listo_estimado_en = now() + interval '8 minutes' where id = ped.id;
  n := public.salir_a_buscar_rider_a_tiempo();
  insert into _r values ('07 a 8 minutos sale a buscar',
    (select case when estado = 'buscando_repartidor' and confirmado_en is not null
                 then 'OK' else 'MAL  ' || estado end
       from public.envios where id = ped.envio_id));

  insert into _r values ('08 y el pedido sigue en la cocina',
    (select case when estado = 'en_preparacion' then 'OK' else 'MAL  ' || estado end
       from public.pedidos where id = ped.id));

  -- ---- 3. El rider no lo retira hasta que esté listo ------------------------
  update public.envios set estado = 'asignado', repartidor_id = rid, asignado_en = now()
   where id = ped.envio_id;

  perform set_config('request.jwt.claims', json_build_object('sub', u_rid)::text, true);
  env := public.avanzar_estado(ped.envio_id, 'en_local');
  ok := false;
  begin
    env := public.avanzar_estado(ped.envio_id, 'retirado');
  exception when others then
    ok := sqlerrm like 'El local todav%';
  end;
  insert into _r values ('09 NO retira antes de que la cocina toque listo',
    case when ok then 'OK  "El local todavía no lo marcó listo"' else 'MAL  lo dejo retirar' end);
  perform set_config('request.jwt.claims', null, true);

  perform set_config('request.jwt.claims', json_build_object('sub', u_com)::text, true);
  ped := public.avanzar_pedido(ped.id, 'listo');
  perform set_config('request.jwt.claims', null, true);

  insert into _r values ('10 listo deja la marca en el envio',
    (select case when listo_en is not null and estado = 'en_local' then 'OK'
                 else 'MAL  ' || estado end
       from public.envios where id = ped.envio_id));

  perform set_config('request.jwt.claims', json_build_object('sub', u_rid)::text, true);
  env := public.avanzar_estado(ped.envio_id, 'retirado');
  perform set_config('request.jwt.claims', null, true);

  insert into _r values ('11 ya listo lo retira y el pedido sale',
    (select case when p.estado = 'en_camino' and e.estado = 'retirado' then 'OK'
                 else format('MAL  pedido=%s envio=%s', p.estado, e.estado) end
       from public.pedidos p join public.envios e on e.id = p.envio_id where p.id = ped.id));

  insert into _r values ('12 la app ve las columnas nuevas',
    case when exists (select 1 from public.v_pedidos where id = ped.id and listo_estimado_en is not null)
          and exists (select 1 from public.v_envios where id = ped.envio_id and listo_en is not null)
         then 'OK' else 'MAL' end);

  -- ---- 4. El cron no lo puede llamar un usuario -----------------------------
  ok := false;
  begin
    set local role authenticated;
    n := public.salir_a_buscar_rider_a_tiempo();
    reset role;
  exception when others then
    reset role;
    ok := true;
  end;
  insert into _r values ('13 NO un usuario saca envios a buscar',
    case when ok then 'OK  sin permiso' else 'VULNERABLE lo pudo correr' end);

  insert into _r values ('14 el cron esta programado',
    case when exists (select 1 from cron.job where jobname = 'buscar-rider-a-tiempo')
         then 'OK  cada 20 segundos' else 'MAL  no quedo agendado' end);

  -- ---- Limpieza --------------------------------------------------------------
  delete from public.avisos where perfil_id in (u_com, u_cli, u_rid);
  delete from public.ofertas where envio_id in (select id from public.envios where comercio_id = com);
  delete from public.envio_eventos where envio_id in (select id from public.envios where comercio_id = com);
  delete from public.pedido_item_opciones where pedido_item_id in
    (select id from public.pedido_items where pedido_id = ped.id);
  delete from public.pedido_items where pedido_id = ped.id;
  delete from public.pedido_eventos where pedido_id = ped.id;
  update public.pedidos set pago_id = null, envio_id = null where id = ped.id;
  delete from public.pagos where id = ped.pago_id;
  delete from public.envios where comercio_id = com;
  delete from public.pedidos where id = ped.id;
  delete from public.productos where comercio_id = com;
  delete from public.secciones_menu where comercio_id = com;
  delete from public.horarios_comercio where comercio_id = com;
  delete from public.direcciones_cliente where cliente_id = cli;
  delete from public.clientes where id = cli;
  delete from public.repartidores where id = rid;
  delete from public.comercios where id = com;
  delete from auth.users where id in (u_com, u_cli, u_rid);
end $$;

select paso, resultado from _r order by paso;
