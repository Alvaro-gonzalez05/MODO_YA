-- 0084 - La cocina tiene dos pasos y el rider sale antes de que esté listo
--
-- Lo pidió Carolina con el rediseño del panel del local. Hasta ahora el pedido
-- pasaba por tres pasos en la cocina (Aceptado → En preparación → Listo) y el
-- rider se salía a buscar recién al tocar "Listo": la comida esperaba en el
-- mostrador lo que tardara en encontrarse un rider y en llegar.
--
-- La regla nueva:
--
--   * **Aceptar ya es "en preparación".** El paso `aceptado` sigue existiendo
--     por dentro (queda en los eventos y en `aceptado_en`, y el cliente recibe
--     su aviso de siempre), pero el pedido no se queda ahí: las apps viejas que
--     todavía muestran "Empezar a preparar" llaman a `avanzar_pedido` con
--     `en_preparacion` sobre un pedido que ya está en ese estado, y eso no
--     cambia nada ni da error.
--   * **El rider sale solo, antes de que esté listo.** Al aceptar se guarda a
--     qué hora va a estar listo (`listo_estimado_en`) con la demora que el
--     local cargó en "Mi local". Un cron lo saca a buscar rider unos minutos
--     antes, así el rider llega cuando la comida sale. Si la cocina toca
--     "Listo" antes, se sale a buscar en ese momento, como siempre.
--   * **El rider no lo puede retirar si la cocina no tocó "Listo".** Sin esto,
--     un rider que llegaba antes y lo marcaba retirado dejaba el pedido trabado
--     en "en preparación": el pedido solo pasa a "en camino" desde "listo"
--     (`sincronizar_pedido_con_envio`). Para que la app del rider lo sepa en
--     vivo, el envío guarda cuándo lo marcaron listo (`envios.listo_en`).
--
-- Que la demora se aprenda sola con lo que tarda cada local queda para cuando
-- haya pedidos reales: hoy no hay historia de dónde sacarla.

-- ---------------------------------------------------------------------------
-- Columnas
-- ---------------------------------------------------------------------------

alter table public.pedidos add column if not exists listo_estimado_en timestamptz;
alter table public.envios  add column if not exists listo_en timestamptz;

comment on column public.pedidos.listo_estimado_en is
  'A qué hora la cocina calcula tenerlo listo: aceptado + demora_estimada_min del local.';
comment on column public.envios.listo_en is
  'Cuándo el local marcó listo el pedido de este envío. Hasta entonces el rider no lo puede retirar.';

-- Los envíos de pedidos que ya estaban listos o más adelante.
update public.envios e set listo_en = p.listo_en
  from public.pedidos p
 where p.envio_id = e.id and p.listo_en is not null and e.listo_en is null;

-- ---------------------------------------------------------------------------
-- Aceptar deja el pedido en preparación, con su hora estimada
-- ---------------------------------------------------------------------------

create or replace function public.aceptar_pedido(p_pedido uuid)
 returns pedidos
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare
  ped public.pedidos;
  com public.comercios;
  cli public.clientes;
  env public.envios;
