// Música y efectos de sonido originales, sintetizados acá mismo.
//
// Por qué no una canción en tendencia: un tema con copyright incrustado en el
// archivo hace que Instagram silencie o baje el reel. Lo correcto es exportar
// con una pista propia (esta) y, si se quiere, sumar el audio en tendencia desde
// la app al publicar. Todo lo que sale de acá es de Codea, sin licencias.
//
// Uso: node scripts/audio.mjs  →  public/music/*.wav y public/sfx/*.wav

import { writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const SR = 48000;
const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..", "public");

// ─── utilidades ──────────────────────────────────────────────────────────────

let seed = 1234567;
const rand = () => {
  // xorshift: el mismo audio en cada corrida.
  seed ^= seed << 13; seed ^= seed >>> 17; seed ^= seed << 5;
  return ((seed >>> 0) / 4294967296) * 2 - 1;
};
const midi = (n) => 440 * Math.pow(2, (n - 69) / 12);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

function stereo(seconds) {
  const n = Math.ceil(seconds * SR);
  return [new Float32Array(n), new Float32Array(n)];
}

function writeWav(path, [L, R]) {
  mkdirSync(dirname(path), { recursive: true });
  let peak = 0;
  for (let i = 0; i < L.length; i++) peak = Math.max(peak, Math.abs(L[i]), Math.abs(R[i]));
  const gain = peak > 0 ? 0.89 / peak : 1; // -1 dBFS
  const data = Buffer.alloc(L.length * 4);
  for (let i = 0; i < L.length; i++) {
    data.writeInt16LE(Math.round(clamp(L[i] * gain, -1, 1) * 32767), i * 4);
    data.writeInt16LE(Math.round(clamp(R[i] * gain, -1, 1) * 32767), i * 4 + 2);
  }
  const h = Buffer.alloc(44);
  h.write("RIFF", 0); h.writeUInt32LE(36 + data.length, 4); h.write("WAVE", 8);
  h.write("fmt ", 12); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(2, 22);
  h.writeUInt32LE(SR, 24); h.writeUInt32LE(SR * 4, 28); h.writeUInt16LE(4, 32); h.writeUInt16LE(16, 34);
  h.write("data", 36); h.writeUInt32LE(data.length, 40);
  writeFileSync(path, Buffer.concat([h, data]));
  console.log("✓", path.replace(ROOT, "public"), `${(L.length / SR).toFixed(2)}s`);
}

// Filtro de estado variable (Chamberlin): lowpass / bandpass / highpass.
function svf() {
  let low = 0, band = 0;
  return (x, cutoff, q = 0.7) => {
    const f = 2 * Math.sin((Math.PI * clamp(cutoff, 20, SR / 6)) / SR);
    low += f * band;
    const high = x - low - (1 / q) * band;
    band += f * high;
    return { low, band, high };
  };
}

// Reverb de Schroeder: 4 combs en paralelo y 2 allpass en serie.
function reverb(L, R, mix = 0.25, size = 1) {
  const combs = [1557, 1617, 1491, 1422].map((d) => Math.round(d * size));
  const aps = [225, 556];
  const run = (input, spread) => {
    const out = new Float32Array(input.length);
    const bufs = combs.map((d) => ({ b: new Float32Array(d + spread), i: 0, lp: 0 }));
    for (let n = 0; n < input.length; n++) {
      let s = 0;
      for (const c of bufs) {
        const y = c.b[c.i];
        c.lp = y * 0.6 + c.lp * 0.4; // amortiguación de agudos
        c.b[c.i] = input[n] + c.lp * 0.82;
        c.i = (c.i + 1) % c.b.length;
        s += y;
      }
      out[n] = s / 4;
    }
    for (const d of aps) {
      const b = new Float32Array(d + spread);
      let i = 0;
      for (let n = 0; n < out.length; n++) {
        const y = b[i];
        const x = out[n];
        b[i] = x + y * 0.5;
        out[n] = y - x * 0.5;
        i = (i + 1) % b.length;
      }
    }
    return out;
  };
  const wl = run(L, 0), wr = run(R, 23);
  for (let n = 0; n < L.length; n++) { L[n] += wl[n] * mix; R[n] += wr[n] * mix; }
}

// ─── instrumentos ────────────────────────────────────────────────────────────

function kick(buf, t, { amp = 1, punch = 1 } = {}) {
  const [L, R] = buf; const s0 = Math.floor(t * SR); const len = Math.floor(0.45 * SR);
  let ph = 0;
  for (let i = 0; i < len && s0 + i < L.length; i++) {
    const tt = i / SR;
    const f = 48 + 120 * Math.exp(-tt * 28) * punch;
    ph += (2 * Math.PI * f) / SR;
    const env = Math.exp(-tt * 7.5);
    const click = i < 90 ? rand() * 0.4 * (1 - i / 90) : 0;
    const v = (Math.tanh(Math.sin(ph) * 1.6) * env + click) * amp;
    L[s0 + i] += v; R[s0 + i] += v;
  }
}

function clap(buf, t, amp = 0.5) {
  const [L, R] = buf; const s0 = Math.floor(t * SR); const len = Math.floor(0.3 * SR);
  const f = svf();
  for (let i = 0; i < len && s0 + i < L.length; i++) {
    const tt = i / SR;
    // tres "manos" casi juntas y una cola
    const bursts = [0, 0.011, 0.022].reduce((a, o) => a + (tt >= o ? Math.exp(-(tt - o) * 120) : 0), 0);
    const env = bursts * 0.6 + Math.exp(-tt * 18) * 0.5;
    const v = f(rand(), 1400, 1.4).band * env * amp * 2.2;
    L[s0 + i] += v * 0.9; R[s0 + i] += v;
  }
}

function hat(buf, t, { amp = 0.18, open = false, pan = 0 } = {}) {
  const [L, R] = buf; const s0 = Math.floor(t * SR);
  const len = Math.floor((open ? 0.22 : 0.06) * SR);
  const f = svf();
  for (let i = 0; i < len && s0 + i < L.length; i++) {
    const env = Math.exp(-(i / SR) * (open ? 16 : 70));
    const v = f(rand(), 9000, 0.8).high * env * amp;
    L[s0 + i] += v * (1 - pan); R[s0 + i] += v * (1 + pan);
  }
}

// Bajo: saw + sub, filtrado, con un poco de "glide" de ataque.
function bass(buf, t, dur, note, amp = 0.32) {
  const [L, R] = buf; const s0 = Math.floor(t * SR); const len = Math.floor(dur * SR);
  const f = svf(); let p1 = 0, p2 = 0;
  const hz = midi(note);
  for (let i = 0; i < len && s0 + i < L.length; i++) {
    const tt = i / SR;
    p1 = (p1 + hz / SR) % 1; p2 += (2 * Math.PI * hz) / SR;
    const saw = p1 * 2 - 1;
    const env = Math.min(1, tt * 200) * Math.exp(-tt * 1.2) * (i > len - 400 ? (len - i) / 400 : 1);
    const cut = 260 + 900 * Math.exp(-tt * 9);
    const v = (f(saw, cut, 0.9).low * 0.8 + Math.sin(p2) * 0.6) * env * amp;
    L[s0 + i] += v; R[s0 + i] += v;
  }
}

// Acorde de sierras desafinadas (estilo "supersaw" suave), con envolvente de filtro.
function chord(buf, t, dur, notes, { amp = 0.12, cutoff = 2400, attack = 0.01, release = 0.12 } = {}) {
  const [L, R] = buf; const s0 = Math.floor(t * SR); const len = Math.floor((dur + release) * SR);
  const voices = [];
  for (const n of notes) for (const d of [-0.11, 0, 0.12]) voices.push({ hz: midi(n + d), p: Math.random(), pan: d * 4 });
  const fl = svf(), fr = svf();
  for (let i = 0; i < len && s0 + i < L.length; i++) {
    const tt = i / SR;
    let l = 0, r = 0;
    for (const v of voices) {
      v.p = (v.p + v.hz / SR) % 1;
      const s = v.p * 2 - 1;
      l += s * (1 - v.pan * 0.5); r += s * (1 + v.pan * 0.5);
    }
    const gate = tt < dur ? 1 : Math.exp(-(tt - dur) / release * 4);
    const env = Math.min(1, tt / attack) * gate;
    const cut = cutoff * (0.55 + 0.45 * Math.exp(-tt * 3));
    L[s0 + i] += fl(l, cut, 0.8).low * env * amp / voices.length * 3;
    R[s0 + i] += fr(r, cut, 0.8).low * env * amp / voices.length * 3;
  }
}

// Pluck para el arpegio (Karplus-Strong simplificado → sonido "glass").
function pluck(buf, t, note, { amp = 0.16, pan = 0, decay = 0.996 } = {}) {
  const [L, R] = buf; const s0 = Math.floor(t * SR);
  const period = Math.max(2, Math.round(SR / midi(note)));
  const ring = new Float32Array(period);
  for (let i = 0; i < period; i++) ring[i] = rand();
  const len = Math.floor(0.9 * SR); let idx = 0, prev = 0;
  for (let i = 0; i < len && s0 + i < L.length; i++) {
    const y = ring[idx];
    const nx = (y + prev) * 0.5 * decay; prev = y; ring[idx] = nx;
    idx = (idx + 1) % period;
    const v = y * amp;
    L[s0 + i] += v * (1 - pan); R[s0 + i] += v * (1 + pan);
  }
}

// Piano eléctrico (FM suave + trémolo) para la pista lo-fi.
function rhodes(buf, t, dur, notes, amp = 0.13) {
  const [L, R] = buf; const s0 = Math.floor(t * SR); const len = Math.floor((dur + 0.6) * SR);
  const vs = notes.map((n) => ({ hz: midi(n), p: 0, m: 0 }));
  for (let i = 0; i < len && s0 + i < L.length; i++) {
    const tt = i / SR;
    let s = 0;
    for (const v of vs) {
      v.m += (2 * Math.PI * v.hz * 2) / SR;
      v.p += (2 * Math.PI * v.hz) / SR + Math.sin(v.m) * 0.9 * Math.exp(-tt * 6) / SR * 600;
      s += Math.sin(v.p);
    }
    const env = Math.min(1, tt * 120) * Math.exp(-tt * 0.9) * (tt > dur ? Math.exp(-(tt - dur) * 6) : 1);
    const trem = 1 + 0.18 * Math.sin(2 * Math.PI * 4.2 * tt);
    const v = (s / vs.length) * env * amp * 2.4;
    L[s0 + i] += v * trem; R[s0 + i] += v * (2 - trem);
  }
}

// "Pump": baja la música en cada bombo, el movimiento que hace sentir viva una base.
function sidechain(buf, kicks, depth = 0.6, rel = 0.18) {
  const [L, R] = buf;
  const g = new Float32Array(L.length).fill(1);
  for (const k of kicks) {
    const s0 = Math.floor(k * SR); const len = Math.floor(rel * SR);
    for (let i = 0; i < len && s0 + i < g.length; i++) {
      const x = i / len;
      g[s0 + i] = Math.min(g[s0 + i], 1 - depth * Math.pow(1 - x, 2));
    }
  }
  for (let i = 0; i < L.length; i++) { L[i] *= g[i]; R[i] *= g[i]; }
}

function mixInto(dst, src, gain = 1) {
  for (let c = 0; c < 2; c++) for (let i = 0; i < dst[c].length; i++) dst[c][i] += src[c][i] * gain;
}

function fadeEdges(buf, inS = 0.02, outS = 1.2) {
  const [L, R] = buf; const a = Math.floor(inS * SR), b = Math.floor(outS * SR);
  for (let i = 0; i < a; i++) { L[i] *= i / a; R[i] *= i / a; }
  for (let i = 0; i < b; i++) { const k = L.length - 1 - i; L[k] *= i / b; R[k] *= i / b; }
}

// ─── Pista 1: "Codea Drive" — 122 BPM, La menor, i–VI–III–VII ────────────────

function trackDrive() {
  const bpm = 122, beat = 60 / bpm, bar = beat * 4, bars = 16;
  const total = bars * bar + 1.5;
  const drums = stereo(total), music = stereo(total), bassBus = stereo(total);
  // Am, F, C, G (voicings cerrados en registro medio)
  const prog = [
    { root: 45, ch: [57, 60, 64, 67] }, // Am7
    { root: 41, ch: [57, 60, 64, 65] }, // Fmaj7
    { root: 48, ch: [55, 60, 64, 67] }, // C
    { root: 43, ch: [55, 59, 62, 67] }, // G
  ];
  const kicks = [];
  for (let b = 0; b < bars; b++) {
    const t0 = b * bar; const p = prog[b % 4];
    const intro = b < 2, outro = b >= bars - 1, drop = b >= 2 && b < bars - 1;
    // acordes: stabs en contratiempo durante el drop, pad en intro/outro
    if (drop) {
      for (let s = 0; s < 8; s++) {
        if (s % 2 === 1 || s === 0) chord(music, t0 + s * beat / 2, beat * 0.42, p.ch, { amp: 0.16, cutoff: 3200 });
      }
    } else {
      chord(music, t0, bar * 0.98, p.ch, { amp: 0.11, cutoff: intro ? 900 + b * 700 : 1600, attack: 0.25, release: 0.6 });
    }
    // arpegio en la segunda mitad del tema
    if (b >= 6 && b < bars - 1) {
      const arp = [...p.ch, p.ch[2] + 12];
      for (let s = 0; s < 16; s++) pluck(music, t0 + s * beat / 4, arp[(s * 3) % arp.length] + 12, { amp: 0.07, pan: s % 2 ? 0.4 : -0.4 });
    }
    // batería
    for (let q = 0; q < 4; q++) {
      const t = t0 + q * beat;
      if (!intro && !outro) { kick(drums, t); kicks.push(t); }
      if (!intro && (q === 1 || q === 3)) clap(drums, t, 0.45);
      hat(drums, t + beat / 2, { amp: intro ? 0.08 : 0.14, open: q === 3 && !intro, pan: 0.2 });
      if (!intro) hat(drums, t + beat / 4 * 3, { amp: 0.06, pan: -0.25 });
    }
    // bajo en corcheas con octava
    if (!intro) {
      for (let s = 0; s < 8; s++) bass(bassBus, t0 + s * beat / 2, beat * 0.45, p.root + (s % 4 === 3 ? 12 : 0), 0.3);
    }
  }
  // remate final: un último acorde abierto + bombo
  chord(music, bars * bar, 1.2, [57, 60, 64, 69], { amp: 0.12, cutoff: 1800, attack: 0.01, release: 1 });
  kick(drums, bars * bar);
  reverb(music[0], music[1], 0.32, 1.1);
  sidechain(music, kicks, 0.55); sidechain(bassBus, kicks, 0.75, 0.14);
  const out = stereo(total);
  mixInto(out, drums, 0.95); mixInto(out, bassBus, 0.9); mixInto(out, music, 1);
  // saturación suave de "bus"
  for (const ch of out) for (let i = 0; i < ch.length; i++) ch[i] = Math.tanh(ch[i] * 1.3) / 1.1;
  fadeEdges(out, 0.01, 1.4);
  writeWav(join(ROOT, "music", "codea-drive.wav"), out);
}

// ─── Pista 2: "Night Shift" — lo-fi a 96 BPM, Dm9–G13–Cmaj9–Am7 ─────────────

function trackNight() {
  const bpm = 96, beat = 60 / bpm, bar = beat * 4, bars = 12;
  const total = bars * bar + 1.5;
  const drums = stereo(total), keys = stereo(total), bassBus = stereo(total);
  const prog = [
    { root: 38, ch: [53, 57, 60, 64] }, // Dm9 (sin raíz)
    { root: 43, ch: [53, 57, 59, 64] }, // G13
    { root: 48, ch: [52, 55, 59, 62] }, // Cmaj9
    { root: 45, ch: [52, 55, 60, 64] }, // Am7
  ];
  const swing = beat * 0.08;
  for (let b = 0; b < bars; b++) {
    const t0 = b * bar; const p = prog[b % 4];
    rhodes(keys, t0, bar * 0.6, p.ch, 0.15);
    rhodes(keys, t0 + beat * 2.5, beat * 1.2, p.ch.slice(1), 0.09);
    bass(bassBus, t0, beat * 1.5, p.root + 12, 0.26);
    bass(bassBus, t0 + beat * 2.5, beat * 1, p.root + 12, 0.2);
    if (b >= 1) {
      kick(drums, t0, { amp: 0.75, punch: 0.6 });
      kick(drums, t0 + beat * 2.5, { amp: 0.6, punch: 0.6 });
      clap(drums, t0 + beat, 0.28); clap(drums, t0 + beat * 3, 0.28);
      for (let e = 0; e < 8; e++) hat(drums, t0 + e * beat / 2 + (e % 2 ? swing : 0), { amp: e % 2 ? 0.06 : 0.09, pan: 0.15 });
    }
  }
  reverb(keys[0], keys[1], 0.4, 1.3);
  // vinilo: siseo + crujidos
  const vinyl = stereo(total);
  const f = svf();
  for (let i = 0; i < vinyl[0].length; i++) {
    const hiss = f(rand(), 5000, 0.6).band * 0.006;
    const crackle = Math.random() < 0.00025 ? rand() * 0.05 : 0;
    vinyl[0][i] = hiss + crackle; vinyl[1][i] = hiss * 0.9 + crackle * 0.8;
  }
  const out = stereo(total);
  mixInto(out, drums, 0.8); mixInto(out, bassBus, 0.85); mixInto(out, keys, 1); mixInto(out, vinyl, 1);
  // "cinta": lowpass suave para el color lo-fi
  for (const ch of out) { const lp = svf(); for (let i = 0; i < ch.length; i++) ch[i] = lp(ch[i], 7000, 0.6).low; }
  fadeEdges(out, 0.3, 1.5);
  writeWav(join(ROOT, "music", "night-shift.wav"), out);
}

// ─── Pista 3: "Codea Pulse" — 120 BPM, Fa menor, i–VI–III–VII ────────────────
// La de la v2: arranca arriba (sin intro), un compás = 60 fotogramas a 30 fps,
// así los cortes del video caen justo en el pulso.

function trackPulse() {
  const bpm = 120, beat = 60 / bpm, bar = beat * 4, bars = 18;
  const total = bars * bar + 2;
  const drums = stereo(total), music = stereo(total), bassBus = stereo(total), lead = stereo(total);
  const prog = [
    { root: 41, ch: [56, 60, 63, 68] }, // Fm
    { root: 37, ch: [56, 61, 65, 68] }, // Db
    { root: 44, ch: [56, 60, 63, 67] }, // Ab
    { root: 39, ch: [55, 58, 63, 67] }, // Eb
  ];
  // gancho de 2 compases (semicorcheas; null = silencio)
  const hook = [77, null, 75, 77, null, 80, null, 77, 75, null, 72, null, 75, null, 72, 70,
                72, null, 70, 72, null, 75, null, 72, 70, null, 68, null, 70, null, null, null];
  const kicks = [];
  for (let b = 0; b < bars; b++) {
    const t0 = b * bar; const p = prog[b % 4];
    const brk = b === 8, end = b === bars - 1;
    if (end) break;
    // stabs en contratiempo (con "pump" del sidechain)
    for (let s = 0; s < 8; s++) {
      if (s % 2 === 1) chord(music, t0 + (s * beat) / 2, beat * 0.3, p.ch, { amp: brk ? 0.1 : 0.15, cutoff: brk ? 1400 + 1800 * (s / 8) : 3600 });
    }
    if (!brk) {
      for (let q = 0; q < 4; q++) {
        const t = t0 + q * beat;
        kick(drums, t, { amp: 1.05, punch: 1.2 }); kicks.push(t);
        if (q === 1 || q === 3) clap(drums, t, 0.55);
        hat(drums, t + beat / 2, { amp: 0.2, open: true, pan: 0.15 });
        hat(drums, t + beat / 4, { amp: 0.07, pan: -0.3 });
        hat(drums, t + (beat / 4) * 3, { amp: 0.09, pan: 0.3 });
      }
      // bajo "house": en el contratiempo, con octava al final del compás
      for (let s = 0; s < 8; s++) if (s % 2 === 1) bass(bassBus, t0 + (s * beat) / 2, beat * 0.42, p.root + (s === 7 ? 12 : 0), 0.36);
      // relleno de caja cada 4 compases
      if (b % 4 === 3) for (let k = 0; k < 4; k++) clap(drums, t0 + beat * 3 + (k * beat) / 4, 0.18 + k * 0.08);
    } else {
      // corte: redoble de palmas que sube + bombo final
      for (let k = 0; k < 16; k++) clap(drums, t0 + (k * beat) / 4, 0.08 + (k / 16) * 0.4);
    }
    // melodía desde el compás 4
    if (b >= 4 && !brk) {
      const half = (b % 2) * 16;
      for (let s = 0; s < 16; s++) {
        const n = hook[half + s];
        if (n !== null) pluck(lead, t0 + (s * beat) / 4, n, { amp: 0.15, pan: s % 2 ? 0.25 : -0.25, decay: 0.9985 });
      }
    }
    // arpegio brillante en la segunda parte
    if (b >= 9) {
      const arp = [...p.ch.map((n) => n + 12), p.ch[1] + 24];
      for (let s = 0; s < 16; s++) pluck(music, t0 + (s * beat) / 4, arp[(s * 2) % arp.length], { amp: 0.05, pan: s % 2 ? 0.5 : -0.5, decay: 0.997 });
    }
  }
  // remate
  const tEnd = (bars - 1) * bar;
  chord(music, tEnd, 1.6, [56, 60, 63, 68, 72], { amp: 0.14, cutoff: 2600, attack: 0.005, release: 1.2 });
  kick(drums, tEnd, { amp: 1.1, punch: 1.3 });
  reverb(music[0], music[1], 0.28, 1.0);
  reverb(lead[0], lead[1], 0.3, 0.9);
  sidechain(music, kicks, 0.65, 0.2); sidechain(bassBus, kicks, 0.85, 0.16); sidechain(lead, kicks, 0.35, 0.16);
  const out = stereo(total);
  mixInto(out, drums, 1); mixInto(out, bassBus, 0.95); mixInto(out, music, 1); mixInto(out, lead, 0.9);
  for (const ch of out) for (let i = 0; i < ch.length; i++) ch[i] = Math.tanh(ch[i] * 1.45) / 1.12;
  fadeEdges(out, 0.003, 1.8);
  writeWav(join(ROOT, "music", "codea-pulse.wav"), out);
}

// ─── Efectos de la v2 ────────────────────────────────────────────────────────

function click() {
  const dur = 0.12; const buf = stereo(dur); const f = svf();
  for (let i = 0; i < buf[0].length; i++) {
    const t = i / SR;
    const v = (f(rand(), 3200, 3).band * 1.4 + Math.sin(2 * Math.PI * 1900 * t) * 0.5) * Math.exp(-t * 90);
    buf[0][i] = v; buf[1][i] = v;
  }
  writeWav(join(ROOT, "sfx", "click.wav"), buf);
}

function thud() {
  const dur = 0.5; const buf = stereo(dur); let p = 0; const f = svf();
  for (let i = 0; i < buf[0].length; i++) {
    const t = i / SR;
    p += (2 * Math.PI * (55 + 90 * Math.exp(-t * 25))) / SR;
    const v = Math.tanh(Math.sin(p) * 2.2) * Math.exp(-t * 9) + f(rand(), 900, 0.8).low * Math.exp(-t * 40) * 0.6;
    buf[0][i] = v; buf[1][i] = v;
  }
  writeWav(join(ROOT, "sfx", "thud.wav"), buf);
}

function boing() {
  // "pop" con subida de tono: para lo que aparece rebotando (3D, calcos)
  const dur = 0.28; const buf = stereo(dur); let p = 0;
  for (let i = 0; i < buf[0].length; i++) {
    const t = i / SR;
    p += (2 * Math.PI * (260 + 900 * (1 - Math.exp(-t * 30)))) / SR;
    const v = Math.sin(p) * Math.exp(-t * 16) * Math.min(1, t * 900) * 0.8;
    buf[0][i] = v; buf[1][i] = v;
  }
  writeWav(join(ROOT, "sfx", "boing.wav"), buf);
}

// ─── Efectos cinematográficos ────────────────────────────────────────────────

function whoosh(name, dur, { from = 300, to = 4000, amp = 0.8, down = false } = {}) {
  const buf = stereo(dur); const fl = svf(), fr = svf();
  for (let i = 0; i < buf[0].length; i++) {
    const x = i / buf[0].length;
    const env = Math.sin(Math.PI * Math.pow(x, down ? 0.6 : 0.9));
    const k = down ? 1 - x : x;
    const cut = from * Math.pow(to / from, k);
    const pan = (x - 0.5) * 0.8;
    buf[0][i] = fl(rand(), cut, 1.8).band * env * amp * (1 - pan);
    buf[1][i] = fr(rand(), cut * 1.03, 1.8).band * env * amp * (1 + pan);
  }
  writeWav(join(ROOT, "sfx", `${name}.wav`), buf);
}

function riser() {
  const dur = 1.6; const buf = stereo(dur); const f = svf(); let p = 0;
  for (let i = 0; i < buf[0].length; i++) {
    const x = i / buf[0].length;
    const hz = 220 * Math.pow(8, x);
    p += (2 * Math.PI * hz) / SR;
    const noise = f(rand(), 500 + 9000 * x * x, 1.2).band;
    const v = (noise * 0.7 + Math.sin(p) * 0.18 * x) * Math.pow(x, 1.6);
    buf[0][i] = v; buf[1][i] = v * 0.95;
  }
  writeWav(join(ROOT, "sfx", "riser.wav"), buf);
}

function impact() {
  const dur = 1.6; const buf = stereo(dur); let p = 0; const f = svf();
  for (let i = 0; i < buf[0].length; i++) {
    const t = i / SR;
    const hz = 35 + 70 * Math.exp(-t * 9);
    p += (2 * Math.PI * hz) / SR;
    const body = Math.tanh(Math.sin(p) * 2) * Math.exp(-t * 2.6);
    const snap = f(rand(), 1800, 0.9).low * Math.exp(-t * 30) * 0.9;
    buf[0][i] = body + snap; buf[1][i] = body + snap * 0.9;
  }
  reverb(buf[0], buf[1], 0.25, 1.4);
  writeWav(join(ROOT, "sfx", "impact.wav"), buf);
}

function notification() {
  // dos tonos tipo "llegó un mensaje", más amable que el ding de sistema
  const dur = 0.7; const buf = stereo(dur);
  const tones = [[0, 1318.5], [0.09, 1760]];
  for (const [t0, hz] of tones) {
    let p = 0; const s0 = Math.floor(t0 * SR);
    for (let i = 0; s0 + i < buf[0].length; i++) {
      const t = i / SR; p += (2 * Math.PI * hz) / SR;
      const v = (Math.sin(p) + 0.3 * Math.sin(p * 2)) * Math.exp(-t * 9) * Math.min(1, t * 400) * 0.5;
      buf[0][s0 + i] += v; buf[1][s0 + i] += v;
    }
  }
  reverb(buf[0], buf[1], 0.18, 0.7);
  writeWav(join(ROOT, "sfx", "notify.wav"), buf);
}

function keyboard() {
  // ráfaga de teclas para escenas de "escribiendo código"
  const dur = 1.2; const buf = stereo(dur); let t = 0;
  while (t < dur - 0.05) {
    const s0 = Math.floor(t * SR); const f = svf(); const amp = 0.35 + Math.random() * 0.3; const cut = 2500 + Math.random() * 2500;
    for (let i = 0; i < 0.03 * SR && s0 + i < buf[0].length; i++) {
      const v = f(rand(), cut, 2).band * Math.exp(-(i / SR) * 160) * amp;
      buf[0][s0 + i] += v; buf[1][s0 + i] += v * 0.9;
    }
    t += 0.045 + Math.random() * 0.07;
  }
  writeWav(join(ROOT, "sfx", "keyboard.wav"), buf);
}

function cashRegister() {
  // "venta": campanita corta brillante
  const dur = 0.9; const buf = stereo(dur);
  for (const [t0, hz, a] of [[0, 2093, 0.6], [0.06, 2637, 0.5], [0.12, 3136, 0.45]]) {
    let p = 0; const s0 = Math.floor(t0 * SR);
    for (let i = 0; s0 + i < buf[0].length; i++) {
      const t = i / SR; p += (2 * Math.PI * hz) / SR;
      const v = (Math.sin(p) + 0.4 * Math.sin(p * 2.76)) * Math.exp(-t * 7) * a * 0.5;
      buf[0][s0 + i] += v; buf[1][s0 + i] += v;
    }
  }
  reverb(buf[0], buf[1], 0.22, 0.8);
  writeWav(join(ROOT, "sfx", "cash.wav"), buf);
}

// Solo se generan si se pide (cada pista tarda): node scripts/audio.mjs pulse
const only = process.argv[2];
if (!only || only === "drive") trackDrive();
if (!only || only === "night") trackNight();
if (!only || only === "pulse") trackPulse();
if (only && only !== "sfx") process.exit(0);
whoosh("whoosh", 0.45, { from: 400, to: 5000, amp: 0.9 });
whoosh("whoosh-long", 0.9, { from: 200, to: 6000, amp: 0.85 });
whoosh("swoosh-down", 0.5, { from: 300, to: 5000, amp: 0.8, down: true });
whoosh("swipe", 0.18, { from: 1500, to: 7000, amp: 0.6 });
riser();
impact();
notification();
keyboard();
cashRegister();
click();
thud();
boing();
whoosh("whip", 0.22, { from: 900, to: 8000, amp: 0.85 });
