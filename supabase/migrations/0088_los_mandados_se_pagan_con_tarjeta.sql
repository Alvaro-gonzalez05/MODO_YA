-- 0088 - Los mandados se pagan con tarjeta, antes de salir a buscar rider
--
-- Eran lo único que seguía en efectivo (0052). Ahora el mandado nace en
-- `cotizado`, esperando el pago, y sale a buscar rider recién cuando la tarjeta
-- aprueba: el mismo recorrido que un pedido (0032). El rider ya no junta nada
-- en la puerta, así que en su liquidación se le paga la ganancia entera.
--
-- El pago se ata por `pagos.envio_id`, que existía desde el principio y no se
-- usaba. Un mandado tiene un solo pago, igual que un pedido.

drop index public.pagos_envio_idx;
create unique index pagos_envio_idx on public.pagos (envio_id) where envio_id is not null;

-- ---------------------------------------------------------------------------
-- Pedirlo
-- ---------------------------------------------------------------------------

-- Con nombre nuevo porque la app vieja llama a `crear_mandado`, le dice al
-- cliente que paga en efectivo y no sabe cobrarlo: el mandado quedaba esperando
-- un pago que esa pantalla no tiene. Así le avisa que actualice.
create or replace function public.crear_mandado(
  p_origen_calle text, p_origen_lat double precision, p_origen_lng double precision,
  p_destino_calle text, p_destino_lat double precision, p_destino_lng double precision,
  p_que_retirar text, p_destino_referencia text default null
)
returns public.envios
language plpgsql security definer set search_path = public
as $$
begin
  raise exception 'Ahora los mandados se pagan con tarjeta. Actualizá MODO YA para pedir uno.'
    using errcode = 'MY006';
end;
$$;

create function public.pedir_mandado(
  p_origen_calle text, p_origen_lat double precision, p_origen_lng double precision,
  p_destino_calle text, p_destino_lat double precision, p_destino_lng double precision,
  p_que_retirar text, p_destino_referencia text default null
)
returns public.envios
language plpgsql security definer set search_path = public, extensions
as $$
declare
  cli public.clientes;
  per public.perfiles;
  cot record;
  e   public.envios;
  origen  extensions.geography;
  destino extensions.geography;
begin
  select * into cli from public.clientes where id = public.mi_cliente_id();
  if cli.id is null then
    raise exception 'Solo un cliente puede pedir un mandado' using errcode = '42501';
  end if;

  if coalesce(trim(p_que_retirar), '') = '' then
    raise exception 'Hay que decir que tiene que retirar el rider' using errcode = 'MY006';
  end if;

  select * into per from public.perfiles where id = cli.perfil_id;
  if coalesce(trim(coalesce(per.telefono, cli.telefono, '')), '') = '' then
    raise exception 'Cargá un teléfono para que el rider pueda ubicarte' using errcode = 'MY006';
  end if;

  origen  := extensions.ST_SetSRID(extensions.ST_MakePoint(p_origen_lng, p_origen_lat), 4326)::extensions.geography;
  destino := extensions.ST_SetSRID(extensions.ST_MakePoint(p_destino_lng, p_destino_lat), 4326)::extensions.geography;

  select * into cot from public.cotizar(cli.ciudad_id, origen, destino);

  insert into public.envios (
    ciudad_id, cliente_id,
    origen_calle, origen_referencia, origen_ubicacion,
    destino_calle, destino_referencia, destino_ubicacion,
    cliente_nombre, cliente_telefono,
    tarifario_id, distancia_km, km_adicionales,
    ganancia_repartidor, comision, minutos_estimados,
    paga, estado
  ) values (
    cli.ciudad_id, cli.id,
    p_origen_calle, p_que_retirar, origen,
    p_destino_calle, p_destino_referencia, destino,
    cli.nombre, coalesce(per.telefono, cli.telefono),
    cot.tarifario_id, cot.distancia_km, cot.km_adicionales,
    cot.ganancia_repartidor, cot.comision, cot.minutos_estimados,
    'cliente', 'cotizado'
  ) returning * into e;

  return e;