begin
  select * into ped from public.pedidos
   where id = p_pedido and comercio_id = public.mi_comercio_id() for update;
  if ped.id is null then
    raise exception 'El pedido no existe o no es de tu comercio'
      using errcode = 'MY004';
  end if;
  if ped.estado <> 'pagado' then
    raise exception 'Solo se puede aceptar un pedido pagado' using errcode = 'MY001';
  end if;

  select * into com from public.comercios where id = ped.comercio_id;
  select * into cli from public.clientes  where id = ped.cliente_id;

  -- El envio hereda la cotizacion congelada del pedido, no una nueva.
  insert into public.envios (
    ciudad_id, comercio_id, pedido_id,
    origen_calle, origen_referencia, origen_ubicacion,
    destino_calle, destino_referencia, destino_ubicacion,
    cliente_nombre, cliente_telefono, cliente_indicaciones,
    tarifario_id, distancia_km, km_adicionales,
    ganancia_repartidor, comision, minutos_estimados,
    paga, estado
  ) values (
    ped.ciudad_id, com.id, ped.id,
    com.calle, com.referencia, com.ubicacion,
    ped.entrega_calle, ped.entrega_referencia, ped.entrega_ubicacion,
    cli.nombre, coalesce(cli.telefono, ''), ped.nota_cliente,
    ped.envio_tarifario_id, ped.envio_distancia_km, ped.envio_km_adicionales,
    ped.envio_ganancia_repartidor, ped.envio_comision, ped.envio_minutos_estimados,
    -- En el marketplace el envio ya lo pago el cliente dentro del total.
    'cliente', 'cotizado'
  ) returning * into env;

  insert into public.envio_eventos (envio_id, estado_nuevo, actor_id, actor_rol)
  values (env.id, 'cotizado', auth.uid(), 'comercio');

  -- Dos pasos y no un salto directo: `aceptado` es el que le avisa al
  -- cliente y deja `aceptado_en`, y la transición pagado → en_preparacion no
  -- existe a propósito (la sigue usando todo lo que mira el historial).
  update public.pedidos
     set estado = 'aceptado', envio_id = env.id,
         listo_estimado_en = now() + make_interval(mins => coalesce(com.demora_estimada_min, 25))
   where id = ped.id;

  update public.pedidos set estado = 'en_preparacion'
   where id = ped.id
  returning * into ped;

  return ped;
end;
$function$;

-- ---------------------------------------------------------------------------
-- "Listo" marca el envío, para que el rider lo pueda retirar
-- ---------------------------------------------------------------------------

create or replace function public.avanzar_pedido(p_pedido uuid, p_nuevo estado_pedido)
 returns pedidos
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare ped public.pedidos;
begin
  if p_nuevo not in ('en_preparacion','listo') then
    raise exception 'Ese estado no lo maneja el comercio' using errcode = '42501';
  end if;

  -- Con `en_preparacion` sobre un pedido que ya lo está (lo deja así
  -- aceptar_pedido desde 0084) el update no cambia el estado y no dispara
  -- nada: es lo que mandan las apps viejas con "Empezar a preparar".
  update public.pedidos set estado = p_nuevo
   where id = p_pedido and comercio_id = public.mi_comercio_id()
  returning * into ped;

  if ped.id is null then
    raise exception 'El pedido no existe o no es de tu comercio'
      using errcode = 'MY004';
  end if;

  -- Si el cron todavía no lo había sacado a buscar (la cocina terminó antes
  -- de lo calculado), se sale ahora.
  if p_nuevo = 'listo' and ped.envio_id is not null then
    update public.envios set listo_en = coalesce(listo_en, now())
     where id = ped.envio_id;
    update public.envios set estado = 'buscando_repartidor'
     where id = ped.envio_id and estado = 'cotizado';
    perform public.ofrecer_al_siguiente(ped.envio_id);
  end if;

  return ped;
end;
$function$;

-- ---------------------------------------------------------------------------
-- El cron que sale a buscar rider antes de que esté listo
-- ---------------------------------------------------------------------------

-- Minutos antes de la hora estimada en que se empieza a buscar. Diez alcanza
-- para que un rider acepte y cruce Malargüe; si llega antes, espera en el
-- local, que es mejor que la comida enfriándose en el mostrador.
create or replace function public.salir_a_buscar_rider_a_tiempo()
 returns integer
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare
  e record;
  n integer := 0;
begin
  for e in
    update public.envios en set estado = 'buscando_repartidor'
      from public.pedidos p
     where p.envio_id = en.id
       and en.estado = 'cotizado'
       and p.estado = 'en_preparacion'
       and p.listo_estimado_en <= now() + interval '10 minutes'
    returning en.id
  loop
    perform public.ofrecer_al_siguiente(e.id);
    n := n + 1;
  end loop;
  return n;
end;
$function$;

revoke execute on function public.salir_a_buscar_rider_a_tiempo() from public, anon, authenticated;

select cron.schedule('buscar-rider-a-tiempo', '20 seconds',
  $$select public.salir_a_buscar_rider_a_tiempo()$$);

-- ---------------------------------------------------------------------------
-- El rider no retira lo que la cocina no terminó
-- ---------------------------------------------------------------------------

