-- 0082 - El local se abre a mano y se cierra solo al terminar su horario
--
-- Lo pidió Carolina. Hasta ahora `acepta_pedidos` nacía en `true` y nada lo
-- apagaba: un local con horario cargado figuraba abierto todos los días a esa
-- hora aunque nadie hubiera abierto la app. Los pedidos le entraban, nadie los
-- aceptaba, y a los 15 minutos se rechazaban solos con devolución y penalidad
-- (0076). Plata que se mueve para nada y un cliente que no come.
--
-- La regla nueva:
--
--   * **Abrir es a mano.** Al entrar a la app, el local ve "Tu local está
--     cerrado" y lo abre con un botón. El horario solo no alcanza.
--   * **Se abre dentro del horario.** Fuera de horario no hay botón que valga:
--     si lo dejara abrir, el cierre automático lo volvería a cerrar al minuto.
--     El que quiere abrir antes corre su horario.
--   * **Se cierra solo al terminar el turno.** Un cron apaga `acepta_pedidos`
--     a los que están fuera de horario. Al turno siguiente hay que volver a
--     abrir, que es justamente lo que asegura que haya alguien atendiendo.
--
-- Que un local figure abierto sigue siendo `acepta_pedidos` y horario a la
-- vez (`comercio_abierto_en`), así que `crear_pedido` y la vidriera no cambian.
--
-- Como en 0081, las conexiones directas como `postgres` (sql.ps1, tests,
-- datos de prueba) no pasan por los controles nuevos: los tests arman locales
-- abiertos con un insert y no tienen por qué pasar por el botón.

-- ---------------------------------------------------------------------------
-- El horario, separado del interruptor
-- ---------------------------------------------------------------------------

-- La parte de horario de `comercio_abierto_en`, sin mirar el interruptor: la
-- necesitan el cierre automático y el control de "abrir", que justamente
-- deciden sobre el interruptor.
create or replace function public.en_horario_en(
  p_comercio uuid,
  p_momento  timestamp   -- hora local de Mendoza
)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.horarios_comercio h
     where h.comercio_id = p_comercio
       and (
         (h.dia = extract(dow from p_momento) and h.cierra > h.abre
            and p_momento::time >= h.abre and p_momento::time < h.cierra)
         or (h.dia = extract(dow from p_momento) and h.cierra < h.abre
            and p_momento::time >= h.abre)
         or (h.dia = (extract(dow from p_momento)::int + 6) % 7 and h.cierra < h.abre
            and p_momento::time < h.cierra)
       )
  );
$$;

create or replace function public.en_horario(p_comercio uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select public.en_horario_en(p_comercio, (now() at time zone 'America/Argentina/Mendoza'))
$$;

revoke execute on function public.en_horario_en(uuid, timestamp) from public, anon;
revoke execute on function public.en_horario(uuid) from public, anon;
grant execute on function public.en_horario_en(uuid, timestamp) to authenticated;
grant execute on function public.en_horario(uuid) to authenticated;

-- Mismo resultado que en 0020, con el horario en un solo lugar.
create or replace function public.comercio_abierto_en(
  p_comercio uuid,
  p_momento  timestamp
)
returns boolean
language sql stable security definer set search_path = public
as $$
  -- Sin horarios cargados el local no figura abierto: que el cliente no pueda
  -- pedirle a un local que quizas ni esta atendiendo.
  select exists (
           select 1 from public.comercios c
            where c.id = p_comercio and c.estado_aprobacion = 'aprobado' and c.acepta_pedidos
         )
     and public.en_horario_en(p_comercio, p_momento);
$$;

-- ---------------------------------------------------------------------------
-- La vidriera sabe si el local está en horario
-- ---------------------------------------------------------------------------

-- Igual que la vigente más `en_horario` al final (agregar columnas al final no
-- obliga a borrar la vista). La app del local la usa para saber si mostrarle
-- "Abrí tu local" o "Fuera de horario".
create or replace view public.v_comercios
with (security_invoker = true)
as
select c.id,
    c.perfil_id,
    c.ciudad_id,
    c.nombre,
    c.rubro,
    c.rubro_id,
    r.nombre as rubro_nombre,
    c.telefono,
    c.calle,
    c.referencia,
    st_y(c.ubicacion::geometry) as lat,
    st_x(c.ubicacion::geometry) as lng,
    c.logo_url,
    c.acepta_pedidos,
    c.demora_estimada_min,
    c.estado_aprobacion,
    c.creado_en,
    comercio_abierto(c.id) as abierto,
    c.portada_url,
    campania_plus_activa(c.id) is not null as plus,
    (exists (select 1
           from campanias ca
          where ca.comercio_id = c.id and ca.tipo = 'publicidad'::tipo_campania
            and ca.estado = 'activa'::estado_campania and hoy() >= ca.desde
            and (ca.hasta is null or hoy() <= ca.hasta) and fondo_disponible(ca.id) > 0)) as destacado,
    (select max(pr.porcentaje) as max
           from promociones pr
          where pr.comercio_id = c.id and promocion_vigente(pr.id)) as descuento,
    public.en_horario(c.id) as en_horario
   from comercios c
     left join rubros r on r.id = c.rubro_id;

-- ---------------------------------------------------------------------------
-- Nace cerrado, y se abre solo dentro del horario
-- ---------------------------------------------------------------------------

create or replace function public.controlar_apertura_del_local()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if session_user = 'postgres' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.acepta_pedidos := false;
  elsif new.acepta_pedidos and not old.acepta_pedidos and not public.en_horario(new.id) then
    raise exception 'Ahora estás fuera de tu horario. Vas a poder abrir el local cuando empiece tu turno, o cambiá tu horario en Mi local.'
      using errcode = 'MY005';
  end if;
  return new;
end;
$$;

revoke execute on function public.controlar_apertura_del_local() from public, anon, authenticated;

drop trigger if exists comercios_controlar_apertura on public.comercios;
create trigger comercios_controlar_apertura
  before insert or update of acepta_pedidos on public.comercios
  for each row execute function public.controlar_apertura_del_local();

-- ---------------------------------------------------------------------------
-- Se cierra solo al terminar el turno
-- ---------------------------------------------------------------------------

create or replace function public.cerrar_locales_fuera_de_horario()
returns integer
language sql security definer set search_path = public
as $$
  with cerrados as (
    update public.comercios set acepta_pedidos = false
     where acepta_pedidos and not public.en_horario(id)
    returning 1
  )
  select count(*)::integer from cerrados;
$$;

revoke execute on function public.cerrar_locales_fuera_de_horario() from public, anon, authenticated;

-- Cada minuto: el cliente igual no puede pedir fuera de horario (lo frena
-- `comercio_abierto`), así que el minuto de atraso solo demora el cartel.
select cron.unschedule(jobid) from cron.job where jobname = 'cerrar-locales-fuera-de-horario';
select cron.schedule('cerrar-locales-fuera-de-horario', '* * * * *',
                     $$select public.cerrar_locales_fuera_de_horario()$$);

-- Los que hoy están prendidos y fuera de horario se apagan ya; los que están
-- en su turno siguen abiertos hasta que termine.
select public.cerrar_locales_fuera_de_horario();
