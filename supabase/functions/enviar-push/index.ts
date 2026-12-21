// enviar-push
//
// Empuja al celular las notificaciones que todavia no salieron. La llama el
// cron `empujar-notificaciones` una vez por minuto (ver 0053).
//
// **Firebase entra solo como el cano.** Los datos siguen enteros en Supabase:
// aca se lee que hay que mandar y a quien, y FCM se usa unicamente porque es lo
// unico que despierta un Android con la app cerrada (el sistema operativo
// mantiene una sola conexion para todas las apps, no una por app).
//
// Por que por cron y no al insertar la fila: si el push falla —el celular sin
// senal, el token vencido, Google caido— la fila queda pendiente y se reintenta
// sola en la proxima vuelta. Colgado del insert, un fallo se perderia sin que
// nadie se entere.
//
// El texto sale de `v_notificaciones`, que es la misma vista que lee la app:
// asi el `{nombre}` se reemplaza en un solo lugar y el push dice exactamente lo
// mismo que la campanita.
//
// Un token que FCM rechaza por UNREGISTERED (la persona desinstalo la app o
// limpio los datos) **se borra**. Si no, la tabla se llena de celulares muertos
// y cada vuelta se gastan llamadas en ellos.

import { createClient } from 'npm:@supabase/supabase-js@2';

const CUENTA = Deno.env.get('FCM_SERVICE_ACCOUNT') ?? '';

/** Cuantos envios se procesan por vuelta. El cron pasa cada un minuto. */
const POR_VUELTA = 200;

type Cuenta = { client_email: string; private_key: string; project_id: string };

/** Los canales de Android que crea la app (MainActivity). */
type Canal = 'pedidos' | 'ofertas' | 'estado';

/** Archivos de res/raw, sin la extension. */
const SONIDOS: Record<Canal, string> = {
  pedidos: 'pedido_entrante',
  ofertas: 'oferta_envio',
  estado: 'default',
};

// ---------------------------------------------------------------------------
// Token de Google
// ---------------------------------------------------------------------------
//
// FCM v1 no toma la clave de servicio directamente: hay que firmar un JWT con
// ella y canjearlo por un access token, que dura una hora. Como esta funcion
// corre cada minuto, se guarda en memoria mientras el contenedor siga vivo.

let cacheToken: { valor: string; vence: number } | null = null;

function pemABinario(pem: string): ArrayBuffer {
  const limpio = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, '')
    .replace(/-----END PRIVATE KEY-----/, '')
    .replace(/\s/g, '');
  const bin = atob(limpio);
  const buf = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) buf[i] = bin.charCodeAt(i);
  return buf.buffer;
}

function base64url(datos: string | Uint8Array): string {
  const bin = typeof datos === 'string'
    ? datos
    : String.fromCharCode(...datos);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function accessToken(cuenta: Cuenta): Promise<string> {
  const ahora = Math.floor(Date.now() / 1000);
  // Se renueva un minuto antes de vencer, para no usar uno que expire a mitad
  // de la tanda.
  if (cacheToken && cacheToken.vence > ahora + 60) return cacheToken.valor;

  const cabecera = base64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const cuerpo = base64url(JSON.stringify({
    iss: cuenta.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: ahora,
    exp: ahora + 3600,
  }));

  const clave = await crypto.subtle.importKey(
    'pkcs8',
    pemABinario(cuenta.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const firma = new Uint8Array(await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    clave,
    new TextEncoder().encode(`${cabecera}.${cuerpo}`),
  ));

  const jwt = `${cabecera}.${cuerpo}.${base64url(firma)}`;

  const r = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });
  const j = await r.json();
  if (!r.ok) throw new Error(`Google no dio token: ${JSON.stringify(j)}`);

  cacheToken = { valor: j.access_token, vence: ahora + (j.expires_in ?? 3600) };
  return cacheToken.valor;
}

// ---------------------------------------------------------------------------
// Mandar uno
// ---------------------------------------------------------------------------

