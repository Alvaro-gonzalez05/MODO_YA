import React from "react";
import { interpolate, useCurrentFrame, useVideoConfig } from "remotion";
import { EXPO, pop } from "../anim";
import { K, UI } from "./tokens";

/**
 * Burbuja de chat. Es el "antes" de los dos reels: el ida y vuelta que hoy
 * reemplaza a la app (el grupo de WhatsApp para decidir qué pedir, o el local
 * tomando pedidos a mano).
 */
export const Burbuja: React.FC<{
  texto: string;
  at: number;
  mia?: boolean;
  hora?: string;
  w?: number;
}> = ({ texto, at, mia = false, hora, w = 620 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 14, 0.55);
  return (
    <div
      style={{
        display: "flex",
        justifyContent: mia ? "flex-end" : "flex-start",
        opacity: t,
        translate: `${(mia ? 1 : -1) * (1 - t) * 50}px 0`,
        scale: String(0.9 + 0.1 * t),
      }}
    >
      <div
        style={{
          maxWidth: w,
          padding: "20px 26px",
          borderRadius: 30,
          borderBottomRightRadius: mia ? 8 : 30,
          borderBottomLeftRadius: mia ? 30 : 8,
          background: mia ? K.amarillo : "rgba(255,255,255,0.09)",
          color: mia ? K.negro : K.blanco,
          fontFamily: UI,
          fontSize: 34,
          lineHeight: 1.3,
          position: "relative",
        }}
      >
        {texto}
        {hora ? (
          <span style={{ display: "block", marginTop: 6, fontSize: 22, opacity: 0.55 }}>{hora}</span>
        ) : null}
      </div>
    </div>
  );
};

/** Notificación del sistema, la del celular. Para la pila de pedidos sueltos. */
export const Aviso: React.FC<{
  app: string;
  texto: string;
  at: number;
  x?: number;
  y?: number;
  /** Qué icono y color lleva: cada canal se reconoce de un vistazo. */
  canal?: "whatsapp" | "llamada" | "instagram";
}> = ({ app, texto, at, x = 0, y = 0, canal = "whatsapp" }) => {
  const ICONOS = {
    whatsapp: { fondo: "#25D366", signo: "💬" },
    llamada: { fondo: "#2E8BF0", signo: "📞" },
    instagram: { fondo: "#C13584", signo: "📷" },
  } as const;
  const icono = ICONOS[canal];
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 15, 0.6);
  return (
    <div
      style={{
        display: "flex",
        gap: 18,
        alignItems: "center",
        padding: "22px 26px",
        borderRadius: 26,
        background: "rgba(255,255,255,0.1)",
        backdropFilter: "blur(10px)",
        border: "2px solid rgba(255,255,255,0.12)",
        opacity: t,
        transform: `translate(${x}px, ${y + (1 - t) * -40}px) scale(${0.92 + 0.08 * t})`,
      }}
    >
      <div
        style={{
          width: 58,
          height: 58,
          borderRadius: 16,
          background: icono.fondo,
          display: "grid",
          placeItems: "center",
          fontSize: 30,
          flex: "0 0 auto",
        }}
      >
        {icono.signo}
      </div>
      <div>
        <div style={{ fontFamily: UI, fontWeight: 600, fontSize: 25, color: "rgba(255,255,255,0.65)" }}>{app}</div>
        <div style={{ fontFamily: UI, fontSize: 30, color: K.blanco }}>{texto}</div>
      </div>
    </div>
  );
};

/** Reloj que corre: el tiempo que se pierde decidiendo. */
export const Reloj: React.FC<{ at: number; desde: number; hasta: number; dur: number; size?: number }> = ({
  at,
  desde,
  hasta,
  dur,
  size = 150,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 14, 0.7);
  const n = Math.round(
    interpolate(frame, [at + 4, at + 4 + dur], [desde, hasta], {
      extrapolateLeft: "clamp",
      extrapolateRight: "clamp",
      easing: EXPO,
    }),
  );
  return (
    <div style={{ display: "flex", alignItems: "baseline", gap: 14, opacity: t, scale: String(0.86 + 0.14 * t) }}>
      <span
        style={{
          fontFamily: "Archivo, sans-serif",
          fontStyle: "italic",
          fontWeight: 900,
          fontVariationSettings: '"wdth" 125',
          fontSize: size,
          color: K.amarillo,
          lineHeight: 0.9,
        }}
      >
        {n}
      </span>
      <span style={{ fontFamily: UI, fontWeight: 600, fontSize: size * 0.3, color: "rgba(255,255,255,0.6)" }}>minutos</span>
    </div>
  );
};