end;
$$;

revoke execute on function public.pedir_mandado(text, double precision, double precision, text, double precision, double precision, text, text)
  from public, anon;
grant execute on function public.pedir_mandado(text, double precision, double precision, text, double precision, double precision, text, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Cobrarlo
-- ---------------------------------------------------------------------------

-- La misma de 0081, que ahora también acepta el id de un mandado. Una sola
-- función a propósito: es la que impide cobrar dos veces, y con dos copias se
-- corrige una y se olvida la otra.
create or replace function public.tomar_el_cobro(p_pedido uuid)
returns table (clave text, motivo text, mensaje text)
language plpgsql security definer set search_path = public
as $$
declare
  ped public.pedidos;
  man public.envios;
  pg  public.pagos;
  n   smallint;
begin
  -- El lock del pedido es lo que hace atómica la toma: dos pedidos de cobro a
  -- la vez se ordenan acá, y el segundo ve el pago que dejó el primero.
  select * into ped from public.pedidos where id = p_pedido for update;
  if ped.id is null then
    -- Un mandado: se llenan los mismos datos y de acá para abajo es igual.
    select * into man from public.envios
     where id = p_pedido and cliente_id is not null for update;
    if man.id is null then
      return query select null::text, 'sin_pedido'::text, 'El pedido no existe.'::text;
      return;
    end if;
    ped.estado := case when man.estado = 'cotizado' then 'pendiente_pago' else 'cancelado' end;
    ped.ciudad_id := man.ciudad_id;
    ped.total := man.total;
    select id into ped.pago_id from public.pagos where envio_id = man.id;
  end if;
  if ped.estado <> 'pendiente_pago' then
    return query select null::text, 'otro_estado'::text,
                        'Ya no está esperando el pago.'::text;
    return;
  end if;

  if session_user <> 'postgres' and not public.hay_rider_disponible(ped.ciudad_id) then
    return query select null::text, 'sin_rider'::text,
                        'Justo ahora no quedan riders conectados para hacerlo. No te cobramos nada: probá de nuevo en un rato.'::text;
    return;
  end if;

  if ped.pago_id is not null then
    select * into pg from public.pagos where id = ped.pago_id for update;
  end if;

  if pg.id is null then
    -- Primer intento: el pago nace acá, antes de hablar con Mercado Pago. Nace
    -- antes a propósito: es lo que le permite al segundo toque darse cuenta de
    -- que ya hay un cobro en vuelo.
    insert into public.pagos (metodo, estado, monto, intentos, cobro_tomado_en, envio_id)
    values ('mercado_pago', 'pendiente', ped.total, 1, now(), man.id)
    returning * into pg;
    update public.pedidos set pago_id = pg.id where id = ped.id;
    n := 1;

  elsif pg.estado = 'acreditado' then
    return query select null::text, 'ya_pago'::text, 'Ya está pago.'::text;
    return;

  elsif pg.estado = 'reembolsado' then
    return query select null::text, 'devuelto'::text, 'Este pago ya se devolvió.'::text;
    return;

  elsif pg.estado = 'rechazado' then
    -- El banco dijo que no: este es un intento nuevo y tiene que llevar una
    -- clave nueva. Con la clave vieja Mercado Pago contestaría el rechazo que
    -- tiene cacheado y el cliente no podría pagar nunca más este pedido.
    --
    -- Los ids de la orden rechazada se borran: son del intento que ya terminó.
    -- Si quedaran, el intento siguiente que muriera en el medio dejaría el pago
    -- `pendiente` con una orden vieja, y de ahí en adelante este mismo bloque
    -- lo leería como "el banco lo está revisando" — el cliente no podría pagar
    -- nunca más ese pedido. Y no se pierde nada: un rechazo no tiene plata que
    -- devolver, y el motivo queda en `pedido_eventos`.
    n := (pg.intentos + 1)::smallint;
    update public.pagos
       set estado = 'pendiente', intentos = n, cobro_tomado_en = now(),
           detalle = null, mp_order_id = null, mp_payment_id = null
     where id = pg.id;

  elsif pg.mp_order_id is not null then
    -- Hay una orden hecha y el banco todavía no se decidió (processing, 3DS).
    -- Dejarlo cobrar de nuevo es cobrarle dos veces. Lo resuelve el aviso de
    -- Mercado Pago, y si no llega, `cerrar_pagos_vencidos()` al día.
    return query select null::text, 'en_revision'::text,
                        'El banco está revisando tu pago. Te avisamos apenas se confirme: no lo pagues de nuevo.'::text;
    return;

  elsif pg.cobro_tomado_en > now() - interval '3 minutes' then
    -- Otro intento está en vuelo ahora mismo (dos toques, dos pantallas).
    return query select null::text, 'en_curso'::text,
                        'Estamos procesando tu pago. Esperá unos segundos antes de volver a intentar.'::text;
    return;

  else
    -- El intento anterior tomó el cobro y no dejó orden: se murió en el medio y
    -- no sabemos si Mercado Pago llegó a cobrar. Se reintenta con **la misma**
    -- clave, así si la orden existía Mercado Pago devuelve esa en lugar de
    -- crear otra. Subir el contador acá sería arriesgar el cobro doble que
    -- justamente se está tratando de evitar.
    n := greatest(pg.intentos, 1)::smallint;
    update public.pagos set intentos = n, cobro_tomado_en = now() where id = pg.id;
  end if;

  return query select 'pedido-' || p_pedido::text || '-' || n::text, null::text, null::text;
end;
$$;

-- Cómo terminó el cobro del mandado. Es `confirmar_pago_online` (0068) para un
-- envío: aprobado sale a buscar rider; rechazado se puede pagar con otra.
create function public.confirmar_pago_mandado(
  p_envio uuid, p_mp_payment text, p_estado public.estado_pago,
  p_cuotas smallint default 1, p_detalle text default null, p_mp_order text default null
)
returns public.envios
language plpgsql security definer set search_path = public
as $$
declare
  e public.envios;
begin
  select * into e from public.envios where id = p_envio and cliente_id is not null for update;
  if e.id is null then
    raise exception 'El mandado no existe' using errcode = 'MY004';
  end if;

  -- El pago lo creó `tomar_el_cobro`. Uno ya devuelto no vuelve atrás.
  update public.pagos
     set estado = p_estado,
         mp_payment_id = coalesce(p_mp_payment, mp_payment_id),
         mp_order_id = coalesce(p_mp_order, mp_order_id),
         cuotas = coalesce(p_cuotas, cuotas), detalle = p_detalle,
         acreditado_en = case when p_estado = 'acreditado' then coalesce(acreditado_en, now()) else acreditado_en end,
         -- Se aprobó cuando el mandado ya estaba cancelado: hay que devolverlo.
         reembolso_pedido_en = case when p_estado = 'acreditado' and e.estado = 'cancelado'
                                    then coalesce(reembolso_pedido_en, now()) else reembolso_pedido_en end
   where envio_id = e.id and estado <> 'reembolsado';
  if not found then
    raise exception 'El mandado no tiene un cobro empezado' using errcode = 'MY004';
  end if;

  if p_estado = 'acreditado' and e.estado = 'cotizado' then
    update public.envios set estado = 'buscando_repartidor' where id = e.id returning * into e;
    perform public.ofrecer_al_siguiente(e.id);
  end if;
  return e;
end;
$$;

revoke execute on function public.confirmar_pago_mandado(uuid, text, public.estado_pago, smallint, text, text)
  from public, anon, authenticated;
grant execute on function public.confirmar_pago_mandado(uuid, text, public.estado_pago, smallint, text, text)
  to service_role;

-- La pregunta la hace la pantalla de pago, que es la misma para los dos.
create or replace function public.estado_del_pago_de_mi_pedido(p_pedido uuid)
returns text
language sql stable security definer set search_path = public
as $$
  select case
           when pg.id is null then 'sin_pago'
           -- Hay una orden hecha sin respuesta del banco, o hay un intento en
           -- vuelo ahora mismo. En los dos casos lo que no se puede hacer es
           -- pedirle la tarjeta otra vez. El plazo es el mismo que usa
           -- `tomar_el_cobro` para soltar un intento que se murió.
           when pg.estado = 'pendiente'
                and (pg.mp_order_id is not null
                     or pg.cobro_tomado_en > now() - interval '3 minutes')
             then 'en_revision'
           else pg.estado::text
         end
    -- Solo lo del cliente que pregunta: sin este filtro cualquiera podría
    -- preguntar por el pedido de otro.
    from (select p.id, p.pago_id from public.pedidos p
           where p.id = p_pedido and p.cliente_id = public.mi_cliente_id()
          union all
          select e.id, null from public.envios e
           where e.id = p_pedido and e.cliente_id = public.mi_cliente_id()) x
    left join public.pagos pg on pg.id = x.pago_id or pg.envio_id = x.id;
$$;

-- La de 0085, más los mandados: un pago en revisión se resuelve por acá.
create or replace function public.resolver_pago_de_mp(
  p_mp_order          text,
  p_mp_payment        text,
  p_estado            public.estado_pago,
  p_detalle           text default null,
  p_monto_reembolsado integer default null
)
returns text
language plpgsql security definer set search_path = public
as $$
declare
  pg  public.pagos;
  ped public.pedidos;
begin
  -- Los avisos de Orders traen el id de la orden; los de la API vieja
  -- (Payments) solo traen el del pago. Se busca por los dos.
  select * into pg
    from public.pagos
   where (p_mp_order is not null and mp_order_id = p_mp_order)
      or (p_mp_payment is not null and mp_payment_id = p_mp_payment)
   order by creado_en desc
   limit 1
     for update;

  if pg.id is null then
    return 'no corresponde a ningún pago nuestro';
  end if;

  select * into ped from public.pedidos where pago_id = pg.id for update;

  if p_estado = 'acreditado' then
    if pg.envio_id is not null then
      -- Un mandado (0088): sale a buscar rider, o se devuelve si ya se canceló.
      perform public.confirmar_pago_mandado(
        pg.envio_id, coalesce(p_mp_payment, pg.mp_payment_id), 'acreditado',
        coalesce(pg.cuotas, 1)::smallint, null, coalesce(p_mp_order, pg.mp_order_id)
      );
      return 'acreditado: mandado';
    end if;

    if ped.id is null then
      if pg.plus_cliente_id is not null then
        -- Un alta de Plus que el banco aprobó después: se le da el mes.
        -- `plus_alta_resultado` es idempotente, así que un aviso repetido o
        -- una renovación ya activada no le dan un mes de más.
        perform public.plus_alta_resultado(
          pg.id, 'acreditado', p_mp_payment, p_mp_order, null
        );
        return 'acreditado: MODO YA Plus quedó activo';
      end if;
      -- Un pago sin pedido ni cliente: datos de prueba que se borraron, o algo
      -- de antes de 0072. Queda asentado y lo mira una persona.
      update public.pagos
         set estado = 'acreditado',
             mp_payment_id = coalesce(p_mp_payment, mp_payment_id),
             mp_order_id = coalesce(p_mp_order, mp_order_id),
             acreditado_en = coalesce(acreditado_en, now())
       where id = pg.id;
      return 'acreditado, pero el pago no tiene pedido: lo tiene que mirar una persona';
    end if;

    if ped.estado = 'pendiente_pago' then
      perform public.confirmar_pago_online(
        ped.id,
        coalesce(p_mp_payment, pg.mp_payment_id),
        'acreditado',
        coalesce(pg.cuotas, 1)::smallint,
        null,
        coalesce(p_mp_order, pg.mp_order_id)
      );
      return 'acreditado y mandado al local';
    end if;

    if ped.estado in ('cancelado', 'rechazado') then
      update public.pagos
         set estado = 'acreditado',
             mp_payment_id = coalesce(p_mp_payment, mp_payment_id),
             mp_order_id = coalesce(p_mp_order, mp_order_id),
             acreditado_en = coalesce(acreditado_en, now()),
             reembolso_pedido_en = coalesce(reembolso_pedido_en, now())
       where id = pg.id and reembolsado_en is null;
      return 'acreditado tarde, el pedido ya estaba ' || ped.estado::text ||
             ': se pidió la devolución';
    end if;

    update public.pagos
       set estado = 'acreditado', acreditado_en = coalesce(acreditado_en, now())
     where id = pg.id and estado <> 'acreditado';
    return 'ya estaba resuelto';
  end if;

  if p_estado = 'rechazado' then
    if pg.estado = 'acreditado' then
      return 'el pago ya estaba acreditado: no se toca';
    end if;
    update public.pagos
       set estado = 'rechazado',
           detalle = coalesce(p_detalle, detalle),
           mp_payment_id = coalesce(p_mp_payment, mp_payment_id),
           mp_order_id = coalesce(p_mp_order, mp_order_id)
     where id = pg.id;
    return 'rechazado: el cliente puede pagar con otra tarjeta';
  end if;

  if p_estado = 'reembolsado' then
    if pg.estado = 'reembolsado' then
      -- La devolución la hicimos nosotros (rechazo del local, 0060) y este es
      -- el aviso de Mercado Pago confirmándola.
      return 'ya estaba devuelto';
    end if;

    -- La pidió la administración desde el panel (0085): la anota
    -- `confirmar_devolucion`, con su descuento al local si corresponde.
    if p_monto_reembolsado is not null and p_monto_reembolsado <=
       (select coalesce(sum(d.monto), 0) from public.devoluciones d where d.pago_id = pg.id) then
      return 'la devolución la pidió la administración';
    end if;

    if p_monto_reembolsado is not null and p_monto_reembolsado < pg.monto then
      -- Una parte. El pago sigue acreditado por la diferencia: marcarlo
      -- reembolsado diría que no entró nada. Se anota cuánto volvió y lo mira
      -- una persona, porque el pedido pudo haberse entregado igual.
      update public.pagos
         set monto_reembolsado = p_monto_reembolsado,
             mp_refund_id = coalesce(mp_refund_id, p_mp_payment)
       where id = pg.id;
      return format('devolución parcial de $%s de $%s desde Mercado Pago: revisar la liquidación del local',
                    p_monto_reembolsado, pg.monto);
    end if;

    update public.pagos
       set estado = 'reembolsado',
           reembolsado_en = coalesce(reembolsado_en, now()),
           monto_reembolsado = coalesce(p_monto_reembolsado, monto_reembolsado, monto),
           mp_refund_id = coalesce(mp_refund_id, p_mp_payment)
     where id = pg.id;
    return 'devuelto desde Mercado Pago: revisar la liquidación del local';
  end if;

  return 'el aviso no cambia nada (' || p_estado::text || ')';
end;
$$;

-- ---------------------------------------------------------------------------
-- Devolverlo
-- ---------------------------------------------------------------------------

-- En un trigger y no en `cancelar_envio` para que ningún camino se la saltee:
-- lo puede cancelar el cliente, la administración o el reloj.
create function public.devolver_mandado_cancelado()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  update public.pagos
     set reembolso_pedido_en = coalesce(reembolso_pedido_en, now())
   where envio_id = new.id and estado = 'acreditado' and reembolsado_en is null;
  return null;
end;
$$;

create trigger envios_devolver_mandado
  after update of estado on public.envios
  for each row when (new.estado = 'cancelado' and old.estado <> 'cancelado' and new.cliente_id is not null)
  execute function public.devolver_mandado_cancelado();

-- Las dos de 0085, que solo miraban pedidos: sin esto la devolución de un
-- mandado no salía nunca y tampoco se enteraba nadie.
create or replace function public.reembolsos_pendientes()
returns table (pago_id uuid, pedido_id uuid, codigo text, mp_order_id text, monto integer)
language sql stable security definer set search_path = public
as $$
  select pg.id, coalesce(p.id, e.id), coalesce(p.codigo, e.codigo), pg.mp_order_id,
         pg.monto - coalesce(pg.monto_reembolsado, 0)
    from public.pagos pg
    left join public.pedidos p on p.pago_id = pg.id
    left join public.envios e on e.id = pg.envio_id
   where (p.id is not null or e.id is not null)
     and pg.reembolso_pedido_en is not null
     and pg.reembolsado_en is null
     and pg.monto > coalesce(pg.monto_reembolsado, 0)
     -- Una parcial a mitad de camino primero: si no, las dos pedirían lo mismo.
     and not exists (select 1 from public.devoluciones d
                      where d.pago_id = pg.id and d.devuelta_en is null
                        and d.pedida_en > now() - interval '1 day')
     -- Despues de un dia intentando, lo mira una persona: puede ser que
     -- Mercado Pago no deje devolverlo y haya que resolverlo por afuera.
     and pg.reembolso_pedido_en > now() - interval '1 day';
$$;

create or replace function public.avisos_del_panel_por_reloj()
returns void
language plpgsql security definer set search_path = public
as $$
declare x record;
begin
  for x in
    select p.id, p.codigo, c.nombre
      from public.pedidos p join public.comercios c on c.id = p.comercio_id
     where p.estado = 'pagado'
       and coalesce(p.pagado_en, p.creado_en) between now() - interval '15 minutes' and now() - interval '5 minutes'
  loop
    perform public.avisar_a_la_administracion('sin_aceptar', x.nombre || ' no acepta un pedido',
      'El ' || x.codigo || ' se cancela solo si no lo toma. Conviene llamar.',
      '/admin/pedidos', 'sin_aceptar:' || x.id, 'pedidos', interval '10 minutes');
  end loop;

  for x in
    select d.id::text as clave, p.codigo, d.monto
      from public.devoluciones d join public.pedidos p on p.id = d.pedido_id
     where d.devuelta_en is null and d.error is not null and d.intentos >= 3
    union all
    select pg.id::text, coalesce(p.codigo, e.codigo), pg.monto
      from public.pagos pg
      left join public.pedidos p on p.pago_id = pg.id
      left join public.envios e on e.id = pg.envio_id
     where coalesce(p.id, e.id) is not null
       and pg.reembolso_pedido_en is not null and pg.reembolsado_en is null
       and pg.reembolso_error is not null and pg.reembolso_pedido_en < now() - interval '10 minutes'
  loop
    perform public.avisar_a_la_administracion('devolucion', 'Una devolución no salió',
      public.pesos_legibles(x.monto) || ' de ' || x.codigo, '/admin/pedidos', 'no_salio:' || x.clave);
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- El reloj
-- ---------------------------------------------------------------------------

create function public.vencer_mandados()
returns void
language sql security definer set search_path = public
as $$
  -- Los que no se pagaron, con los mismos plazos que un pedido (0068): media
  -- hora, o un día si el banco lo está revisando.
  update public.envios e
     set estado = 'cancelado', motivo_cancelacion = 'El pago no se completó a tiempo'
   where e.cliente_id is not null and e.estado = 'cotizado'
     and e.creado_en < now() - case
           when exists (select 1 from public.pagos pg
                         where pg.envio_id = e.id and pg.estado = 'pendiente' and pg.mp_order_id is not null)
             then interval '1 day' else interval '30 minutes' end;

  -- Los pagos que no consiguen rider. Antes la búsqueda seguía para siempre y
  -- no molestaba a nadie; ahora hay plata del cliente adentro. La hora cuenta
  -- de nuevo si un rider lo tomó y se bajó.
  update public.envios e
     set estado = 'cancelado',
         motivo_cancelacion = 'No conseguimos un rider. Te devolvemos la plata a la tarjeta.'
   where e.cliente_id is not null and e.estado = 'buscando_repartidor'
     and greatest(e.confirmado_en,
                  (select max(a.creado_en) from public.abandonos_envio a where a.envio_id = e.id))
         < now() - interval '1 hour'
     and not exists (select 1 from public.ofertas o
                      where o.envio_id = e.id and o.respuesta is null and o.expira_en > now());
$$;

revoke execute on function public.vencer_mandados() from public, anon, authenticated;

select cron.schedule('vencer-mandados', '*/5 * * * *', $$select public.vencer_mandados()$$);