/** Devuelve 'ok', 'token_muerto' (hay que borrarlo) o 'error'. */
async function mandar(
  proyecto: string,
  token: string,
  titulo: string,
  cuerpo: string,
  datos: Record<string, string>,
  opciones: { canal?: Canal; segundos?: number } = {},
): Promise<'ok' | 'token_muerto' | 'error'> {
  const canal = opciones.canal ?? 'estado';
  const r = await fetch(
    `https://fcm.googleapis.com/v1/projects/${proyecto}/messages:send`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${await accessToken(JSON.parse(CUENTA))}`,
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title: titulo, body: cuerpo },
          // Los datos viajan aparte del texto: con la app abierta no se muestra
          // la notificacion del sistema y la app decide que hacer con esto.
          data: datos,
          android: {
            priority: 'high',
            // Lo que vence (una oferta de 40 segundos) no se entrega tarde.
            ...(opciones.segundos != null ? { ttl: `${Math.max(0, Math.floor(opciones.segundos))}s` } : {}),
            notification: {
              // El canal decide el sonido desde Android 8. Las apps hasta la
              // 1.17 no lo tienen creado y Android usa el de siempre.
              channel_id: canal,
              // Android 7 o anterior no tiene canales: el sonido va acá.
              sound: SONIDOS[canal],
            },
          },
        },
      }),
    },
  );

  if (r.ok) return 'ok';

  const detalle = await r.text();
  // 404 UNREGISTERED: desinstalo la app o limpio los datos.
  // 400 INVALID_ARGUMENT sobre el token: quedo mal guardado.
  if (r.status === 404 || detalle.includes('UNREGISTERED')) return 'token_muerto';
  console.error(`FCM ${r.status}: ${detalle.slice(0, 300)}`);
  return 'error';
}

// ---------------------------------------------------------------------------
// El seguimiento del pedido (0083)
// ---------------------------------------------------------------------------
//
// A los celulares que saben dibujarlo (`push_tokens.seguimiento`, la app de
// Android con SeguimientoDelPedido.kt) los avisos del pedido del cliente les
// van como **solo datos**: el paso, la hora de llegada y textos cortos. La app
// arma una sola notificación fija y la va actualizando. Un mensaje con texto
// Android lo muestra solo y no la deja dibujarlo; por eso los demás celulares
// siguen recibiendo el aviso común, que es lo único que entienden.

/** Qué paso de la barra es cada aviso del cliente: confirmado, en la cocina,
 *  en camino, entregado. Los que no están acá van como aviso común. */
const PASO_DEL_AVISO: Record<string, { paso: number; fin?: boolean }> = {
  pedido_aceptado: { paso: 0 },
  pedido_en_camino: { paso: 2 },
  pedido_entregado: { paso: 3, fin: true },
  pedido_rechazado: { paso: 0, fin: true },
  pedido_cancelado: { paso: 0, fin: true },
};

/** "21:08", en la hora de Malargüe. */
function hora(d: Date): string {
  return new Intl.DateTimeFormat('es-AR', {
    hour: '2-digit', minute: '2-digit', hour12: false, timeZone: 'America/Argentina/Mendoza',
  }).format(d);
}

type Aviso = { id: string; tipo: string; titulo: string; cuerpo: string; ruta: string | null };

/** Los datos de la notificación fija de cada aviso del pedido, por id de aviso.
 *  Un aviso que no es de seguimiento, o cuyo pedido no se encuentra, no está. */
// deno-lint-ignore no-explicit-any
async function datosDeSeguimiento(db: any, avisos: Aviso[]): Promise<Map<string, Record<string, string>>> {
  const deSeguimiento = avisos.filter((a) => a.tipo in PASO_DEL_AVISO && a.ruta?.startsWith('/cliente/pedidos/'));
  const ids = [...new Set(deSeguimiento.map((a) => a.ruta!.split('/').pop()!))];
  const salida = new Map<string, Record<string, string>>();
  if (!ids.length) return salida;

  const { data: pedidos } = await db
    .from('pedidos')
    .select('id, creado_en, pagado_en, comercios(nombre), envios(minutos_estimados, codigo_entrega, repartidores(nombre))')
    .in('id', ids);
  // deno-lint-ignore no-explicit-any
  const porId = new Map((pedidos ?? []).map((p: any) => [p.id, p]));

  for (const a of deSeguimiento) {
    const pedidoId = a.ruta!.split('/').pop()!;
    // deno-lint-ignore no-explicit-any
    const p: any = porId.get(pedidoId);
    if (!p) continue;
    const { paso, fin } = PASO_DEL_AVISO[a.tipo];
    const local = p.comercios?.nombre ?? '';
    const rider = (p.envios?.repartidores?.nombre ?? '').split(' ')[0] || 'El rider';
    const minutos = p.envios?.minutos_estimados as number | null;
    const desde = new Date(p.pagado_en ?? p.creado_en);
    const llega = minutos == null ? '' : hora(new Date(desde.getTime() + minutos * 60_000));
    const codigo = p.envios?.codigo_entrega as string | null;

    // Textos cortos a propósito: con el celular bloqueado se lee de un vistazo.
    // Lo que no es un paso del camino (rechazado, cancelado) dice lo de siempre.
    const [titulo, texto] = a.tipo === 'pedido_aceptado'
      ? ['Confirmado', local]
      : a.tipo === 'pedido_en_camino'
        ? ['En camino', `${rider} ya lo tiene${codigo ? ` · código ${codigo}` : ''}`]
        : a.tipo === 'pedido_entregado'
          ? ['¡Llegó!', 'Que lo disfrutes']
          : [a.titulo, a.cuerpo];

    salida.set(a.id, {
      seguimiento: '1',
      pedido: pedidoId,
      paso: String(paso),
      fin: fin ? '1' : '0',
      titulo,
      texto,
      llega: a.tipo === 'pedido_entregado' ? `llegó ${hora(new Date())}` : fin ? '' : llega,
    });
  }
  return salida;
}

/** Un mensaje de solo datos: la app lo dibuja. Mismo resultado que [mandar]. */
async function mandarDatos(
  proyecto: string,
  token: string,
  datos: Record<string, string>,
  segundos: number,
): Promise<'ok' | 'token_muerto' | 'error'> {
  const r = await fetch(`https://fcm.googleapis.com/v1/projects/${proyecto}/messages:send`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${await accessToken(JSON.parse(CUENTA))}`,
    },
    body: JSON.stringify({
      message: {
        token,
        data: datos,
        // Alta prioridad: un mensaje de solo datos con prioridad normal Android
        // lo puede demorar hasta que se despierte el celular.
        android: { priority: 'high', ttl: `${Math.max(0, Math.floor(segundos))}s` },
      },
    }),
  });
  if (r.ok) return 'ok';
  const detalle = await r.text();
  if (r.status === 404 || detalle.includes('UNREGISTERED')) return 'token_muerto';
  console.error(`FCM ${r.status}: ${detalle.slice(0, 300)}`);
  return 'error';
}

