-- La administración devuelve una parte o todo, y se entera de lo que pasa (0085).
--
-- Todo va dentro de un solo `do`: es una sola transacción, así que ni el cron ni
-- la función `reembolsar` ven estos pagos. Las órdenes son simuladas.

create temporary table _r (paso text, resultado text);

do $$
declare
  u_com uuid := gen_random_uuid();
  u_cli uuid := gen_random_uuid();
  u_adm uuid := gen_random_uuid();
  ciudad uuid; com uuid; cli uuid; dir uuid; sec uuid; prod uuid;
  ped public.pedidos; ped2 public.pedidos; pg public.pagos;
  d1 public.devoluciones; d2 public.devoluciones;
  rec uuid; t record; n integer; ok boolean; m integer;
begin
  select id into ciudad from public.ciudades where nombre = 'Malargue';
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                          raw_app_meta_data, raw_user_meta_data, email_confirmed_at, created_at, updated_at)
  values
    (u_com,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','devo-com@test.local','x','{"rol":"comercio"}','{}',now(),now(),now()),
    (u_cli,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','devo-cli@test.local','x','{"provider":"email"}','{"nombre":"Caro Prueba"}',now(),now(),now()),
    (u_adm,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','devo-adm@test.local','x','{"rol":"admin"}','{"nombre":"Admin Prueba"}',now(),now(),now());
  insert into public.comercios (perfil_id, ciudad_id, nombre, rubro, telefono, calle, ubicacion, estado_aprobacion)
  values (u_com, ciudad, 'Devo Local', 'Pizzeria', '2604000093', 'Roca 970',
          extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5846, -35.4757), 4326)::extensions.geography, 'aprobado')
  returning id into com;
  insert into public.horarios_comercio (comercio_id, dia, abre, cierra)
  select com, d, '00:00', '23:59' from generate_series(0, 6) d;
  insert into public.secciones_menu (comercio_id, nombre) values (com, 'Pizzas') returning id into sec;
  insert into public.productos (comercio_id, seccion_id, nombre, precio, disponible)
  values (com, sec, 'Muzzarella', 10000, true) returning id into prod;
  select id into cli from public.clientes where perfil_id = u_cli;
  insert into public.direcciones_cliente (cliente_id, alias, calle, ubicacion, predeterminada)
  values (cli, 'Casa', 'San Martin 570',
          extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5800, -35.4700), 4326)::extensions.geography, true)
  returning id into dir;

  perform set_config('request.jwt.claims', json_build_object('sub', u_cli)::text, true);
  ped  := public.crear_pedido(com, dir, jsonb_build_array(jsonb_build_object('producto_id', prod, 'cantidad', 1)), null, 'mercado_pago');
  ped2 := public.crear_pedido(com, dir, jsonb_build_array(jsonb_build_object('producto_id', prod, 'cantidad', 1)), null, 'mercado_pago');
  perform set_config('request.jwt.claims', null, true);
  ped  := public.confirmar_pago_online(ped.id,  'PAY-DEVO1', 'acreditado'::public.estado_pago, 1::smallint, null, 'simulado-devo1');
  ped2 := public.confirmar_pago_online(ped2.id, 'PAY-DEVO2', 'acreditado'::public.estado_pago, 1::smallint, null, 'simulado-devo2');
  select * into pg from public.pagos where id = ped.pago_id;

  -- ---- El reclamo le avisa a la administración ------------------------------
  -- Sin esto, lo cargado como `postgres` no avisa (0086).
  perform set_config('modoya.probar_avisos', 'si', true);
  perform set_config('request.jwt.claims', json_build_object('sub', u_cli)::text, true);
  set local role authenticated;
  insert into public.reclamos (motivo, detalle, pedido_id) values ('Llegó incompleto', 'Faltó la gaseosa', ped.id) returning id into rec;
  reset role;
  insert into _r values ('01 un reclamo le avisa a la administracion',
    (select case when count(*) = 1 then 'OK' else 'MAL  ' || count(*) end from public.avisos
      where perfil_id = u_adm and tipo = 'reclamo' and enviado_en is null));

  insert into public.avisos_apagados (perfil_id, tipo) values (u_adm, 'web');
  insert into public.preinscripciones (tipo, nombre, whatsapp) values ('local', 'Devo Anotado', '2604000094');
  insert into _r values ('02 lo apagado queda en la campanita y no suena',
    (select case when count(*) = 1 then 'OK' else 'MAL  ' || count(*) end from public.avisos
      where perfil_id = u_adm and tipo = 'web' and enviado_en is not null));

  -- ---- Un cliente no devuelve nada -------------------------------------------
  ok := false;
  begin
    set local role authenticated;
    d1 := public.admin_devolver(ped.id, 1000, 'me la mando solo');
    reset role;
  exception when others then reset role; ok := sqlstate = '42501';
  end;
  insert into _r values ('03 NO un cliente se devuelve plata', case when ok then 'OK' else 'VULNERABLE' end);
  set local role authenticated;
  select count(*) into n from public.avisos;
  reset role;
  insert into _r values ('04 NO un cliente lee los avisos', case when n = 0 then 'OK' else 'VULNERABLE ' || n end);

  -- ---- Una parte, y la paga el local -----------------------------------------
  perform set_config('request.jwt.claims', json_build_object('sub', u_adm)::text, true);
  set local role authenticated;
  d1 := public.admin_devolver(ped.id, 1800, 'Faltó la gaseosa', true, rec);
  reset role;
  insert into _r values ('05 devuelve una parte', case when d1.monto = 1800 and d1.cargo_local = 1800 then 'OK' else 'MAL' end);

  select count(*) into n from public.cargos_comercio where comercio_id = com;
  insert into _r values ('06 al local no se le cobra hasta que la plata vuelva', case when n = 0 then 'OK' else 'MAL' end);

  ok := false;
  begin
    d2 := public.admin_devolver(ped.id, pg.monto, 'todo de nuevo');
  exception when others then ok := sqlerrm like 'Se puede devolver hasta%';
  end;
  insert into _r values ('07 NO devuelve mas de lo que queda', case when ok then 'OK' else 'MAL  la dejo pasar' end);

  select * into t from public.tomar_devoluciones() x where x.id = d1.id;
  insert into _r values ('08 la funcion la toma', case when t.monto = 1800 and t.ya_devuelto = 0 and t.intentos = 1 then 'OK' else 'MAL' end);
  select count(*) into n from public.tomar_devoluciones() x where x.id = d1.id;
  insert into _r values ('09 dos vueltas juntas no la toman dos veces', case when n = 0 then 'OK' else 'MAL' end);

  -- El aviso de Mercado Pago llega antes que la confirmación.
  insert into _r values ('10 el aviso de MP no la cuenta dos veces',
    case when public.resolver_pago_de_mp('simulado-devo1', null, 'reembolsado', null, 1800)
              = 'la devolución la pidió la administración' then 'OK' else 'MAL' end);

  perform public.confirmar_devolucion(d1.id, 'REF-1');
  perform public.confirmar_devolucion(d1.id, 'REF-1');
  select * into pg from public.pagos where id = ped.pago_id;
  insert into _r values ('11 el pago sigue acreditado por el resto',
    case when pg.estado = 'acreditado' and pg.monto_reembolsado = 1800 then 'OK' else format('MAL %s %s', pg.estado, pg.monto_reembolsado) end);
  insert into _r values ('12 al local se le descuenta una sola vez',
    (select case when count(*) = 1 and sum(monto) = 1800 then 'OK' else 'MAL  ' || count(*) end from public.cargos_comercio where pedido_id = ped.id));
  insert into _r values ('13 al cliente le llega el aviso',
    (select case when count(*) = 1 then 'OK' else 'MAL' end from public.avisos where perfil_id = u_cli and tipo = 'devolucion'));

  -- ---- El resto, y lo pone MODO YA --------------------------------------------
  d2 := public.admin_devolver(ped.id, pg.monto - 1800, 'Al final devolvemos todo');
  select * into t from public.tomar_devoluciones() x where x.id = d2.id;
  insert into _r values ('14 la segunda sabe cuanto volvio antes', case when t.ya_devuelto = 1800 then 'OK' else 'MAL' end);
  perform public.confirmar_devolucion(d2.id, 'REF-2');
  select * into pg from public.pagos where id = ped.pago_id;
  insert into _r values ('15 devuelto entero queda reembolsado',
    case when pg.estado = 'reembolsado' and pg.monto_reembolsado = pg.monto then 'OK' else 'MAL' end);
  select count(*) into n from public.cargos_comercio where pedido_id = ped.id;
  insert into _r values ('16 lo que pone MODO YA no se le descuenta al local', case when n = 1 then 'OK' else 'MAL' end);

  -- ---- Una parte y después se cancela -----------------------------------------
  d1 := public.admin_devolver(ped2.id, 1000, 'Demora');
  select count(*) into n from public.tomar_devoluciones();
  perform public.confirmar_devolucion(d1.id, 'REF-3');
  ped2 := public.cancelar_pedido(ped2.id, 'No se pudo');
  select r.monto into m from public.reembolsos_pendientes() r where r.pedido_id = ped2.id;
  select * into pg from public.pagos where id = ped2.pago_id;
  insert into _r values ('17 al cancelar vuelve solo lo que faltaba', case when m = pg.monto - 1000 then 'OK' else 'MAL  ' || coalesce(m::text, 'null') end);
  perform public.confirmar_reembolso(pg.id, 'REF-4', m);
  select * into pg from public.pagos where id = ped2.pago_id;
  insert into _r values ('18 y el total devuelto es todo', case when pg.monto_reembolsado = pg.monto then 'OK' else 'MAL' end);
  ok := false;
  begin
    d2 := public.admin_devolver(ped2.id, 100, 'otra mas');
  exception when others then ok := true;
  end;
  insert into _r values ('19 NO devuelve lo ya devuelto', case when ok then 'OK' else 'MAL' end);

  -- ---- El resto ----------------------------------------------------------------
  update public.reclamos set estado = 'resuelto', resolucion = 'Te devolvimos la gaseosa' where id = rec;
  insert into _r values ('20 al que reclamo le llega la respuesta',
    (select case when count(*) = 1 then 'OK' else 'MAL' end from public.avisos where perfil_id = u_cli and tipo = 'reclamo_respondido'));

  set local role authenticated;
  insert into public.acuerdos_de_pago (comercio_id, cada) values (com, 'mes');
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', u_cli)::text, true);
  set local role authenticated;
  select count(*) into n from public.acuerdos_de_pago where comercio_id = com;
  reset role;
  insert into _r values ('21 el acuerdo de pago no lo ve un cliente', case when n = 0 then 'OK' else 'VULNERABLE' end);
  perform set_config('request.jwt.claims', null, true);

  ok := not has_function_privilege('authenticated', 'public.confirmar_devolucion(uuid, text)', 'execute')
    and not has_function_privilege('authenticated', 'public.tomar_devoluciones()', 'execute')
    and not has_function_privilege('anon', 'public.admin_devolver(uuid, integer, text, boolean, uuid)', 'execute')
    and not has_function_privilege('authenticated', 'public.confirmar_reembolso(uuid, text, integer)', 'execute')
    and not has_function_privilege('authenticated', 'public.resolver_pago_de_mp(text, text, public.estado_pago, text, integer)', 'execute');
  insert into _r values ('22 NO se confirma una devolucion desde la app', case when ok then 'OK' else 'VULNERABLE' end);

  -- ---- Limpieza ------------------------------------------------------------------
  -- Los avisos van a toda cuenta de administración, la real incluida: se borran
  -- los de este test antes de que la transacción termine y salgan al celular.
  delete from public.avisos a using public.preinscripciones p
   where p.nombre = 'Devo Anotado' and a.clave like 'web:' || p.id || '%';
  delete from public.preinscripciones where nombre = 'Devo Anotado';
  delete from public.avisos where perfil_id in (u_com, u_cli, u_adm) or clave like 'reclamo:' || rec || '%';
  delete from public.reclamos where id = rec;
  delete from public.cargos_comercio where comercio_id = com;
  delete from public.devoluciones where pedido_id in (ped.id, ped2.id);
  delete from public.pedido_items where pedido_id in (ped.id, ped2.id);
  delete from public.pedido_eventos where pedido_id in (ped.id, ped2.id);
  update public.pedidos set pago_id = null, envio_id = null where id in (ped.id, ped2.id);
  delete from public.pagos where id in (ped.pago_id, ped2.pago_id);
  delete from public.pedidos where id in (ped.id, ped2.id);
  delete from public.productos where comercio_id = com;
  delete from public.secciones_menu where comercio_id = com;
  delete from public.horarios_comercio where comercio_id = com;
  delete from public.direcciones_cliente where cliente_id = cli;
  delete from public.clientes where id = cli;
  delete from public.comercios where id = com;
  delete from auth.users where id in (u_com, u_cli, u_adm);
end $$;

select paso, resultado from _r order by paso;
