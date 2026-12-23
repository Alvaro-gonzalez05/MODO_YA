-- 0085 - La administración devuelve lo que decide y se entera de lo que pasa
--
-- Tres cosas que salieron de revisar el panel de Carolina:
--
--   1. **Devolver una parte, o todo, desde un reclamo.** Hasta ahora la plata
--      volvía sola y siempre entera, y solo si el local rechazaba o el pedido
--      se cancelaba. Un "me faltó la gaseosa" no tenía salida: los términos
--      dicen "lo resolvemos caso por caso" y no había cómo. Ahora la
--      administración elige cuánto y quién lo paga (MODO YA, o el local en su
--      próxima liquidación).
--   2. **Avisos.** A la administración no le llegaba ninguno: un reclamo o un
--      local anotado en la web se veían solo si entraba a buscarlos.
--   3. **Cada cuánto se le paga a cada local.** Lo acuerda Carolina con cada uno.
--
-- La base no habla con Mercado Pago (el access token vive en la Edge Function
-- `reembolsar`): acá queda anotada la devolución y la función la ejecuta, igual
-- que en 0060. Si falla, queda el motivo a la vista y se puede reintentar.

-- ---------------------------------------------------------------------------
-- 1. Devoluciones
-- ---------------------------------------------------------------------------

create table public.devoluciones (
  id            uuid primary key default gen_random_uuid(),
  pago_id       uuid not null references public.pagos(id),
  pedido_id     uuid not null references public.pedidos(id) on delete cascade,
  reclamo_id    uuid references public.reclamos(id) on delete set null,
  monto         integer not null check (monto > 0),
  -- Cuánto de eso se le descuenta al local. 0 = lo pone MODO YA.
  cargo_local   integer not null default 0 check (cargo_local >= 0 and cargo_local <= monto),
  motivo        text not null,
  pedida_por    uuid references public.perfiles(id) on delete set null,
  pedida_en     timestamptz not null default now(),
  -- La función la toma antes de llamar a Mercado Pago: dos vueltas a la vez
  -- (el botón y el cron en el mismo minuto) no pueden devolver dos veces.
  tomada_en     timestamptz,
  intentos      integer not null default 0,
  error         text,
  devuelta_en   timestamptz,
  mp_refund_id  text
);

create index devoluciones_pago_idx on public.devoluciones (pago_id);
create index devoluciones_pendientes_idx on public.devoluciones (pedida_en) where devuelta_en is null;

alter table public.devoluciones enable row level security;
-- Solo se lee, y solo la administración: se escribe por las funciones de abajo.
create policy devoluciones_leer on public.devoluciones
  for select to authenticated using ((select public.es_admin()));
revoke all on public.devoluciones from anon, authenticated;
grant select on public.devoluciones to authenticated;

-- El motivo por el que no salió una devolución total (rechazo, cancelación).
-- Antes quedaba en el log de la función, que no mira nadie.
alter table public.pagos add column if not exists reembolso_error text;

create or replace function public.admin_devolver(
  p_pedido     uuid,
  p_monto      integer,
  p_motivo     text,
  p_paga_local boolean default false,
  p_reclamo    uuid default null
)
returns public.devoluciones
language plpgsql security definer set search_path = public
as $$
declare
  ped public.pedidos;
  pg  public.pagos;
  ya  integer;
  dev public.devoluciones;