// ---------------------------------------------------------------------------
// La vuelta
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Los avisos del pedido (0080)
// ---------------------------------------------------------------------------
//
// Salen apenas pasa algo (la base llama con accion "avisos"), y el cron de
// avisos_del_reloj() repite el llamado si alguno quedo sin salir. `tomar_avisos`
// los reparte de a una vuelta: dos llamadas a la vez no mandan el mismo.

// deno-lint-ignore no-explicit-any
async function mandarAvisos(db: any, cuenta: Cuenta) {
  const { data: avisos, error } = await db.rpc('tomar_avisos', { p_cuantos: POR_VUELTA });
  if (error) throw error;
  if (!avisos?.length) return { avisos: 0 };

  const perfiles = [...new Set(avisos.map((a: { perfil_id: string }) => a.perfil_id))];
  let { data: tokens, error: sinColumna } = await db
    .from('push_tokens')
    .select('perfil_id, token, seguimiento')
    .in('perfil_id', perfiles);
  // Sin la migración 0083 la columna no existe: todos van con el aviso común.
  if (sinColumna) {
    ({ data: tokens } = await db.from('push_tokens').select('perfil_id, token').in('perfil_id', perfiles));
  }

  const porPerfil = new Map<string, { token: string; seguimiento: boolean }[]>();
  for (const t of tokens ?? []) {
    porPerfil.set(t.perfil_id, [...(porPerfil.get(t.perfil_id) ?? []), { token: t.token, seguimiento: !!t.seguimiento }]);
  }
  const seguimiento = await datosDeSeguimiento(db, avisos);

  const muertos: string[] = [];
  const listos: string[] = [];
  const reintentar: string[] = [];

  for (const a of avisos) {
    const segundos = (new Date(a.vence_en).getTime() - Date.now()) / 1000;
    const suyos = porPerfil.get(a.perfil_id) ?? [];
    // Sin celular registrado, o ya vencido: no hay nada que mandar.
    if (!suyos.length || segundos <= 0) {
      listos.push(a.id);
      continue;
    }

    let fallo = false;
    let llego = false;
    for (const { token, seguimiento: dibuja } of suyos) {
      const datos = dibuja ? seguimiento.get(a.id) : undefined;
      const r = datos
        ? await mandarDatos(cuenta.project_id, token, datos, segundos)
        : await mandar(cuenta.project_id, token, a.titulo, a.cuerpo, {
          aviso_id: a.id,
          tipo: a.tipo,
          ruta: a.ruta ?? '',
          // Para las versiones hasta la 1.17, que solo entienden `destino`.
          destino: a.destino ?? 'ninguno',
        }, { canal: a.canal, segundos });
      if (r === 'token_muerto') muertos.push(token);
      if (r === 'error') fallo = true;
      if (r === 'ok') llego = true;
    }
    if (llego || !fallo) listos.push(a.id);
    else reintentar.push(a.id);
  }

  if (listos.length) {
    await db.from('avisos').update({ enviado_en: new Date().toISOString() }).in('id', listos);
  }
  // Suelto lo que fallo para que la proxima vuelta del reloj lo vuelva a tomar.
  if (reintentar.length) {
    await db.from('avisos').update({ tomado_en: null }).in('id', reintentar);
  }
  if (muertos.length) {
    await db.from('push_tokens').delete().in('token', muertos);
  }
  return { avisos: listos.length, reintentar: reintentar.length, tokens_borrados: muertos.length };
}

