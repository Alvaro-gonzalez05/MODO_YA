// Baja las fotos de los reels desde Openverse (Wikimedia Commons y Flickr con
// licencia Creative Commons que permite uso comercial) y arma CREDITOS.md.
//
//   node scripts/fotos.mjs
//
// No se usan fotos de Google ni de Pinterest: ahí casi todo tiene dueño y no
// se puede usar para publicidad. Las CC BY y CC BY-SA piden nombrar al autor:
// por eso cada foto queda con su crédito en public/fotos/CREDITOS.md, que se
// pega en la descripción del posteo que la usa.

import { spawnSync } from "node:child_process";
import { mkdirSync, writeFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
const DESTINO = join(RAIZ, "public", "fotos");

// nombre → id de Openverse
const FOTOS = {
  "pincheira": "9835a6aa-3a98-48bb-8ab3-f6fb490dc387",
  "pincheira-2": "fabc17d4-c39f-4f19-9359-8d200db1c58e",
  "llancanelo": "8deb3ec3-3ecc-405d-b44e-cf3d1fe5b704",
  "llancanelo-panorama": "a084f67e-3825-4adb-8de0-4c94e6247b70",
  "caverna-brujas": "c1fca0d3-9e63-416d-9cdd-809c30830f84",
  "caverna-brujas-vertical": "717af0f6-43aa-49db-8654-dfda8a954941",
  "tormenta": "e709924a-3bde-475b-ae42-c24e1c467b12",
  "payun": "9d4a7557-e458-4ccf-a276-722b29a3d016",
  "volcanes": "09d5bf74-8303-4306-9e53-174e53a42281",
  "cajon-grande": "29213cfa-96d0-4d2b-93bb-408f6406760b",
  "pizza-faina": "dad45f19-6737-4618-8cf5-c21b56d9954b",
  "fugazzetta": "d2037f9c-c7b2-49d8-8727-723083bbcf3d",
  "pizza-horno": "077ec85c-a134-4f01-a8e2-b176c5bf6321",
  "milanesa": "22458fe6-152a-4d2e-9c81-8f341f89aad5",
  "asado": "338c1c59-6147-41b0-bf33-98fdff3d2edf",
  "provoleta": "6e5340eb-55e2-4968-b16d-17af0be54acd",
  "empanadas": "c8e10e37-e450-41e7-9032-3b8d9ffe8b40",
  "empanadas-2": "16122bb2-dfb3-4345-9f35-73a316d18815",
  "hamburguesa": "0060050a-56f1-412a-bcb2-9645f61e57c8",
  "hamburguesa-2": "97cf52be-7a7a-485f-bc99-3dbb8fa160b2",
  "helado": "3f9f578a-5e3f-432a-94f4-13ea2675aaea",
};

mkdirSync(DESTINO, { recursive: true });
const creditos = ["# Créditos de las fotos", "", "Todas con licencia Creative Commons que permite uso comercial. Al usar una en un posteo, poné su línea en la descripción.", ""];

for (const [nombre, id] of Object.entries(FOTOS)) {
  const info = await (await fetch(`https://api.openverse.org/v1/images/${id}/`)).json();
  const archivo = join(DESTINO, `${nombre}.jpg`);
  if (!existsSync(archivo)) {
    const crudo = join(DESTINO, `${nombre}.crudo`);
    // Wikimedia corta con 429 si se pide el original: se pide la miniatura de 1920 y despacio.
    const url = info.url.replace(/(upload\.wikimedia\.org\/wikipedia\/commons)\/(\w\/\w\w)\/([^/]+)$/, "$1/thumb/$2/$3/1920px-$3");
    await new Promise((ok) => setTimeout(ok, 2500));
    const r = await fetch(url, { headers: { "User-Agent": "modoya-videos/1.0 (reels de una app local)" } });
    if (!r.ok) {
      console.log(`✗ ${nombre}: HTTP ${r.status}`);
      continue;
    }
    writeFileSync(crudo, Buffer.from(await r.arrayBuffer()));
    // Lado mayor a 1920: alcanza para un cuadro vertical con zoom, y no engorda el repo.
    spawnSync("ffmpeg", ["-v", "error", "-y", "-i", crudo, "-vf", "scale='min(1920,iw)':-2", "-q:v", "4", archivo]);
    spawnSync(process.platform === "win32" ? "cmd" : "rm", process.platform === "win32" ? ["/c", "del", crudo.replace(/\//g, "\\")] : [crudo]);
  }
  const lic = `CC ${info.license.toUpperCase()} ${info.license_version ?? ""}`.trim();
  creditos.push(`- **${nombre}.jpg** — "${info.title}", de ${info.creator ?? "autor sin nombre"} (${info.source}), ${lic}. ${info.foreign_landing_url}`);
  console.log(`✓ ${nombre}`);
}

writeFileSync(join(DESTINO, "CREDITOS.md"), creditos.join("\n") + "\n");
