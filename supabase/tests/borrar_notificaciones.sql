-- Cada uno borra sus notificaciones (0087): desaparecen de su campanita, no de
-- la de los demás, y la fila queda para que el reloj no insista.
--
-- Los envíos se insertan a mano para las cuentas de prueba: mandarlos por
-- segmento le llegaría a los clientes de verdad.

create temporary table _r (paso text, resultado text);

do $$
declare
  u_adm uuid := gen_random_uuid();
  u_a uuid := gen_random_uuid();
  u_b uuid := gen_random_uuid();
  noti uuid; e1 uuid; e2 uuid; a1 uuid; n integer; m integer;
begin
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                          raw_app_meta_data, raw_user_meta_data, email_confirmed_at, created_at, updated_at)
  values
    (u_adm,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','borr-adm@test.local','x','{"rol":"admin"}','{}',now(),now(),now()),
    (u_a,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','borr-a@test.local','x','{"provider":"email"}','{}',now(),now(),now()),
    (u_b,'00000000-0000-0000-0000-000000000000','authenticated','authenticated','borr-b@test.local','x','{"provider":"email"}','{}',now(),now(),now());

  insert into public.notificaciones (titulo, cuerpo, estado, creado_por)
  values ('Prueba', 'Prueba', 'enviada', u_adm) returning id into noti;
  insert into public.notificacion_envios (notificacion_id, perfil_id) values (noti, u_a) returning id into e1;
  insert into public.notificacion_envios (notificacion_id, perfil_id) values (noti, u_b) returning id into e2;
  insert into public.avisos (perfil_id, tipo, titulo, cuerpo, enviado_en)
  values (u_adm, 'prueba', 'Uno', 'x', now()) returning id into a1;
  insert into public.avisos (perfil_id, tipo, titulo, cuerpo, enviado_en) values (u_adm, 'prueba', 'Dos', 'x', now());

  perform set_config('request.jwt.claims', json_build_object('sub', u_a)::text, true);
  set local role authenticated;
  perform public.borrar_mis_notificaciones(e2);
  reset role;
  select count(*) into n from public.notificacion_envios where id = e2 and borrada_en is null;
  insert into _r values ('1 NO se borra la de otro', case when n = 1 then 'OK' else 'VULNERABLE' end);

  set local role authenticated;
  perform public.borrar_mis_notificaciones(e1);
  select count(*) into n from public.v_notificaciones;
  reset role;
  select count(*) into m from public.notificacion_envios where id = e1;
  insert into _r values ('2 la propia desaparece y la fila queda',
    case when n = 0 and m = 1 then 'OK' else format('MAL  ve %s, filas %s', n, m) end);

  perform set_config('request.jwt.claims', json_build_object('sub', u_b)::text, true);
  set local role authenticated;
  select count(*) into n from public.v_notificaciones;
  perform public.borrar_mis_notificaciones();
  select count(*) into m from public.v_notificaciones;
  reset role;
  insert into _r values ('3 el otro la sigue viendo hasta que borra todas',
    case when n = 1 and m = 0 then 'OK' else format('MAL  %s y %s', n, m) end);

  -- Un cliente no toca los avisos del panel.
  set local role authenticated;
  perform public.borrar_mis_avisos();
  reset role;
  select count(*) into n from public.avisos where perfil_id = u_adm and borrado_en is null;
  insert into _r values ('4 NO un cliente borra los avisos del panel', case when n = 2 then 'OK' else 'VULNERABLE' end);

  perform set_config('request.jwt.claims', json_build_object('sub', u_adm)::text, true);
  set local role authenticated;
  perform public.borrar_mis_avisos(a1);
  select count(*) into n from public.avisos;
  perform public.borrar_mis_avisos();
  select count(*) into m from public.avisos;
  reset role;
  insert into _r values ('5 la administracion borra uno o todos',
    case when n = 1 and m = 0 then 'OK' else format('MAL  %s y %s', n, m) end);

  insert into _r values ('6 NO sin sesion',
    case when not has_function_privilege('anon', 'public.borrar_mis_notificaciones(uuid)', 'execute')
          and not has_function_privilege('anon', 'public.borrar_mis_avisos(uuid)', 'execute')
         then 'OK' else 'VULNERABLE' end);

  delete from public.notificaciones where id = noti;
  delete from auth.users where id in (u_adm, u_a, u_b);
end $$;

select paso, resultado from _r order by paso;
