// Música de fondo con IA (Lyria de Google, por OpenRouter). Instrumental, sin voces.
//
//   node scripts/musica_ia.mjs                # las que falten
//   node scripts/musica_ia.mjs modo-ya-pulso  # solo esa (la pisa)
//
// Deja public/music/<nombre>.mp3. Las pistas viejas (modo-ya-ruta y
// modo-ya-noche) son sintetizadas por scripts/audio.mjs y siguen sirviendo.

import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
const MODELO = "google/lyria-3-clip-preview";
const clave = readFileSync(join(RAIZ, ".env"), "utf8").match(/^OPENROUTER_API_KEY=(.+)$/m)?.[1].trim().replace(/^["']|["']$/g, "");

const PISTAS = {
  "modo-ya-pulso":
    "Upbeat modern instrumental for a fast-paced food delivery app ad on Instagram Reels. 120 BPM, punchy electronic drums with claps, groovy synth bassline, bright plucks, light Latin percussion (shaker, congas). Energetic, young and friendly, starts immediately with the beat. No vocals.",
  "modo-ya-frio":
    "Instrumental for a short story ad: starts cold and quiet with soft wind-like pads and a lonely piano for a few seconds, then a sudden switch to a warm, bouncy and happy groove at 120 BPM with funky bass and claps. No vocals.",
  // Para los reels largos (45–55 s): Lyria Pro, que hace pistas de más de 30 s.
  "modo-ya-historia": [
    "google/lyria-3-pro-preview",
    "Instrumental background for a 60-second funny storytelling ad about friends ordering food on a Saturday night in a small Argentine town. 105 BPM, warm and playful: plucked guitar, groovy bass, light hand percussion and claps, small builds every 15 seconds, feel-good. Steady energy from start to end, no long intro, no vocals.",
  ],
  "modo-ya-jornada": [
    "google/lyria-3-pro-preview",
    "Instrumental background for a 60-second mini documentary about a young delivery rider's evening shift in a small town at the foot of the Andes. 100 BPM, warm lo-fi hip hop groove with soft electric piano, mellow guitar and a steady beat, hopeful and cozy. Steady energy from start to end, no vocals.",
  ],
  "modo-ya-verano":
    "Upbeat summer instrumental for a funny delivery app ad about a scorching hot midday. 100 BPM, laid-back Latin groove: modern cumbia-pop with a reggaeton-lite beat, bright marimba and guitar, shakers, warm bass, sunny and playful. Starts immediately with the beat, steady energy, no long intro. No vocals.",
  // Para los avances del lanzamiento: suspenso que crece y explota al final.
  "modo-ya-teaser":
    "Instrumental teaser for a coming-soon announcement of a local delivery app. 120 BPM. Starts dark and minimal with a ticking clock-like hi-hat, deep pulsing sub bass and tense rising synth, builds tension for about 9 seconds, then a big punchy drop with bright plucks, claps and energetic drums. Modern, cinematic, exciting. No vocals.",
  "modo-ya-ruta-ia":
    "Driving instrumental for a motion graphics map animation of a delivery motorbike crossing a town. 125 BPM, tight hi-hats, rolling bass, rising synth arpeggios, sense of speed and momentum, modern and clean. No vocals.",
};

const pedidos = process.argv.slice(2);

for (const [nombre, prompt] of Object.entries(PISTAS)) {
  const mp3 = join(RAIZ, "public", "music", `${nombre}.mp3`);
  if (pedidos.length ? !pedidos.includes(nombre) : existsSync(mp3)) continue;

  // El audio solo sale en streaming: llega en pedazos base64 dentro de los eventos.
  const [modelo, texto0] = Array.isArray(prompt) ? prompt : [MODELO, prompt];
  const r = await fetch("https://openrouter.ai/api/v1/chat/completions", {
    method: "POST",
    headers: { Authorization: `Bearer ${clave}`, "Content-Type": "application/json" },
    body: JSON.stringify({ model: modelo, modalities: ["audio", "text"], stream: true, messages: [{ role: "user", content: texto0 }] }),
  });
  const texto = await r.text();
  const partes = [];
  let formato = "wav";
  for (const linea of texto.split("\n")) {
    if (!linea.startsWith("data: ") || linea.includes("[DONE]")) continue;
    const audio = JSON.parse(linea.slice(6)).choices?.[0]?.delta?.audio;
    if (audio?.data) partes.push(audio.data);
    if (audio?.format) formato = audio.format;
  }
  if (!partes.length) {
    console.log(`✗ ${nombre}: ${texto.slice(0, 300)}`);
    continue;
  }
  const crudo = join(RAIZ, "public", "music", `${nombre}.crudo.${formato}`);
  writeFileSync(crudo, Buffer.from(partes.join(""), "base64"));
  spawnSync("ffmpeg", ["-v", "error", "-y", "-i", crudo, "-b:a", "192k", mp3]);
  spawnSync("cmd", ["/c", "del", crudo.replace(/\//g, "\\")]);
  console.log(`✓ ${nombre}`);
}
