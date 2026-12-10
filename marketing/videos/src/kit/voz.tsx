import { Audio } from "@remotion/media";
import React from "react";
import { interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { EXPO } from "../anim";
import { K, UI } from "./tokens";

/*
 * Voz en off en castellano rioplatense. El audio y los tiempos por palabra los
 * arma `scripts/vo_build.py` de reel-04-remotion a partir de `vo/<id>.json`;
 * acá solo se leen.
 *
 * Que los tiempos vengan medidos palabra por palabra es lo que permite que la
 * animación caiga justo donde se dice cada cosa: `at("gancho", "Malargüe")`
 * devuelve el fotograma exacto.
 */

export type VoData = {
  total: number;
  scenes: { id: string; start: number; end: number }[];
  words: { w: string; start: number; end: number; k: boolean; scene: string }[];
};

type Palabra = { text: string; from: number; to: number; clave: boolean };
type Pagina = { palabras: Palabra[]; from: number; to: number };

const letras = (s: string) => s.toLowerCase().replace(/[^\wáéíóúüñ]/g, "");
const FPS = 30;

/** Los efectos bajan cuando hay voz: con la voz encima, al volumen normal saturaban. */
export const GANANCIA_SFX = 0.56;
/** Fotogramas extra al final para que el cierre termine su animación (el logo se asienta en ~35). */
export const COLA = 45;

export const armarVoz = (vo: VoData) => {
  const f = (s: number) => Math.round(s * FPS);
  const ids = vo.scenes.map((s) => s.id);

  const inicioDe = (id: string) => {
    const i = ids.indexOf(id);
    if (i < 0) throw new Error(`Escena desconocida: ${id}`);
    return i === 0 ? 0 : f(vo.scenes[i].start) - 4; // cada escena arranca 4 fotogramas antes de su frase
  };

  const total = f(vo.total) + COLA;

  /** Duración de cada escena dentro de la <Series>. */
  const dur = (id: string) => {
    const i = ids.indexOf(id);
    const sig = i + 1 < ids.length ? inicioDe(ids[i + 1]) : total;
    return sig - inicioDe(id);
  };

  /** Fotograma (relativo a la escena) en que se dice `w`. */
  const at = (id: string, w: string, n = 0) => {
    const buscado = letras(w);
    const lista = vo.words.filter((x) => x.scene === id && letras(x.w).startsWith(buscado));
    const hit = lista[n] ?? lista[0];
    if (!hit) throw new Error(`No encontré "${w}" en ${id}`);
    return f(hit.start) - inicioDe(id);
  };

  /** Fotograma (relativo) en que termina de hablar en la escena. */
  const fin = (id: string) => f(vo.scenes[ids.indexOf(id)].end) - inicioDe(id);

  // Los subtítulos se parten en frases cortas: una línea por vez, que entre y
  // salga antes de la siguiente.
  const paginas: Pagina[] = [];
  for (const sc of vo.scenes) {
    const ws = vo.words.filter((x) => x.scene === sc.id);
    let actual: typeof ws = [];
    const cerrar = () => {
      if (!actual.length) return;
      const palabras = actual.map((x) => ({
        text: x.w.replace(/\*/g, ""),
        from: f(x.start),
        to: Math.max(f(x.start) + 3, f(x.end)),
        clave: x.k,
      }));
      paginas.push({ palabras, from: palabras[0].from, to: palabras[palabras.length - 1].to });
      actual = [];
    };
    for (const x of ws) {
      actual.push(x);
      const chars = actual.reduce((a, y) => a + y.w.length + 1, 0);
      if (/[.,?!:…]$/.test(x.w) || chars > 18 || actual.length >= 4) cerrar();
    }
    cerrar();
  }

  return { inicioDe, dur, at, fin, paginas, total, finDeVoz: f(vo.total) };
};

/**
 * Subtítulo MODO YA: pastilla negra con borde amarillo, palabra clave en
 * amarillo. Se resalta la palabra que se está diciendo.
 */
export const Subtitulos: React.FC<{ paginas: Pagina[]; y?: number; ocultarDesde?: number }> = ({
  paginas,
  y = 1330,
  ocultarDesde = Infinity,
}) => {
  const frame = useCurrentFrame();
  if (frame >= ocultarDesde) return null;

  let idx = -1;
  for (let i = 0; i < paginas.length; i++) if (frame >= paginas[i].from - 3) idx = i;
  if (idx < 0) return null;

  const pag = paginas[idx];
  const hasta = paginas[idx + 1]?.from ?? Infinity;
  const entra = interpolate(frame, [pag.from - 3, pag.from + 4], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: EXPO,
  });
  const finSalida = Math.min(pag.to + 10, hasta - 3, ocultarDesde);
  const sale = interpolate(frame, [finSalida - 3, finSalida], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const o = Math.min(entra, sale);
  if (o <= 0) return null;

  return (
    <div
      style={{
        position: "absolute",
        left: 60,
        right: 60,
        top: y,
        display: "flex",
        justifyContent: "center",
        opacity: o,
        translate: `0 ${14 - 14 * entra}px`,
        scale: String(0.94 + 0.06 * entra),
      }}
    >
      <div
        style={{
          display: "flex",
          flexWrap: "wrap",
          justifyContent: "center",
          columnGap: 16,
          padding: "16px 32px 19px",
          borderRadius: 28,
          background: "rgba(10,10,10,0.93)",
          border: `3px solid ${K.amarillo}`,
          boxShadow: "0 16px 44px rgba(0,0,0,0.55)",
          maxWidth: 900,
        }}
      >
        {pag.palabras.map((w, i) => {
          const activa = frame >= w.from - 1 && frame < Math.max(w.to, w.from + 6);
          const dicha = frame >= w.from - 1;
          return (
            <span
              key={i}
              style={{
                fontFamily: w.clave ? "Archivo, sans-serif" : UI,
                fontStyle: w.clave ? "italic" : "normal",
                fontWeight: w.clave ? 900 : 600,
                fontVariationSettings: w.clave ? '"wdth" 115' : undefined,
                fontSize: 52,
                lineHeight: 1.16,
                letterSpacing: "-0.015em",
                color: w.clave && dicha ? K.amarillo : activa ? K.amarillo : K.blanco,
                opacity: dicha ? 1 : 0.45,
                display: "inline-block",
                translate: `0 ${activa ? -3 : 0}px`,
              }}
            >
              {w.text}
            </span>
          );
        })}
      </div>
    </div>
  );
};

/** Voz + música: la música baja bajo la voz y sube en el cierre. */
export const PistaVoz: React.FC<{
  src: string;
  finDeVoz: number;
  /** Una pista de public/music, sin extensión. */
  musica: string;
}> = ({ src, finDeVoz, musica }) => {
  const { durationInFrames, fps } = useVideoConfig();
  const vol = (f: number) =>
    interpolate(
      f,
      [0, 6, finDeVoz - 10, finDeVoz + 10, durationInFrames - 24, durationInFrames - 1],
      [0, 0.09, 0.09, 0.22, 0.22, 0],
      { extrapolateLeft: "clamp", extrapolateRight: "clamp" },
    );
  return (
    <>
      {/* -2 dB: con la música y los efectos encima, la voz a nivel pleno llegaba a 0 dBFS */}
      <Audio name="Voz" src={staticFile(src)} premountFor={fps} volume={0.78} />
      <Audio name={`Música ${musica}`} src={staticFile(`music/${musica}.mp3`)} premountFor={fps} volume={vol} />
    </>
  );
};
