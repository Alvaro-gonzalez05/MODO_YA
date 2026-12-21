-- 0083 - El seguimiento del pedido en la pantalla bloqueada
--
-- La app de Android desde la versión con SeguimientoDelPedido.kt sabe dibujar
-- una notificación fija con la barra y la motito, que se actualiza en cada
-- paso del pedido en vez de apilar un aviso por cada uno. Para eso enviar-push
-- le tiene que mandar los pasos como datos, sin texto, porque un mensaje con
-- texto Android lo muestra solo y no deja dibujarlo.
--
-- Pero un celular con la versión anterior, si recibe solo datos, no muestra
-- nada. Por eso cada celular dice si sabe hacerlo, y se guarda acá: los que no
-- lo dicen siguen recibiendo los avisos comunes de siempre.
--
-- Hay que aplicarla ANTES de publicar la versión de la app que manda
-- p_seguimiento. Si se publica antes igual anda: la app ve el error y se
-- registra sin el parámetro (MyPush._guardar), así que recibe los avisos
-- comunes hasta que la migración esté.

alter table public.push_tokens
  add column seguimiento boolean not null default false;

comment on column public.push_tokens.seguimiento is
  'El celular dibuja él mismo el seguimiento del pedido (Android, desde la app con SeguimientoDelPedido.kt). Si es false se le mandan los avisos comunes.';

-- Cambia la firma: hay que borrar la vieja antes de crear la nueva, si no
-- quedan las dos y la llamada con dos parámetros sería ambigua.
drop function if exists public.guardar_push_token(text, text);

create function public.guardar_push_token(
  p_token       text,
  p_plataforma  text default 'android',
  p_seguimiento boolean default false
)
returns void
language sql security definer set search_path = public
as $$
  insert into public.push_tokens (perfil_id, token, plataforma, seguimiento)
  values (auth.uid(), p_token, p_plataforma, p_seguimiento)
  on conflict (token) do update
    set perfil_id = excluded.perfil_id,
        plataforma = excluded.plataforma,
        -- Si el mismo celular vuelve con la versión vieja (la reinstalaron
        -- desde un APK anterior), deja de saber dibujarlo: se pisa siempre.
        seguimiento = excluded.seguimiento,
        actualizado_en = now();
$$;

revoke execute on function public.guardar_push_token(text, text, boolean) from public, anon;
grant execute on function public.guardar_push_token(text, text, boolean) to authenticated;
