import React from "react";
import { AbsoluteFill, Img, interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { EXPO, pop } from "../anim";
import { Sfx } from "../sound";
import { Lineas } from "./ritmo";
import { K, SEGURO, titulo, UI } from "./tokens";

/**
 * Cierre de marca, igual en todos los reels: el logo oficial (el pin con la
 * moto) cae y rebota, la frase de la pieza y la llamada a la acción — por
 * encima de los 430 px que tapa la interfaz de Instagram.
 *
 * Es el logo de verdad (packages/my_ui/assets/branding) y no el logotipo en
 * letras: con letras de 168 px "MODO YA" no entraba en 1080 de ancho y se
 * cortaba a los costados.
 */
export const Cierre: React.FC<{ frase: string; cta: string; at?: number; riders?: boolean }> = ({ frase, cta, at = 0, riders = false }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const logo = pop(frame, fps, at, 9, 0.8);
  const flote = Math.sin((frame - at) / 18) * 8;
  const linea = interpolate(frame, [at + 12, at + 26], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  const pie = interpolate(frame, [at + 20, at + 34], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  const brillo = 0.5 + 0.5 * Math.sin((frame - at) / 10);

  return (
    <AbsoluteFill>
      <Sfx name="whooshLong" at={at - 6} volume={0.45} />
      <Sfx name="impact" at={at + 5} volume={0.55} />
      <Sfx name="success" at={at + 20} volume={0.35} />
      <Lineas cantidad={14} opacidad={0.28} desde={at} />
      <AbsoluteFill
        style={{
          justifyContent: "center",
          alignItems: "center",
          paddingTop: SEGURO.arriba - 40,
          paddingBottom: SEGURO.abajo - 60,
          gap: 40,
        }}
      >
        <div
          style={{
            position: "absolute",
            width: 1000,
            height: 1000,
            borderRadius: "50%",
            background: `radial-gradient(rgba(245,197,24,${0.18 + brillo * 0.08}), transparent 62%)`,
            opacity: logo,
          }}
        />

        <Img
          src={staticFile(riders ? "marca/logo-riders.png" : "marca/logo.png")}
          style={{
            width: 600,
            opacity: Math.min(1, logo * 1.5),
            // cae desde arriba y rebota
            transform: `translateY(${(1 - logo) * -420 + flote}px) scale(${0.7 + 0.3 * logo}) rotate(${(1 - logo) * -12}deg)`,
            filter: "drop-shadow(0 30px 50px rgba(0,0,0,0.6))",
          }}
        />

        <div
          style={{
            fontFamily: UI,
            fontWeight: 600,
            fontSize: 48,
            lineHeight: 1.25,
            color: "rgba(255,255,255,0.9)",
            textAlign: "center",
            maxWidth: 860,
            opacity: linea,
            translate: `0 ${(1 - linea) * 18}px`,
          }}
        >
          {frase}
        </div>

        <div
          style={{
            padding: "24px 52px",
            borderRadius: 999,
            background: K.amarillo,
            color: K.negro,
            opacity: pie,
            scale: String((0.92 + 0.08 * pie) * (1 + 0.025 * brillo)),
            boxShadow: `0 18px ${36 + brillo * 24}px rgba(245,197,24,0.4)`,
            ...titulo(44, 112, 800),
          }}
        >
          {cta}
        </div>

        <div style={{ fontFamily: UI, fontSize: 32, color: "rgba(255,255,255,0.45)", opacity: pie }}>Malargüe, Mendoza · modoya.app</div>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};
