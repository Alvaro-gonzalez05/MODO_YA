// Renderiza los reels de MODO YA a out/ y los deja con el audio parejo.
//
//   node scripts/render.mjs            # los tres
//   node scripts/render.mjs Reel01-Que-Pedir
//
// El loudness se normaliza a -14 LUFS, que es lo que piden Instagram y TikTok:
// si se sube más fuerte, la plataforma lo baja igual y además comprime.

import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, unlinkSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
// Los videos terminados salen a D:, no al repo: pesan, y el C: de esta máquina está lleno.
const SALIDA = process.env.MODOYA_VIDEOS_OUT ?? "D:/modoya-videos";

// Sin argumentos, renderiza todos los que estén registrados en src/Root.tsx.
const todos = () => {
  const r = spawnSync("npx", ["remotion", "compositions", "src/index.ts", "--quiet"], { cwd: RAIZ, shell: true, encoding: "utf8" });
  return r.stdout.split(/\s+/).filter((x) => /^Reel\d/.test(x));
};

const correr = (cmd, args, opciones = {}) => {
  const r = spawnSync(cmd, args, { stdio: "inherit", cwd: RAIZ, shell: true, ...opciones });
  if (r.status !== 0) process.exit(r.status ?? 1);
};

mkdirSync(SALIDA, { recursive: true });

const pedidos = process.argv.slice(2);
const lista = pedidos.length ? pedidos : todos();

for (const id of lista) {
  const crudo = join(SALIDA, `${id}-crudo.mp4`);
  const final = join(SALIDA, `${id}.mp4`);

  console.log(`\n▶ ${id}`);
  correr("npx", ["remotion", "render", "src/index.ts", id, crudo, "--concurrency=4"]);

  // Audio a -14 LUFS. El video se copia tal cual: no se vuelve a comprimir.
  correr("ffmpeg", [
    "-v", "error", "-y",
    "-i", `"${crudo}"`,
    "-c:v", "copy",
    "-af", "loudnorm=I=-14:TP=-1.5:LRA=11",
    "-c:a", "aac", "-b:a", "192k",
    `"${final}"`,
  ]);

  if (existsSync(crudo)) unlinkSync(crudo);
  console.log(`✓ ${final}`);
}
