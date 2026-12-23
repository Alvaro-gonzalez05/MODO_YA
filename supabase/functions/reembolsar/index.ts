// reembolsar
//
// Devuelve la plata que la base dejó anotada para devolver. Son dos colas:
//
//   * `reembolsos_pendientes` (0060): la **total** de un pedido que el local
//     rechazó o que se canceló. Sale sola, sin que nadie lo decida.
//   * `tomar_devoluciones` (0085): la que decidió la administración desde un
//     reclamo, **de una parte o de todo**.
//
// La disparan el cron `reembolsar-pedidos` y el botón "Devolver" del panel. No
// la llama la app: el importe y a quién se le devuelve salen de la base, así
// que nadie puede pedir una devolución que la administración no haya decidido.
//
// Por qué va por cola y no colgado del botón: si Mercado Pago no contesta, la
// decisión igual tiene que quedar registrada y reintentarse sola.
//
// Antes de pedir, **siempre se mira la orden**: Mercado Pago contesta error si
// se repite una clave de idempotencia (no devuelve la respuesta anterior), así
// que si se cortó la conexión después de que devolviera, la única forma de
// saberlo es preguntar cuánto volvió ya. Sin eso, un reintento con clave nueva
// devolvía dos veces, y con la misma quedaba fallando para siempre.

import { createClient } from 'npm:@supabase/supabase-js@2';
import { cuerpoDeDevolucion, loDevuelto, yaSalio } from './orden.ts';

const MP = 'https://api.mercadopago.com';
const MP_TOKEN = Deno.env.get('MP_ACCESS_TOKEN') ?? '';

function responder(cuerpo: unknown, status = 200) {
  return new Response(JSON.stringify(cuerpo), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

async function mercadoPago(ruta: string, opciones: RequestInit = {}) {
  const resp = await fetch(`${MP}${ruta}`, {
    ...opciones,
    headers: { Authorization: `Bearer ${MP_TOKEN}`, 'Content-Type': 'application/json', ...opciones.headers },
    signal: AbortSignal.timeout(20000),
  });
  const cuerpo = await resp.json().catch(() => ({}));
  if (!resp.ok) {
    console.error('mercado pago', ruta, resp.status, JSON.stringify(cuerpo));
    throw new Error(cuerpo?.errors?.[0]?.message ?? cuerpo?.message ?? `Mercado Pago respondió ${resp.status}`);
  }
  return cuerpo;
}

/**
 * Devuelve `monto` y dice con qué id quedó.
 *
 * `yaDevuelto` es lo que la base sabe que volvió antes de esta: si la orden
 * dice que volvió eso más `monto`, esta ya se hizo y solo faltaba enterarse.
 */
async function devolver(orden: string | null, monto: number, yaDevuelto: number, clave: string): Promise<string> {
  // Un pago simulado (sin credenciales, o de una app vieja sin clave pública)
  // no tiene nada que devolver en Mercado Pago: se cierra acá para que no quede
  // reintentándose para siempre.
  if (!MP_TOKEN || !orden || orden.startsWith('simulado')) return `simulado-refund-${crypto.randomUUID()}`;

  const actual = await mercadoPago(`/v1/orders/${orden}`);
  if (yaSalio(actual, monto, yaDevuelto)) return loDevuelto(actual).ultimo ?? orden;

  const hecho = await mercadoPago(`/v1/orders/${orden}/refund`, {
    method: 'POST',
    headers: { 'X-Idempotency-Key': clave },
    body: cuerpoDeDevolucion(actual, monto),
  });
  return loDevuelto(hecho).ultimo ?? String(hecho?.id ?? orden);
}

Deno.serve(async (req) => {
  const servicioKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  const jwt = req.headers.get('Authorization')?.replace('Bearer ', '') ?? '';
  if (jwt !== servicioKey) return responder({ error: 'No autorizado.' }, 401);

  const servicio = createClient(Deno.env.get('SUPABASE_URL')!, servicioKey);
  let devueltos = 0;
  let fallidos = 0;

  // ---- Lo que decidió la administración -------------------------------------
  const { data: pedidas, error: e1 } = await servicio.rpc('tomar_devoluciones');
  if (e1) console.error('tomar_devoluciones', e1);

  for (const d of (pedidas ?? [])) {
    try {
      // La clave cambia en cada intento porque la anterior ya quedó usada; lo
      // que impide devolver dos veces es haber mirado la orden primero.
      const id = await devolver(d.mp_order_id, d.monto, d.ya_devuelto, `devolucion-${d.id}-${d.intentos}`);
      const { error } = await servicio.rpc('confirmar_devolucion', { p_devolucion: d.id, p_mp_refund: id });
      if (error) throw new Error(error.message);
      devueltos++;
      console.log(`devuelto ${d.codigo}: $${d.monto}`);
    } catch (e) {
      fallidos++;
      const texto = e instanceof Error ? e.message : String(e);
      console.error('devolver', d.codigo, texto);
      await servicio.rpc('anotar_error_de_devolucion', { p_devolucion: d.id, p_error: texto });
    }
  }

  // ---- Las totales, de lo rechazado o cancelado -----------------------------
  const { data: pendientes, error: e2 } = await servicio.rpc('reembolsos_pendientes');
  if (e2) {
    console.error('reembolsos_pendientes', e2);
    return responder({ error: 'No se pudo leer qué devolver.', devueltos, fallidos }, 500);
  }

  for (const r of (pendientes ?? [])) {
    try {
      const { data: pago } = await servicio.from('pagos').select('monto').eq('id', r.pago_id).single();
      const yaDevuelto = Math.max(0, Number(pago?.monto ?? r.monto) - r.monto);
      // Una sola clave por hora: dos vueltas seguidas chocan entre sí en vez de
      // pedir dos veces, y si la de recién falló, la próxima hora prueba otra.
      const hora = new Date().toISOString().slice(0, 13);
      const id = await devolver(r.mp_order_id, r.monto, yaDevuelto, `refund-${r.pago_id}-${hora}`);
      const { error } = await servicio.rpc('confirmar_reembolso', {
        p_pago: r.pago_id,
        p_mp_refund: id,
        p_monto: r.monto,
      });
      if (error) throw new Error(error.message);
      devueltos++;
      console.log(`reembolsado ${r.codigo}: $${r.monto}`);
    } catch (e) {
      fallidos++;
      const texto = e instanceof Error ? e.message : String(e);
      console.error('reembolsar', r.codigo, texto);
      await servicio.rpc('anotar_error_de_reembolso', { p_pago: r.pago_id, p_error: texto });
    }
  }

  return responder({ devueltos, fallidos });
});
