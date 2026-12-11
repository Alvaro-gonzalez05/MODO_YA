// Genera con IA (OpenRouter → Gemini) las imágenes que no hay en los bancos
// libres: comida "de publicidad" sobre negro y escenas de invierno en un pueblo
// andino. La clave sale de marketing/videos/.env (OPENROUTER_API_KEY).
//
//   node scripts/imagenes_ia.mjs            # las que falten
//   node scripts/imagenes_ia.mjs pizza      # solo esa (la pisa)
//
// Las de comida van sobre negro puro a propósito: los reels son negros, y así
// el plato "flota" sin recortarlo.

import { readFileSync, writeFileSync, existsSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
const DESTINO = join(RAIZ, "public", "ia");
const MODELO = "google/gemini-nano-banana-3";

const clave = readFileSync(join(RAIZ, ".env"), "utf8").match(/^OPENROUTER_API_KEY=(.+)$/m)?.[1].trim().replace(/^["']|["']$/g, "");
if (!clave) throw new Error("Falta OPENROUTER_API_KEY en marketing/videos/.env");

const PLATO =
  "Professional food advertising photograph, isolated on a pure solid black background (#000000), no table, no props, no text, no logos. Dramatic studio lighting from above with a subtle warm golden-yellow rim light. Ultra sharp, appetizing, glossy, steam where it makes sense. Centered, the whole dish visible with margin around it.";
const ESCENA = "Cinematic vertical photograph, 35mm, shallow depth of field, realistic, no text, no logos, no brand names.";
// Cómo es Malargüe: si no se describe, la IA dibuja Cusco o un suburbio yanqui.
const PUEBLO =
  "The setting is a small town in southern Mendoza, Argentina, on the flat Patagonian steppe at the foot of the Andes: very wide flat asphalt streets with wide sidewalks and open irrigation ditches, low one-story houses of brick and white or pastel stucco with flat roofs and iron window bars, tall bare poplar trees (alamos) lining the street, dry dusty climate, snowy Andes far in the distance. Not colonial, no cobblestones, no hills with houses.";

const IMAGENES = {
  pizza: ["1:1", `${PLATO} A whole Argentine muzzarella pizza with melted stretchy cheese, green olives and oregano, seen from a 3/4 high angle.`],
  empanadas: ["1:1", `${PLATO} Four golden baked Argentine empanadas mendocinas with braided repulgue edge, one broken open showing juicy beef filling with egg and olive.`],
  lomo: ["1:1", `${PLATO} A huge Argentine lomito sandwich in a crusty bun with steak, ham, cheese, fried egg, lettuce and tomato, cut in half showing the layers.`],
  burger: ["1:1", `${PLATO} A double smash burger with dripping cheddar cheese, crispy bacon and pickles on a shiny brioche bun, with a few french fries.`],
  milanesa: ["1:1", `${PLATO} An Argentine milanesa napolitana with melted cheese, tomato sauce and ham, with golden french fries on a white plate.`],
  helado: ["1:1", `${PLATO} An Argentine ice cream takeaway cup overflowing with dulce de leche and chocolate ice cream scoops.`],
  papas: ["1:1", `${PLATO} A paper cone overflowing with crispy golden french fries, flying salt crystals.`],
  "calle-invierno": ["9:16", `${ESCENA} ${PUEBLO} Night in winter: a little snow on the sidewalks and wind blowing it, warm orange street lights, nobody on the street. Cold, lonely mood.`],
  "cama-celular": ["9:16", `${ESCENA} Point of view of a person lying cozy in bed under a thick blanket at night, holding a smartphone with a glowing screen (screen content not readable), a window with falling snow in the background, warm lamp light. Comfortable mood.`],
  "rider-noche": ["9:16", `${ESCENA} ${PUEBLO} A delivery rider on a 150cc motorcycle with a plain yellow delivery box on the back, riding at dusk down one of these wide streets, motion blur on the background, black helmet, winter jacket, dynamic low angle.`],
  "rider-puerta": ["9:16", `${ESCENA} ${PUEBLO} At the front door of one of these low brick houses with an iron gate, at night, a delivery rider in a helmet hands a warm paper bag of food over the gate to a smiling young person wearing a hoodie. Warm light from the doorway, cold blue night outside.`],
  "cocina-local": ["9:16", `${ESCENA} Inside the small kitchen of a family-run local restaurant in Argentina, a cook packs freshly baked empanadas into a paper bag, warm light, steam, busy but friendly mood.`],
  // Manos para los reels de "agarrá el celu": la pantalla en verde puro para
  // recortarla y poner adentro la captura real (scripts/mano.py).
  "mano-celular": ["9:16", "Studio product photograph: a realistic young adult hand holding a modern black smartphone upright, seen perfectly straight from the front, phone centered and vertical, not tilted, thumb resting on the right edge of the phone, the phone screen is a flat uniform pure bright chroma green (#00FF00) filling the whole display edge to edge with no reflections and no notch content, isolated on a pure solid black background (#000000), soft studio light, no text, no logos."],
  "dedo": ["1:1", "Studio photograph of a realistic hand with the index finger extended pointing straight up as if about to tap a touchscreen, the hand enters from the bottom of the frame, isolated on a pure solid black background (#000000), soft studio light, no text."],
  // Historias largas (reels 16 a 18). Rosa se describe igual en las dos para que se parezca.
  "amigos-sillon": ["9:16", `${ESCENA} Night, the living room of a modest house in a small Argentine town: six young adult friends in hoodies on a sofa and chairs facing a TV with a football match about to start (TV screen glow, no readable logos), an Argentina flag on the wall, a mate gourd on the table, everyone looking bored and hungry, warm lamp light.`],
  "heladera-vacia": ["9:16", `${ESCENA} Point of view opening a nearly empty refrigerator at night in a home kitchen: one lonely soda bottle, a jar and empty shelves, cold white fridge light on the dark kitchen. Funny, disappointing mood.`],
  "amigos-festejo": ["9:16", `${ESCENA} Night, the same kind of modest Argentine living room: six young adult friends on a sofa celebrating a goal with arms up, open pizza boxes and empanadas on the table, TV glow, joyful chaos, warm light.`],
  "rider-casco": ["9:16", `${PUEBLO} Dusk: a young Argentine man in his twenties with short dark hair and a light beard putting on a black helmet next to his 150cc motorcycle with a plain yellow delivery box, standing on the wide street, smiling slightly, warm low sun.`],
  "rider-manubrio": ["9:16", `${PUEBLO} Night: close-up of a smartphone mounted on the handlebar of a motorcycle showing a glowing navigation map (no readable text), the rider's gloved hands on the grips, the street lights blurred in the background.`],
  "rosa-mostrador": ["9:16", `${ESCENA} Inside a small family rotisería in a small Argentine town on a busy Friday night: a woman in her fifties with short curly dark hair and a red apron behind the counter, holding a phone to her ear while another phone buzzes on the counter, many handwritten paper order notes stuck everywhere, trays of empanadas, stressed but funny mood.`],
  "rosa-feliz": ["9:16", `${ESCENA} Inside the same small family rotisería: a woman in her fifties with short curly dark hair and a red apron smiling as she hands a closed paper bag of food over the counter to a delivery rider wearing a helmet and a winter jacket, calm and tidy counter, warm light.`],
  "rosa-tranquila": ["9:16", `${ESCENA} Inside the same small family rotisería, calm and tidy: a woman in her fifties with short curly dark hair and a red apron calmly packing fresh empanadas into a paper bag, a smartphone on a stand on the counter (screen not readable), relaxed satisfied smile, warm light.`],
  // Verano (reel 19): el mismo pueblo, pero al mediodía y con calor.
  "bebida-fria": ["1:1", `${PLATO} A tall glass bottle of cola-type soda with no label, ice cold, covered in condensation droplets, next to a glass full of ice cubes and soda, refreshing.`],
  "calle-calor": ["9:16", `${ESCENA} ${PUEBLO} Midday in summer: blazing white sun high in the sky, harsh light and short shadows, heat haze shimmering over the empty asphalt, the poplars green and still, nobody on the street. Hot, overwhelming mood.`],
  "ventilador": ["9:16", `${ESCENA} Midday in summer inside a modest Argentine living room with the blinds half closed: a young adult lying on the sofa in shorts and a tank top, sweaty and exhausted by the heat, right in front of an electric fan blowing their hair, holding a smartphone (screen not readable). Warm hazy light through the blinds, funny mood.`],
  "rider-verano": ["9:16", `${ESCENA} ${PUEBLO} Summer midday, strong sun: at the front door of one of these low brick houses with an iron gate, a delivery rider in a helmet and a light short-sleeve shirt hands a paper bag and an ice cream takeaway cup over the gate to a smiling young person standing in the shade of the doorway, wearing sunglasses on the head.`],
  // Lanzamiento: "por qué creamos MODO YA".
  "caminando-pizza": ["9:16", `${ESCENA} ${PUEBLO} Dusk in autumn, strong cold wind blowing dust and dry leaves: a tired young adult in a hoodie walking alone along the wide sidewalk carrying a pizza box, hood up, squinting against the wind. Lonely, a bit funny mood.`],
  "esperando-celu": ["9:16", `${ESCENA} Night, a modest Argentine kitchen: a young adult sitting at the table staring impatiently at a smartphone (screen not readable), chin on hand, bored and hungry, a clock on the wall, warm lamp light. Funny waiting mood.`],
  "camino-ripio": ["9:16", `${ESCENA} A long empty gravel road crossing a dry Patagonian steppe towards a volcano under a dramatic sky, strong wind, golden hour.`],
};

const pedidos = process.argv.slice(2);
mkdirSync(DESTINO, { recursive: true });

const generar = async (nombre, [aspecto, prompt]) => {
  const archivo = join(DESTINO, `${nombre}.jpg`);
  if (!pedidos.length && (existsSync(archivo) || existsSync(archivo.replace(/\.jpg$/, ".png")))) return;
  const r = await fetch("https://openrouter.ai/api/v1/chat/completions", {
    method: "POST",
    headers: { Authorization: `Bearer ${clave}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      model: MODELO,
      modalities: ["image", "text"],
      image_config: { aspect_ratio: aspecto },
      messages: [{ role: "user", content: prompt }],
    }),
  });
  const j = await r.json();
  const url = j.choices?.[0]?.message?.images?.[0]?.image_url?.url;
  if (!url) {
    console.log(`✗ ${nombre}: ${JSON.stringify(j).slice(0, 300)}`);
    return;
  }
  const crudo = join(DESTINO, `${nombre}.crudo`);
  writeFileSync(crudo, Buffer.from(url.split(",")[1], "base64"));
  if (aspecto === "1:1") {
    // Comida: el negro del fondo pasa a transparente (más oscuro, más transparente),
    // así el plato flota sobre cualquier fondo sin recuadro.
    const alfa = "geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='clip((max(max(r(X,Y),g(X,Y)),b(X,Y))-10)*10,0,255)'";
    spawnSync("ffmpeg", ["-v", "error", "-y", "-i", crudo, "-vf", `scale=900:-2,format=rgba,${alfa}`, archivo.replace(/\.jpg$/, ".png")]);
  } else {
    spawnSync("ffmpeg", ["-v", "error", "-y", "-i", crudo, "-vf", "scale='min(1440,iw)':-2", "-q:v", "3", archivo]);
  }
  spawnSync("cmd", ["/c", "del", crudo]);
  console.log(`✓ ${nombre}`);
};

const lista = Object.entries(IMAGENES).filter(([n]) => !pedidos.length || pedidos.includes(n));
// De a cuatro: más en paralelo y OpenRouter empieza a devolver 429.
for (let i = 0; i < lista.length; i += 4) await Promise.all(lista.slice(i, i + 4).map(([n, v]) => generar(n, v)));
