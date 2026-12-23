// node --experimental-strip-types supabase/functions/reembolsar/orden.test.mjs
import assert from 'node:assert/strict';
import { cuerpoDeDevolucion, loDevuelto, yaSalio } from './orden.ts';

const orden = (...refunds) => ({ transactions: { payments: [{ id: 'PAY01' }], refunds } });
const r = (id, amount, status = 'processed') => ({ id, amount, status });

assert.deepEqual(loDevuelto(orden()), { total: 0, ultimo: null });
assert.deepEqual(loDevuelto({}), { total: 0, ultimo: null });
assert.deepEqual(loDevuelto(orden(r('A', '100.00'), r('B', '50.00'))), { total: 150, ultimo: 'B' });
// La que falló no cuenta; la que está en curso sí.
assert.equal(loDevuelto(orden(r('A', '100.00', 'failed'), r('B', '50.00', 'processing'))).total, 50);

// Primera devolución de 50: todavía no salió, y después sí.
assert.equal(yaSalio(orden(), 50, 0), false);
assert.equal(yaSalio(orden(r('A', '50.00')), 50, 0), true);
// La segunda de 50 no se confunde con la primera.
assert.equal(yaSalio(orden(r('A', '50.00')), 50, 50), false);
assert.equal(yaSalio(orden(r('A', '50.00'), r('B', '50.00')), 50, 50), true);

assert.equal(cuerpoDeDevolucion(orden(), 1800), '{"transactions":[{"id":"PAY01","amount":"1800.00"}]}');
assert.throws(() => cuerpoDeDevolucion({}, 10));
console.log('orden: OK');
