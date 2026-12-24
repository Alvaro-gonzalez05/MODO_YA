// node --experimental-strip-types supabase/functions/ruta/giros.test.mjs
import assert from 'node:assert/strict';
import { calle, girosDeGeoapify, girosDeOsrm } from './giros.ts';

assert.equal(calle(['RN40', 'Avenida San Martín (Sur)']), 'Av. San Martín');
assert.equal(calle(['RN40']), 'RN40');
assert.equal(calle([]), null);

const paso = (type, from_index, streets) => ({ from_index, instruction: { type, streets } });
assert.deepEqual(
  girosDeGeoapify([
    paso('StartAtRight', 0),
    paso('Right', 3, ['16 de Noviembre (Sur)']),
    paso('SharpLeft', 6, ['Roca']),
    paso('Straight', 8, ['Roca']),
    paso('DestinationReachedRight', 22),
  ]),
  [
    { indice: 3, tipo: 'derecha', calle: '16 de Noviembre' },
    { indice: 6, tipo: 'cerrada_izquierda', calle: 'Roca' },
    { indice: 22, tipo: 'llegada', calle: null },
  ],
);

const tramo = (type, modifier, name, ...c) => ({ maneuver: { type, modifier }, name, geometry: { coordinates: c } });
assert.deepEqual(
  girosDeOsrm([
    tramo('depart', 'right', 'Zapata', [0, 0], [0, 1], [0, 2]),
    tramo('new name', 'right', 'Otra', [0, 2], [0, 3]),
    tramo('turn', 'left', 'Roca (Oeste)', [0, 3], [1, 3]),
    tramo('continue', 'uturn', 'Roca', [1, 3], [0, 3]),
    tramo('arrive', 'right', '', [0, 3], [0, 3]),
  ]).giros,
  [
    { indice: 3, tipo: 'izquierda', calle: 'Roca' },
    { indice: 4, tipo: 'vuelta', calle: 'Roca' },
    { indice: 5, tipo: 'llegada', calle: null },
  ],
);
console.log('giros: ok');
