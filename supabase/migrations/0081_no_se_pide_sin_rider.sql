-- 0081 - No se puede pedir si no hay ningún rider conectado
--
-- Hasta ahora nada miraba si había quien repartiera. Un cliente podía armar el
-- pedido y pagarlo con tarjeta a las 4 de la mañana con todos los riders
-- desconectados: el local lo aceptaba y lo cocinaba, la búsqueda (que desde
-- 0077 no se rinde) le sonaba a nadie, y la única salida era que la
-- administración lo cancelara y le devolviera la plata. Cocina perdida para el
-- local, costo del cobro y la devolución, y un cliente enojado. El 10/12 en
-- producción había un rider aprobado y ninguno conectado.
--
-- "Hay rider" significa lo mismo que para el motor de ofertas (0078): aprobado,
-- conectado, de la ciudad y con señal en los últimos 10 minutos. Uno que cerró
-- la app no cuenta. No se mira si está ocupado: uno ocupado termina y toma el
-- siguiente, y si se exigiera uno libre se cortarían pedidos en hora pico.
--
-- Se exige en dos momentos:
--
--   * Al crear el pedido o el mandado, con triggers: cubre `crear_pedido`,
--     `crear_mandado` y cualquier camino que alguien agregue.
--   * Justo antes de cobrar la tarjeta (`tomar_el_cobro`): entre armar el
--     pedido y poner la tarjeta pueden pasar minutos y el último rider pudo
--     desconectarse. Ahí no se cobra nada; el pedido queda esperando el pago y
--     si el cliente no reintenta lo cierra `cerrar_pagos_vencidos()`.
--
-- Queda un borde: el rider se desconecta en los segundos que tarda Mercado
-- Pago en aprobar. Ese pedido entra pago, y lo resuelve lo que ya existía (la
-- búsqueda sigue, y la administración puede cancelarlo con devolución).
--
-- Las conexiones directas a la base como `postgres` (sql.ps1, los tests, los
-- scripts de datos de prueba) no pasan por este control: la app y las Edge
-- Functions entran siempre por PostgREST como `authenticator`. Sin esta
-- excepción cada test que arma un pedido tendría que inventar un rider
-- conectado, y `postgres` igual puede escribir lo que quiera.
--
--   MY010  no hay ningún rider conectado para llevar el pedido

create or replace function public.hay_rider_disponible(p_ciudad uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.repartidores r
     where r.ciudad_id = p_ciudad
       and r.estado_aprobacion = 'aprobado'
       and r.conectado
       and r.ultima_ubicacion is not null
       -- Mismo plazo que `repartidores_cercanos` (0078).
       and r.ultima_ubicacion_en > now() - interval '10 minutes'
  );
$$;

comment on function public.hay_rider_disponible(uuid) is
  'Hay al menos un rider que hoy recibiria la oferta: aprobado, conectado y con senal en los ultimos 10 minutos. Mismo criterio que repartidores_cercanos.';

revoke execute on function public.hay_rider_disponible(uuid) from public, anon;
grant execute on function public.hay_rider_disponible(uuid) to authenticated;

-- Solo cuenta lo que llega desde la app (ver arriba por qué).
create or replace function public.exigir_rider_disponible()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if session_user <> 'postgres' and not public.hay_rider_disponible(new.ciudad_id) then
    raise exception 'En este momento no hay riders conectados para llevar tu pedido. Probá de nuevo en un rato.'
      using errcode = 'MY010';
  end if;
  return new;
end;
$$;

-- Es de trigger: nadie la llama por /rpc.
revoke execute on function public.exigir_rider_disponible() from public, anon, authenticated;

drop trigger if exists pedidos_exigir_rider on public.pedidos;
create trigger pedidos_exigir_rider
  before insert on public.pedidos
  for each row execute function public.exigir_rider_disponible();

-- Solo los mandados del cliente. La cadetería del local (`comercio_id`) queda
-- afuera: no hay cobro de por medio y el local la relanza él mismo (0029).
drop trigger if exists envios_exigir_rider on public.envios;
create trigger envios_exigir_rider
  before insert on public.envios
  for each row when (new.cliente_id is not null)
  execute function public.exigir_rider_disponible();

-- ---------------------------------------------------------------------------
-- Antes de cobrar, otra vez
-- ---------------------------------------------------------------------------

-- Igual que en 0068 más el chequeo del rider, que va antes de tocar `pagos`:
-- si fuera después, el intento quedaría "tomado" y el reintento de dentro de un
-- minuto chocaría con "Estamos procesando tu pago".
create or replace function public.tomar_el_cobro(p_pedido uuid)
returns table (clave text, motivo text, mensaje text)
language plpgsql security definer set search_path = public
as $$
declare
  ped public.pedidos;
  pg  public.pagos;
  n   smallint;
begin
  -- El lock del pedido es lo que hace atómica la toma: dos pedidos de cobro a
  -- la vez se ordenan acá, y el segundo ve el pago que dejó el primero.
  select * into ped from public.pedidos where id = p_pedido for update;
  if ped.id is null then
    return query select null::text, 'sin_pedido'::text, 'El pedido no existe.'::text;
    return;
  end if;
  if ped.estado <> 'pendiente_pago' then
    return query select null::text, 'otro_estado'::text,
                        'Este pedido ya no está esperando el pago.'::text;
    return;
  end if;

  if session_user <> 'postgres' and not public.hay_rider_disponible(ped.ciudad_id) then
    return query select null::text, 'sin_rider'::text,
                        'Justo ahora no quedan riders conectados para llevar tu pedido. No te cobramos nada: probá de nuevo en un rato.'::text;
    return;
  end if;

  if ped.pago_id is not null then
    select * into pg from public.pagos where id = ped.pago_id for update;
  end if;

  if pg.id is null then
    -- Primer intento: el pago nace acá, antes de hablar con Mercado Pago. Nace
    -- antes a propósito: es lo que le permite al segundo toque darse cuenta de
    -- que ya hay un cobro en vuelo.
    insert into public.pagos (metodo, estado, monto, intentos, cobro_tomado_en)
    values ('mercado_pago', 'pendiente', ped.total, 1, now())
    returning * into pg;
    update public.pedidos set pago_id = pg.id where id = ped.id;
    n := 1;

  elsif pg.estado = 'acreditado' then
    return query select null::text, 'ya_pago'::text, 'Este pedido ya está pago.'::text;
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

revoke execute on function public.tomar_el_cobro(uuid) from public, anon, authenticated;