Deno.serve(async (req) => {
  if (!CUENTA) {
    console.error('Falta FCM_SERVICE_ACCOUNT');
    return new Response('sin credenciales', { status: 200 });
  }

  const cuenta: Cuenta = JSON.parse(CUENTA);
  const db = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const pedido = await req.json().catch(() => ({}));
  if (pedido?.accion === 'avisos') return Response.json(await mandarAvisos(db, cuenta));

  // Lo que quedo sin empujar, de las ultimas horas. Una notificacion de
  // anteayer que no salio ya no sirve empujarla.
  const { data: pendientes, error } = await db
    .from('notificacion_envios')
    .select('id, perfil_id')
    .is('push_enviado_en', null)
    .gt('creado_en', new Date(Date.now() - 6 * 3600 * 1000).toISOString())
    .order('creado_en', { ascending: true })
    .limit(POR_VUELTA);

  if (error) throw error;
  if (!pendientes?.length) return Response.json({ empujados: 0 });

  // El texto ya personalizado, de la misma vista que lee la app.
  const { data: textos } = await db
    .from('v_notificaciones')
    .select('envio_id, titulo, cuerpo, destino, destino_id, pedido_id')
    .in('envio_id', pendientes.map((p) => p.id));

  const porEnvio = new Map((textos ?? []).map((t) => [t.envio_id, t]));

  const { data: tokens } = await db
    .from('push_tokens')
    .select('perfil_id, token')
    .in('perfil_id', [...new Set(pendientes.map((p) => p.perfil_id))]);

  const porPerfil = new Map<string, string[]>();
  for (const t of tokens ?? []) {
    porPerfil.set(t.perfil_id, [...(porPerfil.get(t.perfil_id) ?? []), t.token]);
  }

  const muertos: string[] = [];
  const empujados: string[] = [];

  for (const p of pendientes) {
    const texto = porEnvio.get(p.id);
    // Sin texto (un borrador, o se borro la notificacion) no hay nada que
    // mandar; se marca igual para no volver a mirarlo cada minuto.
    if (!texto) {
      empujados.push(p.id);
      continue;
    }

    const suyos = porPerfil.get(p.perfil_id) ?? [];
    // Sin celular registrado tampoco hay nada que hacer: lo va a ver en la
    // campanita cuando abra la app.
    if (!suyos.length) {
      empujados.push(p.id);
      continue;
    }

    // Si con algun celular fallo por algo pasajero (Google caido, sin red) y no
    // llego a ninguno, la fila queda pendiente y se reintenta en la proxima
    // vuelta: marcarla igual la perderia, que es justo lo que el cron evita.
    let reintentar = false;
    let llego = false;
    for (const token of suyos) {
      const r = await mandar(cuenta.project_id, token, texto.titulo, texto.cuerpo, {
        envio_id: p.id,
        destino: texto.destino ?? 'ninguno',
        destino_id: texto.destino_id ?? '',
        pedido_id: texto.pedido_id ?? '',
      });
      if (r === 'token_muerto') muertos.push(token);
      if (r === 'error') reintentar = true;
      if (r === 'ok') llego = true;
    }
    if (llego || !reintentar) empujados.push(p.id);
  }

  if (empujados.length) {
    await db
      .from('notificacion_envios')
      .update({ push_enviado_en: new Date().toISOString() })
      .in('id', empujados);
  }

  if (muertos.length) {
    await db.from('push_tokens').delete().in('token', muertos);
  }

  return Response.json({ empujados: empujados.length, tokens_borrados: muertos.length });
});
