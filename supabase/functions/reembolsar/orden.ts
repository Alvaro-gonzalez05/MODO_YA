// Las cuentas sobre una orden de Mercado Pago, sin red: se prueban solas
// (`orden.test.mjs`), porque acá un error es plata devuelta de más.

type Orden = {
  transactions?: {
    payments?: { id?: string }[];
    refunds?: { id?: string; amount?: string | number; status?: string }[];
  };
};

/** Cuánto volvió ya, según Mercado Pago, y el id de la última devolución. */
export function loDevuelto(orden: Orden): { total: number; ultimo: string | null } {
  // Una rechazada no movió plata. El resto cuenta, también la que está en
  // curso: pedirla de nuevo sería devolver dos veces.
  const buenas = (orden?.transactions?.refunds ?? []).filter(
    (r) => !['failed', 'rejected', 'canceled', 'cancelled'].includes(String(r.status ?? '')),
  );
  return {
    total: buenas.reduce((s, r) => s + Number(r.amount ?? 0), 0),
    ultimo: buenas.length ? String(buenas[buenas.length - 1].id ?? '') || null : null,
  };
}

/** Si esta devolución ya se hizo y solo faltaba enterarse. */
export function yaSalio(orden: Orden, monto: number, yaDevuelto: number): boolean {
  return loDevuelto(orden).total >= yaDevuelto + monto;
}

/**
 * El cuerpo del pedido: siempre con el importe, también cuando es todo. Sin
 * importe Mercado Pago devuelve "lo que quede", y si la cuenta de acá estuviera
 * mal no habría nada que lo frenara.
 */
export function cuerpoDeDevolucion(orden: Orden, monto: number): string {
  const id = orden?.transactions?.payments?.[0]?.id;
  if (!id) throw new Error('La orden no tiene un pago para devolver');
  return JSON.stringify({ transactions: [{ id, amount: monto.toFixed(2) }] });
}