begin
  perform public.exigir_admin();

  select * into ped from public.pedidos where id = p_pedido;
  if ped.id is null then
    raise exception 'El pedido no existe' using errcode = 'MY004';
  end if;

  -- `for update`: dos toques seguidos no pueden pasar los dos la cuenta de
  -- cuánto queda.
  select * into pg from public.pagos where id = ped.pago_id for update;
  if pg.id is null or pg.estado not in ('acreditado', 'reembolsado') then
    raise exception 'Ese pedido no se cobró: no hay nada que devolver' using errcode = 'MY001';
  end if;
  if pg.estado = 'reembolsado' or pg.reembolso_pedido_en is not null then
    raise exception 'Ese pedido ya se devuelve entero' using errcode = 'MY001';
  end if;
  if coalesce(trim(p_motivo), '') = '' then
    raise exception 'Escribí por qué se devuelve' using errcode = 'MY001';
  end if;

  -- El mayor de los dos: lo que pidió la administración desde acá (haya salido
  -- o no) y lo que Mercado Pago dice que ya volvió, que puede haberse devuelto
  -- desde su panel.
  select greatest(coalesce(sum(monto), 0), coalesce(pg.monto_reembolsado, 0))::integer into ya
    from public.devoluciones where pago_id = pg.id;
  if p_monto is null or p_monto <= 0 or p_monto > pg.monto - ya then
    raise exception 'Se puede devolver hasta %', public.pesos_legibles(greatest(pg.monto - ya, 0))
      using errcode = 'MY001';
  end if;

  insert into public.devoluciones (pago_id, pedido_id, reclamo_id, monto, cargo_local, motivo, pedida_por)
  values (
    pg.id, ped.id, p_reclamo, p_monto,
    -- Al local nunca más que lo que vendió: el envío es de MODO YA.
    case when p_paga_local then least(p_monto, ped.subtotal) else 0 end,
    trim(p_motivo), auth.uid()
  ) returning * into dev;

  -- Que salga ahora y no en el próximo minuto. Si no sale, insiste el cron.
  perform public.reembolsar_lo_pendiente();
  return dev;
end;
$$;

revoke execute on function public.admin_devolver(uuid, integer, text, boolean, uuid) from public, anon;
grant execute on function public.admin_devolver(uuid, integer, text, boolean, uuid) to authenticated;

-- Lo que la función tiene que devolver. Se toman de a una vuelta por minuto:
-- lo tomado hace menos de dos minutos lo está haciendo otra.
create or replace function public.tomar_devoluciones()
returns table (id uuid, codigo text, mp_order_id text, monto integer, ya_devuelto integer, intentos integer)
language sql security definer set search_path = public
as $$
  with tomadas as (
    update public.devoluciones d
       set tomada_en = now(), intentos = d.intentos + 1
     where d.id in (
       select x.id from public.devoluciones x
        where x.devuelta_en is null
          and x.pedida_en > now() - interval '1 day'
          and (x.tomada_en is null or x.tomada_en < now() - interval '2 minutes')
          -- De a una por pago: la siguiente necesita saber cuánto volvió ya.
          and not exists (
            select 1 from public.devoluciones o
             where o.pago_id = x.pago_id and o.devuelta_en is null
               and (o.pedida_en, o.id) < (x.pedida_en, x.id))
        order by x.pedida_en
          for update skip locked
     )
    returning d.*
  )
  select t.id, p.codigo, pg.mp_order_id, t.monto,
         coalesce((select sum(h.monto) from public.devoluciones h
                    where h.pago_id = t.pago_id and h.devuelta_en is not null), 0)::integer,
         t.intentos
    from tomadas t
    join public.pagos pg on pg.id = t.pago_id
    join public.pedidos p on p.id = t.pedido_id;
$$;

create or replace function public.confirmar_devolucion(p_devolucion uuid, p_mp_refund text)
returns void
language plpgsql security definer set search_path = public
as $$
declare
  dev  public.devoluciones;
  ped  public.pedidos;
  suma integer;
