// Renderiza todo lo de MODO YA (reels, portadas, posts, carruseles y la vista
// del perfil) a D:\modoya-videos, ordenado por carpeta.
//
//   node scripts/render.mjs                    # todo
//   node scripts/render.mjs Reel01-Que-Pedir   # uno o varios, por id
//
// Pensado para dejarlo corriendo solo: si una pieza falla, se anota en
// render.log y sigue con la siguiente. Al final el log dice qué salió y qué no.
//
// El audio de los reels se normaliza a -14 LUFS, que es lo que piden Instagram
// y TikTok: si se sube más fuerte, la plataforma lo baja igual y además comprime.

import { spawnSync } from "node:child_process";
import { appendFileSync, existsSync, mkdirSync, unlinkSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
// Todo a D:, no al repo: pesa, y el C: de esta máquina está lleno.
const SALIDA = process.env.MODOYA_VIDEOS_OUT ?? "D:/modoya-videos";
const BUNDLE = join(SALIDA, "bundle");
const LOG = join(SALIDA, "render.log");
// Remotion guarda los cuadros en la carpeta temporal mientras renderiza: en C: no entran.
const TEMP = "D:/cache/tmp";
const env = { ...process.env, TEMP, TMP: TEMP };

mkdirSync(TEMP, { recursive: true });
mkdirSync(SALIDA, { recursive: true });

const correr = (cmd, args) => spawnSync(cmd, args, { stdio: "inherit", cwd: RAIZ, shell: true, env }).status === 0;
const anotar = (linea) => {
  console.log(linea);
  appendFileSync(LOG, `${new Date().toLocaleString("es-AR")}  ${linea}\n`);
};

/** A qué carpeta va cada pieza, según su id. */
const destino = (id) => {
  // Lanzamiento: una carpeta por día, con el reel, las historias y el post o carrusel.
  // Los "LanzMas-" son reels sin día fijo: van a lanzamiento/mas-reels.
  const l = id.match(/^Lanz(\d\d|Mas)-(.+)$/);
  if (l) {
    const dir = join("lanzamiento", l[1] === "Mas" ? "mas-reels" : `dia-${l[1]}`);
    return l[2].startsWith("Reel") ? { dir, archivo: `${l[2]}.mp4`, video: true } : { dir, archivo: `${l[2]}.png` };
  }
  if (/^Reel\d/.test(id)) return { dir: "reels", archivo: `${id}.mp4`, video: true };
  if (id.startsWith("Portada-")) return { dir: "portadas", archivo: `${id.slice(8)}.png` };
  const c = id.match(/^(Carrusel-.+)-(\d+)$/);
  if (c) return { dir: join("carruseles", c[1]), archivo: `${c[2]}.png` };
  if (id.startsWith("Post-")) return { dir: "posts", archivo: `${id}.png` };
  return { dir: "perfil", archivo: `${id}.png` };
};

writeFileSync(LOG, "");
anotar("Armando el bundle…");
if (!correr("npx", ["remotion", "bundle", "src/index.ts", "--out-dir", BUNDLE, "--log=error"])) {
  anotar("✗ No se pudo armar el bundle");
  process.exit(1);
}

const todos = () => {
  const r = spawnSync("npx", ["remotion", "compositions", BUNDLE, "--quiet"], { cwd: RAIZ, shell: true, encoding: "utf8", env });
  return r.stdout.split(/\s+/).filter((x) => /^[A-Z][\w-]+$/.test(x));
};
const pedidos = process.argv.slice(2);
// Primero las imágenes (son rápidas) y después los reels.
const lista = (pedidos.length ? pedidos : todos()).sort((a, b) => Number(/^Reel/.test(a)) - Number(/^Reel/.test(b)) || a.localeCompare(b));

let bien = 0;
const mal = [];
for (const id of lista) {
  const d = destino(id);
  mkdirSync(join(SALIDA, d.dir), { recursive: true });
  const final = join(SALIDA, d.dir, d.archivo);
  let ok;
  if (d.video) {
    anotar(`▶ ${id}`);
    const crudo = join(SALIDA, d.dir, `${id}-crudo.mp4`);
    ok =
      correr("npx", ["remotion", "render", BUNDLE, id, `"${crudo}"`, "--concurrency=4", "--log=error"]) &&
      // Audio a -14 LUFS. El video se copia tal cual: no se vuelve a comprimir.
      correr("ffmpeg", ["-v", "error", "-y", "-i", `"${crudo}"`, "-c:v", "copy", "-af", "loudnorm=I=-14:TP=-1.5:LRA=11", "-c:a", "aac", "-b:a", "192k", `"${final}"`]);
    if (existsSync(crudo)) unlinkSync(crudo);
  } else {
    ok = correr("npx", ["remotion", "still", BUNDLE, id, `"${final}"`, "--log=error"]);
  }
  if (ok) bien++;
  else mal.push(id);
  anotar(`${ok ? "✓" : "✗"} ${id} → ${final}`);
}

anotar(`Listo: ${bien} bien, ${mal.length} con error${mal.length ? `: ${mal.join(", ")}` : ""}.`);
