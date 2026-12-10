import React, { useLayoutEffect, useRef } from "react";
import { AbsoluteFill, interpolate, random, useCurrentFrame, useVideoConfig } from "remotion";
import { EXPO, pop } from "../anim";
import { K, titulo } from "./tokens";

/**
 * Golpe de cámara: en cada fotograma de `en` el cuadro hace un zoom corto y
 * un temblor mínimo. Es lo que hace que un corte "pegue" con la música.
 */
export const Punch: React.FC<{ en: number[]; fuerza?: number; children: React.ReactNode }> = ({ en, fuerza = 1, children }) => {
  const frame = useCurrentFrame();
  let z = 1;
  let sx = 0;
  let sy = 0;
  for (const f of en) {
    const k = frame - f;
    if (k < 0 || k > 10) continue;
    const decae = 1 - k / 10;
    z += 0.07 * fuerza * decae * decae;
    sx += (random(`x${f}${k}`) - 0.5) * 18 * fuerza * decae;
    sy += (random(`y${f}${k}`) - 0.5) * 18 * fuerza * decae;
  }
  return <AbsoluteFill style={{ scale: String(z), translate: `${sx}px ${sy}px` }}>{children}</AbsoluteFill>;
};

/**
 * Rayas de velocidad que cruzan el cuadro de derecha a izquierda: el "YA" de
 * la marca hecho fondo. Deterministas (random con semilla), así el render y
 * la vista previa son iguales.
 */
export const Lineas: React.FC<{ cantidad?: number; color?: string; velocidad?: number; opacidad?: number; desde?: number }> = ({
  cantidad = 18,
  color = K.amarillo,
  velocidad = 1,
  opacidad = 0.5,
  desde = 0,
}) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  if (frame < desde) return null;
  return (
    <AbsoluteFill style={{ overflow: "hidden", opacity: opacidad }}>
      {Array.from({ length: cantidad }).map((_, i) => {
        const y = random(`ly${i}`) * height;
        const largo = 120 + random(`ll${i}`) * 380;
        const v = (28 + random(`lv${i}`) * 40) * velocidad;
        const fase = random(`lf${i}`) * (width + largo);
        const x = width - (((frame - desde) * v + fase) % (width + largo * 2)) + largo;
        return (
          <div
            key={i}
            style={{
              position: "absolute",
              left: x,
              top: y,
              width: largo,
              height: 4 + random(`lg${i}`) * 6,
              borderRadius: 10,
              background: `linear-gradient(90deg, ${color}, transparent)`,
            }}
          />
        );
      })}
    </AbsoluteFill>
  );
};

/**
 * Una palabra enorme que cae de golpe y ocupa el cuadro ("¿PIZZA?").
 * Entra grande y desenfocada y se asienta: se siente como un golpe.
 *
 * Se mide el ancho real del texto en cada fotograma: si no entra en el cuadro
 * se achica, y el zoom de entrada se limita para que, en su punto más grande,
 * tampoco se salga por los costados (antes arrancaba a 2,2× y se cortaba).
 */
export const Palabrazo: React.FC<{ texto: string; at?: number; size?: number; color?: string; y?: number; wdth?: number }> = ({
  texto,
  at = 0,
  size = 200,
  color = K.amarillo,
  y = 0,
  wdth = 125,
}) => {
  const frame = useCurrentFrame();
  const { fps, width } = useVideoConfig();
  const ref = useRef<HTMLDivElement>(null);
  const t = pop(frame, fps, at, 12, 0.6);
  useLayoutEffect(() => {
    const el = ref.current;
    if (!el) return;
    const w = el.offsetWidth; // sin transformaciones: el ancho natural
    // 0,84 y 0,9 y no 1: encima van el zoom de la escena y el golpe de cámara (hasta ~11% más)
    const entra = width * 0.84;
    const encaje = Math.min(1, entra / w);
    const maximo = Math.max(1, Math.min(2.2, (width * 0.9) / (w * encaje)));
    el.style.scale = String(encaje * (maximo - (maximo - 1) * t));
  });
  if (frame < at) return null;
  return (
    <div style={{ display: "flex", justifyContent: "center", width: "100%" }}>
      <div
        ref={ref}
        style={{
          ...titulo(size, wdth),
          color,
          textAlign: "center",
          whiteSpace: "nowrap",
          opacity: Math.min(1, t * 2),
          filter: `blur(${Math.max(0, (1 - t) * 18)}px)`,
          translate: `0 ${y}px`,
          textShadow: "0 18px 40px rgba(0,0,0,0.45)",
          flexShrink: 0,
        }}
      >
        {texto}
      </div>
    </div>
  );
};

/** Número que corre hasta un valor (minutos, cuadras, grados). */
export const Contador: React.FC<{ desde: number; hasta: number; at: number; dur: number; sufijo?: string; size?: number; color?: string }> = ({
  desde,
  hasta,
  at,
  dur,
  sufijo = "",
  size = 220,
  color = K.amarillo,
}) => {
  const frame = useCurrentFrame();
  const n = Math.round(interpolate(frame, [at, at + dur], [desde, hasta], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO }));
  return (
    <span style={{ ...titulo(size, 120), color, fontVariantNumeric: "tabular-nums" }}>
      {n}
      {sufijo}
    </span>
  );
};

/** Barrido lateral rápido para tapar un corte (alternativa al Golpe vertical). */
export const Barrido: React.FC<{ at: number; dur?: number; color?: string }> = ({ at, dur = 10, color = K.amarillo }) => {
  const frame = useCurrentFrame();
  if (frame < at - 2 || frame > at + dur) return null;
  const x = interpolate(frame, [at - 2, at + dur], [120, -120], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  return (
    <AbsoluteFill style={{ overflow: "hidden" }}>
      <div style={{ position: "absolute", inset: "0 -20%", background: color, transform: `translateX(${x}%) skewX(-12deg)` }} />
    </AbsoluteFill>
  );
};

/** Copos cayendo con viento: el frío de Malargüe. */
export const Nieve: React.FC<{ cantidad?: number; viento?: number }> = ({ cantidad = 70, viento = 3 }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  return (
    <AbsoluteFill style={{ overflow: "hidden", pointerEvents: "none" }}>
      {Array.from({ length: cantidad }).map((_, i) => {
        const r = 3 + random(`nr${i}`) * 7;
        const v = 2 + random(`nv${i}`) * 5;
        const y = (random(`ny${i}`) * height + frame * v) % (height + 40) - 20;
        const x = (((random(`nx${i}`) * width + frame * viento + Math.sin(frame / 12 + i) * 20) % width) + width) % width;
        return <div key={i} style={{ position: "absolute", left: x, top: y, width: r, height: r, borderRadius: "50%", background: "rgba(255,255,255,0.8)", filter: "blur(1px)" }} />;
      })}
    </AbsoluteFill>
  );
};