begin
  update public.devoluciones
     set devuelta_en = now(), mp_refund_id = p_mp_refund, error = null
   where id = p_devolucion and devuelta_en is null
  returning * into dev;
  -- Ya estaba confirmada: no se le cobra dos veces al local.
  if dev.id is null then return; end if;

  select * into ped from public.pedidos where id = dev.pedido_id;
  select sum(monto) into suma from public.devoluciones
   where pago_id = dev.pago_id and devuelta_en is not null;

  -- `greatest` y no una suma: el aviso de Mercado Pago también escribe esta
  -- columna, con el acumulado, y puede llegar antes o después que esto.
  update public.pagos
     set monto_reembolsado = greatest(coalesce(monto_reembolsado, 0), suma),
         mp_refund_id = p_mp_refund,
         estado = case when suma >= monto then 'reembolsado'::public.estado_pago else estado end,
         reembolsado_en = case when suma >= monto then coalesce(reembolsado_en, now()) else reembolsado_en end
   where id = dev.pago_id;

  -- Recién acá, con la plata devuelta: si no salió, no hay nada que descontarle.
  if dev.cargo_local > 0 then
    insert into public.cargos_comercio (comercio_id, concepto, detalle, monto, fecha, pedido_id)
    values (ped.comercio_id, 'ajuste',
            format('Devolución al cliente por el pedido %s: %s', ped.codigo, dev.motivo),
            dev.cargo_local, public.hoy(), ped.id);
  end if;

  perform public.avisar(
    (select perfil_id from public.clientes where id = ped.cliente_id),
    'devolucion', 'estado',
    'Te devolvimos ' || public.pesos_legibles(dev.monto),
    'Por el pedido ' || ped.codigo || '. Lo vas a ver en el resumen de tu tarjeta.',
    '/cliente/pedidos/' || ped.id, null, 'devolucion:' || dev.id, interval '12 hours');
end;
$$;

create or replace function public.anotar_error_de_devolucion(p_devolucion uuid, p_error text)
returns void
language sql security definer set search_path = public
as $$
  update public.devoluciones set error = left(p_error, 300)
   where id = p_devolucion and devuelta_en is null;
$$;

create or replace function public.anotar_error_de_reembolso(p_pago uuid, p_error text)
returns void
language sql security definer set search_path = public
as $$
  update public.pagos set reembolso_error = left(p_error, 300)
   where id = p_pago and reembolsado_en is null;
$$;

-- "Probar de nuevo": sirve para las dos, la parcial y la total.
create or replace function public.admin_reintentar_devolucion(p_pago uuid)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  perform public.exigir_admin();
  update public.devoluciones set pedida_en = now(), tomada_en = null, error = null
   where pago_id = p_pago and devuelta_en is null;
  update public.pagos set reembolso_pedido_en = now(), reembolso_error = null
   where id = p_pago and reembolso_pedido_en is not null and reembolsado_en is null;
  perform public.reembolsar_lo_pendiente();
end;
$$;

revoke execute on function public.tomar_devoluciones() from public, anon, authenticated;
revoke execute on function public.confirmar_devolucion(uuid, text) from public, anon, authenticated;
revoke execute on function public.anotar_error_de_devolucion(uuid, text) from public, anon, authenticated;
revoke execute on function public.anotar_error_de_reembolso(uuid, text) from public, anon, authenticated;
grant execute on function public.tomar_devoluciones() to service_role;
grant execute on function public.confirmar_devolucion(uuid, text) to service_role;
grant execute on function public.anotar_error_de_devolucion(uuid, text) to service_role;
grant execute on function public.anotar_error_de_reembolso(uuid, text) to service_role;
revoke execute on function public.admin_reintentar_devolucion(uuid) from public, anon;
grant execute on function public.admin_reintentar_devolucion(uuid) to authenticated;

-- La total (rechazo o cancelación) de un pedido al que ya se le había devuelto
-- una parte devuelve solo lo que falta.
create or replace function public.reembolsos_pendientes()
returns table (pago_id uuid, pedido_id uuid, codigo text, mp_order_id text, monto integer)
language sql stable security definer set search_path = public
as $$
  select pg.id, p.id, p.codigo, pg.mp_order_id,
         pg.monto - coalesce(pg.monto_reembolsado, 0)
    from public.pagos pg
    join public.pedidos p on p.pago_id = pg.id
   where pg.reembolso_pedido_en is not null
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

create or replace function public.confirmar_reembolso(p_pago uuid, p_mp_refund text, p_monto integer)
returns void
language sql security definer set search_path = public
as $$
  update public.pagos
     set estado = 'reembolsado',
         reembolsado_en = now(),
         -- El total: lo que volvió ahora más lo que ya se había devuelto.
         monto_reembolsado = monto,
         reembolso_error = null,
         mp_refund_id = p_mp_refund
   where id = p_pago;
