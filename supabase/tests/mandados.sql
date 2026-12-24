-- Mandados: el cliente pide un rider para que le retire algo y se lo lleve, y lo
-- paga con tarjeta antes de que salga a buscarlo (0088).
--
-- El cobro se simula llamando a las mismas funciones que `pagar-pedido`; no se
-- habla con Mercado Pago. Corre entero en una transacción: nadie ve los datos.

create temporary table _r (paso text, resultado text);

do $$
declare
  u_cli uuid := gen_random_uuid();
  u_otro uuid := gen_random_uuid();
  u_rep uuid := gen_random_uuid();
  ciudad uuid; cli uuid; otro uuid; rep uuid;
  env public.envios;
  of  public.ofertas;
  cot record;
  n integer;
  toma record;
  pg public.pagos;
  ids uuid[];
begin
  select id into ciudad from public.ciudades where nombre = 'Malargue';

  insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                          raw_app_meta_data, raw_user_meta_data,
                          email_confirmed_at, created_at, updated_at)
  values
    (u_cli, '00000000-0000-0000-0000-000000000000','authenticated','authenticated','mand-cli@test.local','x','{"provider":"email"}','{"nombre":"Marcela Diaz","telefono":"+54 260 456-1122"}',now(),now(),now()),
    (u_otro,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','mand-otro@test.local','x','{"provider":"email"}','{"nombre":"Otro Cliente","telefono":"+54 260 999-9999"}',now(),now(),now()),
    (u_rep, '00000000-0000-0000-0000-000000000000','authenticated','authenticated','mand-rep@test.local','x','{"rol":"repartidor"}','{"nombre":"Cadete Mandado"}',now(),now(),now());

  select id into cli  from public.clientes where perfil_id = u_cli;
  select id into otro from public.clientes where perfil_id = u_otro;

  insert into public.repartidores (perfil_id, ciudad_id, nombre, telefono, vehiculo,
                                   estado_aprobacion, conectado, ultima_ubicacion, ultima_ubicacion_en)
  values (u_rep, ciudad, 'Cadete Mandado','2604111555','moto','aprobado',true,
          extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5820,-35.4760),4326)::extensions.geography, now())
  returning id into rep;

  perform set_config('request.jwt.claims', json_build_object('sub',u_cli)::text, true);

  -- ---- Cuanto sale ----------------------------------------------------------
  select * into cot from public.cotizar_mandado(-35.4761, -69.5839, -35.4769, -69.5852);
  insert into _r values ('1. cotiza antes de pedirlo',
    case when cot.total > 0 then format('OK  $%s, %s km', cot.total, cot.distancia_km)
         else 'MAL  no cotizo' end);

  -- ---- Sin decir que retirar no se puede ------------------------------------
  begin
    perform public.pedir_mandado('Roca 400', -35.4761, -69.5839,
                                 'San Martin 500', -35.4769, -69.5852, '   ');
    insert into _r values ('2. exige decir que retirar', 'MAL  lo dejo pasar');
  exception when others then
    insert into _r values ('2. exige decir que retirar', 'OK  rechazado');
  end;

  -- ---- Pedirlo --------------------------------------------------------------
  env := public.pedir_mandado(
    'Roca 400', -35.4761, -69.5839,
    'San Martin 500', -35.4769, -69.5852,
    'Un sobre a nombre de Marcela', 'Porton verde');

  insert into _r values ('3. queda esperando el pago',
    case when env.estado = 'cotizado' and not exists (select 1 from public.ofertas where envio_id = env.id)
         then format('OK  %s $%s, sin molestar a ningun rider', env.codigo, env.total)
         else format('MAL  estado=%s', env.estado) end);

  insert into _r values ('4. es del cliente y no de un local',
    case when env.cliente_id = cli and env.comercio_id is null
         then 'OK  sin local' else 'MAL' end);

  insert into _r values ('5. el precio lo puso el servidor',
    case when env.total = cot.total then format('OK  $%s, lo mismo que cotizo', env.total)
         else format('MAL  cotizo %s y cobro %s', cot.total, env.total) end);

  insert into _r values ('6. el rider no cobra nada en la puerta',
    case when env.cobrar_al_entregar = 0 and env.cobro_metodo is null then 'OK' else 'MAL' end);

  insert into _r values ('7. el rider sabe que tiene que retirar',
    case when env.origen_referencia = 'Un sobre a nombre de Marcela'
         then 'OK  ' || env.origen_referencia else 'MAL' end);

  begin
    perform public.crear_mandado('Roca 400', -35.4761, -69.5839,
                                 'San Martin 500', -35.4769, -69.5852, 'Un sobre');
    insert into _r values ('8. la app vieja no lo pide en efectivo', 'MAL  lo dejo pasar');
  exception when others then
    insert into _r values ('8. la app vieja no lo pide en efectivo',
      case when sqlstate = 'MY006' then 'OK  ' || sqlerrm else 'MAL  ' || sqlerrm end);
  end;

  -- ---- Privacidad -----------------------------------------------------------
  perform set_config('request.jwt.claims', json_build_object('sub',u_cli)::text, true);
  set local role authenticated;
  select count(*) into n from public.v_envios where id = env.id;
  reset role;
  insert into _r values ('9. el cliente ve su mandado',
    case when n = 1 then 'OK  1 fila' else format('MAL  ve %s', n) end);

  perform set_config('request.jwt.claims', json_build_object('sub',u_otro)::text, true);
  set local role authenticated;
  select count(*) into n from public.v_envios where id = env.id;
  reset role;
  insert into _r values ('10. otro cliente no lo ve',
    case when n = 0 then 'OK  0 filas' else format('MAL  ve %s', n) end);

  -- ---- Lo puede cancelar el que lo pidio -------------------------------------
  perform set_config('request.jwt.claims', json_build_object('sub',u_otro)::text, true);
  begin
    perform public.cancelar_envio(env.id, 'no era mio');
    insert into _r values ('11. un ajeno no lo cancela', 'MAL  lo cancelo');
  exception when others then
    insert into _r values ('11. un ajeno no lo cancela', 'OK  rechazado');
  end;

  perform set_config('request.jwt.claims', json_build_object('sub',u_cli)::text, true);
  -- ---- Pagarlo: rechazada, dos toques y aprobada -----------------------------
  select * into toma from public.tomar_el_cobro(env.id);
  insert into _r values ('12. la base da la clave para cobrarlo',
    case when toma.clave = 'pedido-' || env.id || '-1' then 'OK' else 'MAL  ' || coalesce(toma.mensaje, '?') end);
  select * into toma from public.tomar_el_cobro(env.id);
  insert into _r values ('13. un segundo toque no cobra otra vez',
    case when toma.clave is null and toma.motivo = 'en_curso' then 'OK' else 'MAL' end);

  env := public.confirmar_pago_mandado(env.id, 'test-pay-' || env.id || '-1', 'rechazado', 1::smallint, 'Sin fondos', 'test-ord-' || env.id || '-1');
  insert into _r values ('14. rechazada: sigue esperando el pago',
    case when env.estado = 'cotizado' and public.estado_del_pago_de_mi_pedido(env.id) = 'rechazado'
         then 'OK' else 'MAL  ' || env.estado end);

  select * into toma from public.tomar_el_cobro(env.id);
  insert into _r values ('15. con otra tarjeta la clave es nueva',
    case when toma.clave = 'pedido-' || env.id || '-2' then 'OK' else 'MAL' end);
  perform public.confirmar_pago_mandado(env.id, 'test-pay-' || env.id, 'pendiente', 1::smallint, null, 'test-ord-' || env.id);
  insert into _r values ('16. en revision no se puede pagar de nuevo',
    case when public.estado_del_pago_de_mi_pedido(env.id) = 'en_revision'
          and (select t.motivo from public.tomar_el_cobro(env.id) t) = 'en_revision' then 'OK' else 'MAL' end);

  -- El banco aprueba despues: llega por el aviso de Mercado Pago.
  perform public.resolver_pago_de_mp('test-ord-' || env.id, null, 'acreditado');
  select * into env from public.envios where id = env.id;
  select * into pg from public.pagos where envio_id = env.id;
  insert into _r values ('17. aprobada: sale a buscar rider',
    case when env.estado = 'buscando_repartidor' and pg.estado = 'acreditado' and pg.monto = env.total
          and exists (select 1 from public.ofertas where envio_id = env.id)
         then 'OK' else 'MAL  ' || env.estado end);
  insert into _r values ('18. pago no se cobra de nuevo',
    case when (select t.clave from public.tomar_el_cobro(env.id) t) is null then 'OK' else 'MAL' end);
  -- El mismo aviso repetido no cambia nada.
  perform public.resolver_pago_de_mp('test-ord-' || env.id, null, 'acreditado');
  insert into _r values ('19. el aviso repetido no ofrece dos veces',
    case when (select count(*) from public.ofertas where envio_id = env.id) = 1 then 'OK' else 'MAL' end);

  -- ---- Cancelarlo: vuelve la plata -------------------------------------------
  env := public.cancelar_envio(env.id, 'me lo trajo un amigo');
  insert into _r values ('20. el que lo pidio lo cancela y se le devuelve',
    case when env.estado = 'cancelado'
          and (select monto from public.reembolsos_pendientes() where pago_id = pg.id) = env.total
         then 'OK  $' || env.total else 'MAL' end);
  ids := array[env.id];

  -- ---- Se aprueba tarde, con el mandado ya cancelado --------------------------
  env := public.pedir_mandado('Roca 400', -35.4761, -69.5839, 'San Martin 500', -35.4769, -69.5852, 'Otro sobre');
  ids := ids || env.id;
  perform public.tomar_el_cobro(env.id);
  perform public.cancelar_envio(env.id, 'me arrepenti');
  env := public.confirmar_pago_mandado(env.id, 'test-pay-' || env.id, 'acreditado', 1::smallint, null, 'test-ord-' || env.id);
  insert into _r values ('21. aprobado tarde: no sale y se devuelve',
    case when env.estado = 'cancelado' and exists (select 1 from public.reembolsos_pendientes() where codigo = env.codigo)
         then 'OK' else 'MAL' end);

  -- ---- El reloj ---------------------------------------------------------------
  env := public.pedir_mandado('Roca 400', -35.4761, -69.5839, 'San Martin 500', -35.4769, -69.5852, 'Sin pagar');
  ids := ids || env.id;
  perform public.vencer_mandados();
  insert into _r values ('22. recien pedido no se vence',
    case when (select estado from public.envios where id = env.id) = 'cotizado' then 'OK' else 'MAL' end);
  update public.envios set creado_en = now() - interval '31 minutes' where id = env.id;
  perform public.vencer_mandados();
  insert into _r values ('23. sin pagar en media hora se cierra',
    case when (select estado from public.envios where id = env.id) = 'cancelado' then 'OK' else 'MAL' end);

  env := public.pedir_mandado('Roca 400', -35.4761, -69.5839, 'San Martin 500', -35.4769, -69.5852, 'Sin rider');
  ids := ids || env.id;
  perform public.tomar_el_cobro(env.id);
  perform public.confirmar_pago_mandado(env.id, 'test-pay-' || env.id, 'acreditado', 1::smallint, null, 'test-ord-' || env.id);
  update public.ofertas set respuesta = 'rechazada', respondida_en = now() where envio_id = env.id;
  update public.envios set confirmado_en = now() - interval '61 minutes' where id = env.id;
  perform public.vencer_mandados();
  insert into _r values ('24. una hora sin rider: se cancela y se devuelve',
    case when (select estado from public.envios where id = env.id) = 'cancelado'
          and exists (select 1 from public.reembolsos_pendientes() where codigo = env.codigo)
         then 'OK' else 'MAL' end);
  perform public.confirmar_reembolso((select id from public.pagos where envio_id = env.id), 'test-refund', env.total);
  insert into _r values ('25. devuelto una vez, no queda pendiente',
    case when not exists (select 1 from public.reembolsos_pendientes() where codigo = env.codigo)
         then 'OK' else 'MAL' end);

  -- ---- Las funciones de cobro no son para la app ------------------------------
  insert into _r values ('26. un cliente no se marca pago a si mismo',
    case when not has_function_privilege('authenticated', 'public.confirmar_pago_mandado(uuid,text,public.estado_pago,smallint,text,text)', 'execute')
          and not has_function_privilege('authenticated', 'public.vencer_mandados()', 'execute')
          and not has_function_privilege('authenticated', 'public.tomar_el_cobro(uuid)', 'execute')
         then 'OK' else 'MAL' end);
  perform set_config('request.jwt.claims', json_build_object('sub',u_otro)::text, true);
  insert into _r values ('27. otro cliente no ve como va el pago',
    case when public.estado_del_pago_de_mi_pedido(env.id) is null then 'OK' else 'MAL' end);
  perform set_config('request.jwt.claims', null, true);

  -- ---- Un envio no puede ser de los dos ni de ninguno ------------------------
  begin
    insert into public.envios (ciudad_id, origen_calle, destino_calle, cliente_nombre,
                               cliente_telefono, tarifario_id, distancia_km,
                               ganancia_repartidor, comision, paga)
    values (ciudad, 'a', 'b', 'x', 'y',
            (select id from public.tarifarios where vigente_hasta is null limit 1),
            1, 100, 10, 'cliente');
    insert into _r values ('28. sin local ni cliente no entra', 'MAL  lo dejo pasar');
  exception when others then
    insert into _r values ('28. sin local ni cliente no entra', 'OK  rechazado');
  end;

  -- ---- Limpieza --------------------------------------------------------------
  delete from public.pagos where envio_id = any (ids);
  delete from public.ofertas where envio_id = any (ids);
  delete from public.envio_eventos where envio_id = any (ids);
  delete from public.envios where cliente_id in (cli, otro);
  delete from public.repartidores where id = rep;
  delete from public.clientes where id in (cli, otro);
  delete from auth.users where id in (u_cli, u_otro, u_rep);
end $$;

select paso, resultado from _r order by length(paso), paso;
