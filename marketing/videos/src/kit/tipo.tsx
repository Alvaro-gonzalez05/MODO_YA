import React from "react";
import { interpolate, useCurrentFrame, useVideoConfig } from "remotion";
import { EXPO, pop } from "../anim";
import { Velocidad } from "./escena";
import { K, titulo, UI } from "./tokens";

/**
 * Titular cinético: entra palabra por palabra, cada una con su resorte. Es el
 * recurso que carga casi todo el peso de los reels — el mensaje tiene que
 * entenderse sin sonido.
 *
 * Lo que va entre asteriscos sale en amarillo: `"No sabés *qué pedir*"`. Se
 * marca palabra por palabra, no por par de asteriscos, porque el texto se
 * parte por espacios: en `*qué pedir*` la primera palabra abre y la segunda
 * cierra, y ninguna de las dos hace las dos cosas.
 */
export const Titular: React.FC<{
  texto: string;
  at?: number;
  size?: number;
  color?: string;
  acento?: string;
  align?: "left" | "center";
  wdth?: number;
  /** Fotogramas entre palabra y palabra. */
  paso?: number;
  maxWidth?: number;
}> = ({
  texto,
  at = 0,
  size = 112,
  color = K.blanco,
  acento = K.amarillo,
  align = "left",
  wdth = 125,
  paso = 3,
  maxWidth,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const palabras = texto.split(" ");

  return (
    <div
      style={{
        display: "flex",
        flexWrap: "wrap",
        gap: `${size * 0.1}px ${size * 0.24}px`,
        justifyContent: align === "center" ? "center" : "flex-start",
        maxWidth,
        ...titulo(size, wdth),
      }}
    >
      {palabras.map((p, i) => {
        const clave = p.includes("*");
        const t = pop(frame, fps, at + i * paso, 15, 0.6);
        return (
          <span
            key={i}
            style={{
              display: "inline-block",
              color: clave ? acento : color,
              opacity: t,
              translate: `0 ${(1 - t) * size * 0.42}px`,
              scale: String(0.84 + 0.16 * t),
            }}
          >
            {p.replace(/\*/g, "")}
          </span>
        );
      })}
    </div>
  );
};

/**
 * El logotipo: "MODO" en blanco y "YA" en amarillo con las rayitas de
 * velocidad al lado. Es exactamente el wordmark de la landing.
 */
export const Logotipo: React.FC<{ at?: number; size?: number; color?: string }> = ({
  at = 0,
  size = 120,
  color = K.blanco,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 13, 0.7);
  return (
    <div
      style={{
        display: "inline-flex",
        alignItems: "center",
        gap: size * 0.2,
        opacity: t,
        scale: String(0.88 + 0.12 * t),
        ...titulo(size, 125),
      }}
    >
      <span style={{ color }}>MODO</span>
      <span style={{ color: K.amarillo }}>YA</span>
      <Velocidad at={at + 4} w={size * 0.82} gap={size * 0.1} />
    </div>
  );
};

/** La pastilla con el puntito que late: "Malargüe · en vivo". */
export const Pastilla: React.FC<{ texto: string; at?: number; size?: number }> = ({
  texto,
  at = 0,
  size = 34,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 14, 0.6);
  const latido = 0.5 + 0.5 * Math.sin((frame - at) / 7);
  return (
    <div
      style={{
        display: "inline-flex",
        alignItems: "center",
        gap: size * 0.45,
        padding: `${size * 0.44}px ${size * 0.82}px`,
        borderRadius: 999,
        background: "rgba(245,197,24,0.13)",
        border: `2px solid rgba(245,197,24,0.5)`,
        color: K.amarillo,
        fontFamily: UI,
        fontWeight: 600,
        fontSize: size,
        opacity: t,
        scale: String(0.9 + 0.1 * t),
      }}
    >
      <span
        style={{
          width: size * 0.42,
          height: size * 0.42,
          borderRadius: "50%",
          background: K.amarillo,
          boxShadow: `0 0 ${10 + latido * 16}px rgba(245,197,24,${0.4 + latido * 0.5})`,
        }}
      />
      {texto}
    </div>
  );
};

/** Texto de apoyo, en Outfit. Entra con un fundido corto desde abajo. */
export const Bajada: React.FC<{
  texto: string;
  at?: number;
  size?: number;
  color?: string;
  maxWidth?: number;
  align?: "left" | "center";
}> = ({ texto, at = 0, size = 42, color = "rgba(255,255,255,0.78)", maxWidth = 880, align = "left" }) => {
  const frame = useCurrentFrame();
  const t = interpolate(frame, [at, at + 12], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: EXPO,
  });
  return (
    <p
      style={{
        margin: 0,
        fontFamily: UI,
        fontWeight: 400,
        fontSize: size,
        lineHeight: 1.36,
        color,
        maxWidth,
        textAlign: align,
        opacity: t,
        translate: `0 ${(1 - t) * 18}px`,
      }}
    >
      {texto}
    </p>
  );
};

/** El botón amarillo de la app, por si hay que mostrarlo "apretándose". */
export const Boton: React.FC<{ texto: string; at?: number; size?: number; apreta?: number }> = ({
  texto,
  at = 0,
  size = 46,
  apreta,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 13, 0.6);
  const golpe = apreta !== undefined && frame >= apreta && frame < apreta + 6 ? 0.94 : 1;
  return (
    <div
      style={{
        display: "inline-flex",
        alignItems: "center",
        justifyContent: "center",
        padding: `${size * 0.56}px ${size * 1.2}px`,
        borderRadius: 999,
        background: K.amarillo,
        color: K.negro,
        fontFamily: "Archivo, sans-serif",
        fontStyle: "italic",
        fontWeight: 800,
        fontSize: size,
        fontVariationSettings: '"wdth" 112',
        boxShadow: "0 14px 34px rgba(245,197,24,0.34)",
        opacity: t,
        scale: String((0.9 + 0.1 * t) * golpe),
      }}
    >
      {texto}
    </div>
  );
};