create or replace function public.avanzar_estado(p_envio uuid, p_nuevo estado_envio)
 returns envios
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare e public.envios;
begin
  if p_nuevo = 'entregado' then
    raise exception 'Usa confirmar_entrega() para cerrar el envio'
      using errcode = '42501';
  end if;

  -- Solo los envíos de pedidos de la app: los de cadetería y los mandados no
  -- tienen cocina que esperar.
  if p_nuevo in ('retirado', 'en_camino') and exists (
    select 1 from public.envios en
     where en.id = p_envio
       and en.repartidor_id = public.mi_repartidor_id()
       and en.pedido_id is not null
       and en.listo_en is null
  ) then
    raise exception 'El local todavía no lo marcó listo. Esperá a que te lo entreguen.'
      using errcode = 'MY001';
  end if;

  update public.envios set estado = p_nuevo
   where id = p_envio
     and repartidor_id = public.mi_repartidor_id()
  returning * into e;

  if e.id is null then
    raise exception 'El envio no existe o no es tuyo' using errcode = 'MY004';
  end if;
  return e;
end;
$function$;

-- ---------------------------------------------------------------------------
-- Las vistas que leen las apps
-- ---------------------------------------------------------------------------
-- Las columnas nuevas van al final: `create or replace view` solo deja
-- agregar, no mover ni renombrar.

create or replace view public.v_envios with (security_invoker = true) as
 SELECT e.id,
    e.codigo,
    e.ciudad_id,
    e.servicio,
    e.pedido_id,
    e.comercio_id,
    c.nombre AS comercio_nombre,
    e.repartidor_id,
    public.nombre_repartidor(e.repartidor_id) AS repartidor_nombre,
    e.origen_calle,
    e.origen_referencia,
    extensions.st_y((e.origen_ubicacion)::extensions.geometry) AS origen_lat,
    extensions.st_x((e.origen_ubicacion)::extensions.geometry) AS origen_lng,
    e.destino_calle,
    e.destino_referencia,
    extensions.st_y((e.destino_ubicacion)::extensions.geometry) AS destino_lat,
    extensions.st_x((e.destino_ubicacion)::extensions.geometry) AS destino_lng,
    e.cliente_nombre,
    e.cliente_telefono,
    e.cliente_indicaciones,
    e.distancia_km,
    e.km_adicionales,
    e.ganancia_repartidor,
    e.comision,
    e.total,
    e.minutos_estimados,
    e.paga,
    e.estado,
    e.codigo_entrega,
    e.creado_en,
    e.confirmado_en,
    e.asignado_en,
    e.en_local_en,
    e.retirado_en,
    e.entregado_en,
    e.cancelado_en,
    e.motivo_cancelacion,
    e.cobrar_al_entregar,
    e.cobro_metodo,
    e.cliente_id,
    e.listo_en
   FROM (public.envios e
     LEFT JOIN public.comercios c ON ((c.id = e.comercio_id)));

create or replace view public.v_pedidos with (security_invoker = true) as
 SELECT p.id,
    p.codigo,
    p.ciudad_id,
    p.estado,
    p.cliente_id,
    p.cliente_nombre,
    p.cliente_telefono,
    p.comercio_id,
    c.nombre AS comercio_nombre,
    c.logo_url AS comercio_logo_url,
    p.entrega_calle,
    p.entrega_referencia,
    extensions.st_y((p.entrega_ubicacion)::extensions.geometry) AS entrega_lat,
    extensions.st_x((p.entrega_ubicacion)::extensions.geometry) AS entrega_lng,
    p.subtotal,
    p.costo_envio,
    p.total,
    p.metodo_pago,
    p.envio_id,
    p.envio_minutos_estimados,
    p.nota_cliente,
    p.motivo_rechazo,
    p.motivo_cancelacion,
    p.creado_en,
    p.pagado_en,
    p.aceptado_en,
    p.listo_en,
    p.entregado_en,
    p.cancelado_en,
    pg.estado AS pago_estado,
    p.envio_cubierto,
    p.listo_estimado_en
   FROM ((public.pedidos p
     LEFT JOIN public.comercios c ON ((c.id = p.comercio_id)))
     LEFT JOIN public.pagos pg ON ((pg.id = p.pago_id)));
