import React from "react";
import { AbsoluteFill, interpolate, useCurrentFrame } from "remotion";
import { EXPO } from "../anim";
import { Fondo, FONDOS, K } from "./tokens";

/**
 * Fondo de una escena. Un solo color plano, como en la landing: negro casi
 * siempre, amarillo para los golpes de efecto, gris claro cuando hay que
 * mostrar la app.
 *
 * La "cámara viva" es un zoom lentísimo (1 → 1.04 en toda la escena). No se
 * nota, pero sin eso el cuadro se siente muerto.
 */
export const Escena: React.FC<{
  fondo?: Fondo;
  children: React.ReactNode;
  /** Duración de la escena, para el zoom. */
  dur?: number;
  /** Trama de puntitos del hero de la landing. */
  trama?: boolean;
  camara?: boolean;
}> = ({ fondo = "negro", children, dur = 120, trama = true, camara = true }) => {
  const frame = useCurrentFrame();
  const t = FONDOS[fondo];
  const zoom = camara ? interpolate(frame, [0, dur], [1, 1.04], { extrapolateRight: "clamp" }) : 1;

  return (
    <AbsoluteFill style={{ background: t.bg, color: t.fg, overflow: "hidden" }}>
      {trama && fondo === "negro" ? (
        <AbsoluteFill
          style={{
            backgroundImage: "radial-gradient(rgba(255,255,255,0.055) 2px, transparent 2px)",
            backgroundSize: "44px 44px",
          }}
        />
      ) : null}
      <AbsoluteFill style={{ scale: String(zoom) }}>{children}</AbsoluteFill>
    </AbsoluteFill>
  );
};

/**
 * La ruta amarilla de la landing: una línea punteada que corre por el costado
 * izquierdo y se va "pintando" a medida que avanza la escena. Es el motivo
 * gráfico que identifica a MODO YA.
 */
export const Ruta: React.FC<{ x?: number; desde?: number; dur?: number; paradas?: number[] }> = ({
  x = 54,
  desde = 0,
  dur = 90,
  paradas = [],
}) => {
  const frame = useCurrentFrame();
  const avance = interpolate(frame, [desde, desde + dur], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: EXPO,
  });

  return (
    <AbsoluteFill>
      {/* la ruta apagada, punteada */}
      <div
        style={{
          position: "absolute",
          left: x,
          top: 0,
          bottom: 0,
          width: 8,
          background: `repeating-linear-gradient(180deg, rgba(245,197,24,0.45) 0 18px, transparent 18px 36px)`,
        }}
      />
      {/* la parte ya recorrida, maciza */}
      <div
        style={{
          position: "absolute",
          left: x,
          top: 0,
          height: `${avance * 100}%`,
          width: 8,
          background: K.amarillo,
          borderRadius: 8,
          boxShadow: `0 0 26px rgba(245,197,24,0.55)`,
        }}
      />
      {paradas.map((p, i) => {
        const alcanzada = avance * 1920 >= p;
        return (
          <div
            key={i}
            style={{
              position: "absolute",
              left: x + 4,
              top: p,
              translate: "-50% -50%",
              width: 34,
              height: 34,
              borderRadius: "50% 50% 50% 0",
              rotate: "-45deg",
              background: alcanzada ? K.amarillo : K.negro3,
              border: `3px solid ${K.amarillo}`,
              boxShadow: alcanzada ? "0 0 22px rgba(245,197,24,0.7)" : "none",
              scale: alcanzada ? "1.12" : "1",
            }}
          />
        );
      })}
    </AbsoluteFill>
  );
};

/**
 * Las tres rayitas de velocidad de la landing (`.speed`): el gesto de "YA".
 * Se dibujan de derecha a izquierda, en largos distintos.
 */
export const Velocidad: React.FC<{ at?: number; color?: string; w?: number; gap?: number }> = ({
  at = 0,
  color = K.amarillo,
  w = 96,
  gap = 13,
}) => {
  const frame = useCurrentFrame();
  const largos = [1, 0.62, 0.84];
  return (
    <div style={{ display: "flex", flexDirection: "column", gap, alignItems: "flex-end" }}>
      {largos.map((l, i) => {
        const p = interpolate(frame, [at + i * 2, at + i * 2 + 9], [0, 1], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
          easing: EXPO,
        });
        return <i key={i} style={{ display: "block", height: 9, borderRadius: 9, background: color, width: w * l * p }} />;
      })}
    </div>
  );
};

/**
 * Transición entre escenas: una banda de color que barre el cuadro de arriba
 * abajo y tapa el corte.
 *
 * Es un barrido y no un flash a pantalla completa a propósito: un destello
 * blanco de varios fotogramas, repetido en cada corte, es desagradable de
 * mirar en el celular y además es justo lo que hay que evitar por
 * fotosensibilidad.
 */
export const Golpe: React.FC<{ at: number; dur?: number; color?: string }> = ({
  at,
  dur = 12,
  color = K.amarillo,
}) => {
  const frame = useCurrentFrame();
  if (frame < at - 2 || frame > at + dur) return null;
  // De -120% (arriba, fuera) a 120% (abajo, fuera). En el medio tapa todo.
  const y = interpolate(frame, [at - 2, at + dur], [-120, 120], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: EXPO,
  });
  return (
    <AbsoluteFill style={{ overflow: "hidden" }}>
      <div
        style={{
          position: "absolute",
          inset: "-10% 0",
          background: color,
          translate: `0 ${y}%`,
        }}
      />
    </AbsoluteFill>
  );
};
