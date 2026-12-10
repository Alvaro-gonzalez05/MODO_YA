// Arma el mapa de Malargüe que usan los reels a partir de OpenStreetMap.
//
//   curl -o D:/cache/osm/osm.xml "https://api.openstreetmap.org/api/0.6/map?bbox=-69.600,-35.485,-69.570,-35.462"
//   node scripts/mapa_osm.mjs D:/cache/osm/osm.xml
//
// Escribe src/mapa/malargue.json: las calles proyectadas a un cuadro de
// 1000×1000 y los recorridos de la moto calculados por las calles de verdad
// (camino más corto), no en línea recta. Datos © OpenStreetMap (ODbL): el
// crédito va en el cierre de cada video que muestra el mapa.

import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
const xml = readFileSync(process.argv[2] ?? "D:/cache/osm/osm.xml", "utf8");

const bounds = xml.match(/<bounds minlat="([-\d.]+)" minlon="([-\d.]+)" maxlat="([-\d.]+)" maxlon="([-\d.]+)"/);
const [minlat, minlon, maxlat, maxlon] = bounds.slice(1).map(Number);
const kx = Math.cos(((minlat + maxlat) / 2) * (Math.PI / 180));
const ancho = (maxlon - minlon) * kx;
const alto = maxlat - minlat;
const escala = 1000 / Math.max(ancho, alto);
// Proyección plana con corrección por latitud: a esta escala (3 km) no se nota la curvatura.
const xy = (lat, lon) => [+((lon - minlon) * kx * escala).toFixed(1), +((maxlat - lat) * escala).toFixed(1)];
const W = +(ancho * escala).toFixed(1);
const H = +(alto * escala).toFixed(1);

const nodos = new Map();
for (const m of xml.matchAll(/<node id="(\d+)"[^>]*?lat="([-\d.]+)" lon="([-\d.]+)"/g)) nodos.set(m[1], [+m[2], +m[3]]);

const TIPOS = { trunk: 3, primary: 3, secondary: 2, tertiary: 2, residential: 1, unclassified: 1, living_street: 1 };
const calles = [];
const vecinos = new Map();
const unir = (a, b) => {
  const [la, lo] = nodos.get(a);
  const [lb, lob] = nodos.get(b);
  const d = Math.hypot((la - lb) * escala, (lo - lob) * kx * escala);
  if (!vecinos.has(a)) vecinos.set(a, []);
  if (!vecinos.has(b)) vecinos.set(b, []);
  vecinos.get(a).push([b, d]);
  vecinos.get(b).push([a, d]);
};

for (const m of xml.matchAll(/<way id="\d+"[^>]*>([\s\S]*?)<\/way>/g)) {
  const cuerpo = m[1];
  const tipo = cuerpo.match(/<tag k="highway" v="([^"]+)"/)?.[1];
  if (!tipo || !(tipo in TIPOS)) continue;
  const refs = [...cuerpo.matchAll(/<nd ref="(\d+)"/g)].map((x) => x[1]).filter((r) => nodos.has(r));
  if (refs.length < 2) continue;
  const nombre = cuerpo.match(/<tag k="name" v="([^"]+)"/)?.[1];
  calles.push({ n: TIPOS[tipo], nombre, p: refs.map((r) => xy(...nodos.get(r))) });
  for (let i = 1; i < refs.length; i++) unir(refs[i - 1], refs[i]);
}

/** El nodo de calle más cercano a un punto dado en el cuadro (0..1). */
const cercano = ([fx, fy]) => {
  let mejor = null;
  let dm = Infinity;
  for (const id of vecinos.keys()) {
    const [x, y] = xy(...nodos.get(id));
    const d = Math.hypot(x - fx * W, y - fy * H);
    if (d < dm) [dm, mejor] = [d, id];
  }
  return mejor;
};

/** Dijkstra simple: el grafo tiene unos miles de nodos, no hace falta un heap. */
const camino = (a, b) => {
  const dist = new Map([[a, 0]]);
  const prev = new Map();
  const abiertos = new Set([a]);
  while (abiertos.size) {
    let u = null;
    for (const n of abiertos) if (u === null || dist.get(n) < dist.get(u)) u = n;
    abiertos.delete(u);
    if (u === b) break;
    for (const [v, d] of vecinos.get(u)) {
      const nd = dist.get(u) + d;
      if (nd < (dist.get(v) ?? Infinity)) {
        dist.set(v, nd);
        prev.set(v, u);
        abiertos.add(v);
      }
    }
  }
  if (!prev.has(b)) throw new Error("No hay camino entre esos puntos");
  const ids = [b];
  while (ids[0] !== a) ids.unshift(prev.get(ids[0]));
  return ids.map((id) => xy(...nodos.get(id)));
};

// Los recorridos, en fracciones del cuadro (0..1). Cada uno con varias paradas:
// el camino se calcula tramo por tramo y se encadena.
const RECORRIDOS = {
  // del centro a una casa del noroeste: el de "seguilo en vivo"
  centro: [[0.5, 0.52], [0.22, 0.2]],
  // cruza la ciudad en diagonal: el viaje largo que hacés vos a pie
  largo: [[0.84, 0.86], [0.16, 0.14]],
  // mandado con tres paradas: farmacia, kiosco, casa
  mandado: [[0.62, 0.3], [0.45, 0.6], [0.75, 0.7], [0.3, 0.82]],
  // corto y rápido, para los cortes de 1 segundo
  corto: [[0.4, 0.45], [0.62, 0.62]],
};

const recorridos = {};
for (const [id, paradas] of Object.entries(RECORRIDOS)) {
  const nodosParada = paradas.map(cercano);
  const puntos = [];
  const marcas = [];
  for (let i = 1; i < nodosParada.length; i++) {
    const tramo = camino(nodosParada[i - 1], nodosParada[i]);
    if (i === 1) marcas.push(0);
    puntos.push(...(i === 1 ? tramo : tramo.slice(1)));
    marcas.push(puntos.length - 1);
  }
  recorridos[id] = { p: puntos, paradas: marcas };
}

const salida = join(RAIZ, "src", "mapa", "malargue.json");
mkdirSync(dirname(salida), { recursive: true });
writeFileSync(salida, JSON.stringify({ W, H, calles, recorridos }));
console.log(`${calles.length} calles, ${Object.keys(recorridos).length} recorridos → ${salida} (${W}×${H})`);
