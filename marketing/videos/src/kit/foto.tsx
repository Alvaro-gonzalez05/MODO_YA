import React from "react";
import { AbsoluteFill, Img, interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { pop } from "../anim";
import { Sfx } from "../sound";
import { K } from "./tokens";

/**
 * Foto a pantalla completa con movimiento de cámara lento (Ken Burns) y un
 * degradé negro abajo y arriba, para que el texto se lea encima.
 */
export const Foto: React.FC<{
  src: string;
  dur: number;
  /** Zoom al principio y al final. */
  zoom?: [number, number];
  /** Corrimiento horizontal en px, al principio y al final. */
  pan?: [number, number];
  /** Qué tan oscuro (0..1) queda el degradé. */
  oscuro?: number;
  /** Dónde se centra la foto (object-position). */
  foco?: string;
  /** Autor y licencia, para las fotos Creative Commons (ver public/fotos/CREDITOS.md). */
  credito?: string;
}> = ({ src, dur, zoom = [1.08, 1.22], pan = [0, 0], oscuro = 0.75, foco = "center", credito }) => {
  const frame = useCurrentFrame();
  const t = interpolate(frame, [0, dur], [0, 1], { extrapolateRight: "clamp" });
  const z = zoom[0] + (zoom[1] - zoom[0]) * t;
  const x = pan[0] + (pan[1] - pan[0]) * t;
  return (
    <AbsoluteFill style={{ overflow: "hidden", background: K.negro }}>
      <Img
        src={staticFile(src)}
        style={{ width: "100%", height: "100%", objectFit: "cover", objectPosition: foco, scale: String(z), translate: `${x}px 0` }}
      />
      <AbsoluteFill
        style={{
          background: `linear-gradient(180deg, rgba(10,10,10,${oscuro}) 0%, rgba(10,10,10,0) 32%, rgba(10,10,10,0) 55%, rgba(10,10,10,${Math.min(1, oscuro + 0.15)}) 100%)`,
        }}
      />
      {credito ? (
        <div style={{ position: "absolute", left: 40, bottom: 450, fontFamily: "Outfit, sans-serif", fontSize: 19, color: "rgba(255,255,255,0.5)" }}>
          Foto: {credito}
        </div>
      ) : null}
    </AbsoluteFill>
  );
};

/**
 * Un plato de las imágenes de public/ia: PNG con el fondo negro ya vuelto
 * transparente (scripts/imagenes_ia.mjs). Con mix-blend-mode no alcanzaba:
 * la escala de <Escena> aísla la mezcla y quedaba un recuadro negro.
 *
 * "golpe": entra grande y cae de un saque (para los cortes con ritmo).
 * "sube": aparece desde abajo, suave.
 */
export const Plato: React.FC<{
  src: string;
  at?: number;
  size?: number;
  x?: number;
  y?: number;
  giro?: number;
  entrada?: "golpe" | "sube";
  /** Gira despacio mientras está en pantalla (la pizza vista de arriba, por ejemplo). */
  rota?: number;
}> = ({ src, at = 0, size = 760, x = 540, y = 900, giro = 0, entrada = "golpe", rota = 0 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, entrada === "golpe" ? 11 : 15, 0.7);
  const escala = entrada === "golpe" ? 1.7 - 0.7 * t : 0.8 + 0.2 * t;
  const dy = entrada === "sube" ? (1 - t) * 260 : 0;
  const flote = Math.sin((frame - at) / 20) * 10;
  return (
    <div
      style={{
        position: "absolute",
        left: x,
        top: y,
        width: size,
        height: size,
        translate: "-50% -50%",
        opacity: frame < at ? 0 : Math.min(1, t * 1.6),
        transform: `translateY(${dy + flote}px) scale(${escala}) rotate(${giro + rota * (frame - at)}deg)`,
        filter: entrada === "golpe" ? `blur(${Math.max(0, (1 - t) * 14)}px)` : undefined,
      }}
    >
      <Img src={staticFile(src)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
    </div>
  );
};

/**
 * Los platos cambian solos, uno atrás de otro: la indecisión hecha imagen.
 * Cada cambio entra de golpe y suena un tic.
 */
export const Ruleta: React.FC<{ srcs: string[]; at: number; cada?: number; vueltas?: number; size?: number; x?: number; y?: number }> = ({
  srcs,
  at,
  cada = 9,
  vueltas = 2,
  size = 680,
  x = 540,
  y = 1000,
}) => {
  const frame = useCurrentFrame();
  const total = srcs.length * vueltas;
  const i = Math.min(total - 1, Math.max(0, Math.floor((frame - at) / cada)));
  return (
    <>
      {Array.from({ length: total }).map((_, k) => (
        <Sfx key={k} name="tick" at={at + k * cada} volume={0.4} rate={1 + (k % 3) * 0.08} />
      ))}
      {frame >= at ? <Plato key={i} src={srcs[i % srcs.length]} at={at + i * cada} size={size} x={x} y={y} giro={i % 2 ? 6 : -6} /> : null}
    </>
  );
};