$$;

create or replace function public.reembolsar_lo_pendiente()
returns bigint
language plpgsql security definer set search_path = public, extensions
as $$
declare
  url   text;
  clave text;
begin
  if not exists (select 1 from public.reembolsos_pendientes())
     and not exists (select 1 from public.devoluciones
                      where devuelta_en is null and pedida_en > now() - interval '1 day') then
    return null;
  end if;

  select decrypted_secret into url   from vault.decrypted_secrets where name = 'url_funciones';
  select decrypted_secret into clave from vault.decrypted_secrets where name = 'clave_de_servicio';
  if url is null or clave is null then
    raise warning 'Falta el secreto para reembolsar (correr guardar_secretos.ps1)';
    return null;
  end if;

  return net.http_post(
    url := url || '/reembolsar',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || clave
    ),
    body := jsonb_build_object('accion', 'reembolsar'),
    timeout_milliseconds := 60000
  );
end;
$$;

revoke execute on function public.reembolsar_lo_pendiente() from public, anon, authenticated;

-- El aviso de Mercado Pago por una devolución que pidió la administración:
-- es la de 0072 más el control del principio de "reembolsado".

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

revoke execute on function public.resolver_pago_de_mp(text, text, public.estado_pago, text, integer)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2. Avisos para la administración
-- ---------------------------------------------------------------------------
-- Van por la misma cola que los del pedido (`avisos`, 0080), así que salen al
-- celular con el mismo circuito, y además quedan en la campanita del panel.

alter table public.avisos add column if not exists leido_en timestamptz;

create policy avisos_leer_los_mios on public.avisos
  for select to authenticated
  using (perfil_id = (select auth.uid()) and (select public.es_admin()));

-- Los que apagó: no suenan en el celular, pero quedan igual en la campanita.
create table public.avisos_apagados (
  perfil_id uuid not null references public.perfiles(id) on delete cascade default auth.uid(),
  tipo      text not null,
  primary key (perfil_id, tipo)
);
alter table public.avisos_apagados enable row level security;
create policy avisos_apagados_los_mios on public.avisos_apagados
  for all to authenticated
  using (perfil_id = (select auth.uid())) with check (perfil_id = (select auth.uid()));
revoke all on public.avisos_apagados from anon;
grant select, insert, delete on public.avisos_apagados to authenticated;

create or replace function public.leer_mis_avisos()
returns void
language sql security definer set search_path = public
as $$
  update public.avisos set leido_en = now() where perfil_id = auth.uid() and leido_en is null;
$$;
revoke execute on function public.leer_mis_avisos() from public, anon;
grant execute on function public.leer_mis_avisos() to authenticated;

create or replace function public.avisar_a_la_administracion(
  p_tipo text, p_titulo text, p_cuerpo text, p_ruta text, p_clave text,
  p_canal text default 'estado', p_dura interval default interval '12 hours'
)
returns void
language plpgsql security definer set search_path = public
as $$
declare a record;
begin
  for a in select id from public.perfiles where rol = 'admin' loop
    insert into public.avisos (perfil_id, tipo, canal, titulo, cuerpo, ruta, clave, vence_en, enviado_en)
    values (
      a.id, p_tipo, p_canal, p_titulo, p_cuerpo, p_ruta, p_clave || ':' || a.id, now() + p_dura,
      -- Ya "enviado": la cola no lo manda al celular.
      case when exists (select 1 from public.avisos_apagados x where x.perfil_id = a.id and x.tipo = p_tipo)
           then now() end
    )
    on conflict (clave) do nothing;
  end loop;
  perform public.empujar_avisos();
exception when others then
  -- Esto cuelga de un reclamo o de una inscripción de la web: que falle el
  -- aviso no puede hacer que no se guarde lo importante.
  raise warning 'avisar_a_la_administracion %: %', p_tipo, sqlerrm;
end;
$$;
revoke execute on function public.avisar_a_la_administracion(text, text, text, text, text, text, interval)
  from public, anon, authenticated;

