-- El local se abre a mano y se cierra solo (0082).
--
-- Lo que tiene que pasar:
--   * el horario se calcula igual que antes, turnos que cruzan la medianoche
--     incluidos;
--   * abierto sigue siendo interruptor Y horario: prendido fuera de horario no
--     figura abierto, y apagado en horario tampoco;
--   * el cierre automático apaga al que quedó fuera de horario y deja al que
--     está en su turno;
--   * el trigger de apertura y el cron están puestos.
--
-- El control "no se abre fuera de horario" no se puede ejercitar desde acá:
-- `postgres` no pasa por él (ver 0082). Se prueba que el trigger exista.

create temporary table _r (paso text, resultado text);

do $$
declare
  u_a uuid := gen_random_uuid(); u_b uuid := gen_random_uuid();
  ciudad uuid; a uuid; b uuid;
  pto constant extensions.geography := extensions.ST_SetSRID(extensions.ST_MakePoint(-69.5846, -35.4757), 4326)::extensions.geography;
  -- Un lunes (dow 1) a distintas horas.
  lun_21 constant timestamp := '2026-12-07 21:00';
  lun_02 constant timestamp := '2026-12-07 02:00';
  mar_01 constant timestamp := '2026-12-08 01:00';
  mar_03 constant timestamp := '2026-12-08 03:00';
begin
  select id into ciudad from public.ciudades where nombre = 'Malargue';

  insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                          raw_app_meta_data, email_confirmed_at, created_at, updated_at)
  values
    (u_a,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','abrir-a@test.local','x','{"rol":"comercio"}',now(),now(),now()),
    (u_b,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','abrir-b@test.local','x','{"rol":"comercio"}',now(),now(),now());

  insert into public.comercios (perfil_id, ciudad_id, nombre, rubro, telefono, calle, ubicacion, estado_aprobacion, acepta_pedidos)
  values (u_a, ciudad, 'Abrir A', 'Pizzeria', '2604555001', 'Roca 100', pto, 'aprobado', true) returning id into a;
  insert into public.comercios (perfil_id, ciudad_id, nombre, rubro, telefono, calle, ubicacion, estado_aprobacion, acepta_pedidos)
  values (u_b, ciudad, 'Abrir B', 'Pizzeria', '2604555002', 'Roca 200', pto, 'aprobado', true) returning id into b;

  -- A: lunes de 20 a 2 de la mañana (cruza la medianoche).
  insert into public.horarios_comercio (comercio_id, dia, abre, cierra) values (a, 1, '20:00', '02:00');

  insert into _r values ('01 lunes 21hs está en horario',
    case when public.en_horario_en(a, lun_21) then 'OK' else 'MAL' end);
  insert into _r values ('02 martes 1hs sigue en el turno del lunes',
    case when public.en_horario_en(a, mar_01) then 'OK' else 'MAL' end);
  insert into _r values ('03 martes 3hs ya cerró',
    case when not public.en_horario_en(a, mar_03) then 'OK' else 'MAL' end);
  insert into _r values ('04 lunes 2hs no es del turno del domingo',
    case when not public.en_horario_en(a, lun_02) then 'OK' else 'MAL' end);

  insert into _r values ('05 prendido y en horario: abierto',
    case when public.comercio_abierto_en(a, lun_21) then 'OK' else 'MAL' end);
  insert into _r values ('06 prendido y fuera de horario: cerrado',
    case when not public.comercio_abierto_en(a, mar_03) then 'OK' else 'MAL' end);
  update public.comercios set acepta_pedidos = false where id = a;
  insert into _r values ('07 apagado y en horario: cerrado',
    case when not public.comercio_abierto_en(a, lun_21) then 'OK' else 'MAL' end);

  -- ---- Cierre automático -------------------------------------------------------
  -- A queda prendido sin ningún turno ahora; B, prendido con un turno de cada
  -- día de 12 a 11:59 del siguiente, que cubre todo salvo ese minuto.
  update public.comercios set acepta_pedidos = true where id = a;
  delete from public.horarios_comercio where comercio_id = a;
  insert into public.horarios_comercio (comercio_id, dia, abre, cierra)
  select b, d, '12:00', '11:59' from generate_series(0, 6) d;

  perform public.cerrar_locales_fuera_de_horario();

  insert into _r values ('08 fuera de horario se cierra solo',
    case when not (select acepta_pedidos from public.comercios where id = a) then 'OK' else 'MAL' end);
  insert into _r values ('09 en su turno sigue abierto',
    case when (select acepta_pedidos from public.comercios where id = b)
              or (now() at time zone 'America/Argentina/Mendoza')::time between '11:59' and '12:00'
         then 'OK' else 'MAL' end);

  insert into _r values ('10 la vista dice si está en horario',
    case when (select en_horario from public.v_comercios where id = b)
              and not (select en_horario from public.v_comercios where id = a)
              or (now() at time zone 'America/Argentina/Mendoza')::time between '11:59' and '12:00'
         then 'OK' else 'MAL' end);

  insert into _r values ('11 el trigger de apertura está puesto',
    case when exists (select 1 from pg_trigger where tgname = 'comercios_controlar_apertura')
         then 'OK' else 'MAL' end);
  insert into _r values ('12 el cierre corre cada minuto',
    case when exists (select 1 from cron.job where jobname = 'cerrar-locales-fuera-de-horario' and schedule = '* * * * *')
         then 'OK' else 'MAL' end);

  -- ---- Limpieza -------------------------------------------------------------------
  delete from public.horarios_comercio where comercio_id in (a, b);
  delete from public.comercios where id in (a, b);
  delete from auth.users where id in (u_a, u_b);
end $$;

select * from _r order by paso;