create or replace function public.avisos_del_panel()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare quien text;
begin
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
revoke execute on function public.avisos_del_panel() from public, anon, authenticated;

create trigger reclamos_avisar_panel after insert on public.reclamos
  for each row execute function public.avisos_del_panel();
create trigger preinscripciones_avisar_panel after insert on public.preinscripciones
  for each row execute function public.avisos_del_panel();
create trigger solicitudes_rider_avisar_panel after insert on public.solicitudes_rider
  for each row execute function public.avisos_del_panel();
create trigger documentos_avisar_panel after insert or update on public.documentos_repartidor
  for each row execute function public.avisos_del_panel();
create trigger abandonos_avisar_panel after insert on public.abandonos_envio
  for each row execute function public.avisos_del_panel();

-- Lo que no nace de un insert sino del reloj: el pedido que nadie acepta y la
-- devolución que Mercado Pago no deja salir.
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
    select pg.id::text, p.codigo, pg.monto
      from public.pagos pg join public.pedidos p on p.pago_id = pg.id
     where pg.reembolso_pedido_en is not null and pg.reembolsado_en is null
       and pg.reembolso_error is not null and pg.reembolso_pedido_en < now() - interval '10 minutes'
  loop
    perform public.avisar_a_la_administracion('devolucion', 'Una devolución no salió',
      public.pesos_legibles(x.monto) || ' del pedido ' || x.codigo, '/admin/pedidos', 'no_salio:' || x.clave);
  end loop;
end;
$$;
revoke execute on function public.avisos_del_panel_por_reloj() from public, anon, authenticated;
select cron.schedule('avisos-del-panel', '* * * * *', $$select public.avisos_del_panel_por_reloj()$$);

-- Al que reclamó, cuando se le contesta: hasta ahora tenía que entrar a mirar.
create or replace function public.avisar_respuesta_del_reclamo()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if new.estado not in ('resuelto', 'desestimado') or new.estado = old.estado then return null; end if;
  perform public.avisar(new.abierto_por, 'reclamo_respondido', 'estado',
    'Te contestamos el reclamo', coalesce(nullif(left(new.resolucion, 140), ''), 'Entrá para ver la respuesta.'),
    case new.rol_origen::text when 'comercio' then '/local/cuenta/reclamos'
                              when 'repartidor' then '/perfil/reclamos'
                              else '/cliente/cuenta/reclamos' end,
    null, 'reclamo_respondido:' || new.id || ':' || extract(epoch from now())::bigint, interval '12 hours');
  return null;
exception when others then
  raise warning 'avisar_respuesta_del_reclamo: %', sqlerrm;
  return null;
end;
$$;
revoke execute on function public.avisar_respuesta_del_reclamo() from public, anon, authenticated;
create trigger reclamos_avisar_respuesta after update of estado on public.reclamos
  for each row execute function public.avisar_respuesta_del_reclamo();

-- ---------------------------------------------------------------------------
-- 3. Cada cuánto se le paga a cada local
-- ---------------------------------------------------------------------------
-- En una tabla aparte y no en `comercios`: esa la lee cualquiera (es la
-- vidriera) y lo que se acuerda con un local no es asunto de los demás.
create table public.acuerdos_de_pago (
  comercio_id uuid primary key references public.comercios(id) on delete cascade,
  cada        text not null default 'semana' check (cada in ('semana', 'quincena', 'mes')),
  actualizado_en timestamptz not null default now()
);
alter table public.acuerdos_de_pago enable row level security;
create policy acuerdos_leer on public.acuerdos_de_pago for select to authenticated
  using ((select public.es_admin()) or comercio_id = (select public.mi_comercio_id()));
create policy acuerdos_escribir on public.acuerdos_de_pago for all to authenticated
  using ((select public.es_admin())) with check ((select public.es_admin()));
revoke all on public.acuerdos_de_pago from anon;
grant select, insert, update on public.acuerdos_de_pago to authenticated;

do $$
declare t text;
begin
  foreach t in array array['devoluciones', 'acuerdos_de_pago', 'abandonos_envio'] loop
    if not exists (select 1 from pg_publication_tables
                    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
