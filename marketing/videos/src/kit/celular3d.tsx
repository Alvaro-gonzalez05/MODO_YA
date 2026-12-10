import React from "react";
import { AbsoluteFill, Img, interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import mano from "../mapa/mano.json";
import { EXPO, pop } from "../anim";
import { K, UI } from "./tokens";

/*
 * Pantallas reales de la app (public/app, las capturas de la ficha de Play,
 * 432×768) metidas en un celular 3D que gira, o en una mano que lo agarra.
 *
 * Todas las coordenadas de toques, parches y capas van en píxeles de la
 * captura (432 de ancho): así se leen directo sobre la imagen.
 */

export const CAPTURA = { w: 432, h: 768 } as const;

/** Una pantalla y desde qué fotograma se ve. Entra deslizándose desde la derecha. */
export type Paso = {
  src: string;
  desde: number;
  /** Tapar algo de la captura (el nombre de la cuenta de prueba, por ejemplo). */
  parches?: Parche[];
};
export type Parche = { x: number; y: number; w: number; h: number; texto?: string; size?: number; fondo?: string; color?: string; peso?: number; redondo?: boolean; radio?: number; centrado?: boolean; desde?: number };
export type Toque = { x: number; y: number; at: number };
export type Capa = { x: number; y: number; w: number; h: number; at: number; hasta?: number; z?: number };

/**
 * La pantalla: captura ajustada al ancho, con barra de estado arriba y blanco
 * abajo si el celular es más alargado que la captura (la app es blanca, no se
 * nota). Encima, los toques (círculo que se expande) y lo que se pase de hijo.
 */
export const Pantalla: React.FC<{ w: number; h: number; pasos: Paso[]; toques?: Toque[]; children?: React.ReactNode }> = ({ w, h, pasos, toques = [], children }) => {
  const frame = useCurrentFrame();
  const k = w / CAPTURA.w;
  const alto = CAPTURA.h * k;
  const barra = Math.max(26 * k, (h - alto) * 0.45);
  const actual = [...pasos].reverse().find((p) => frame >= p.desde) ?? pasos[0];
  const i = pasos.indexOf(actual);
  const anterior = i > 0 ? pasos[i - 1] : null;
  const entra = interpolate(frame, [actual.desde, actual.desde + 12], [anterior ? 1 : 0, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });

  const captura = (p: Paso, dx: number) => (
    <div style={{ position: "absolute", left: dx, top: barra, width: w, height: alto }}>
      <Img src={staticFile(p.src)} style={{ width: "100%", height: "100%" }} />
      {(p.parches ?? []).map((q, j) =>
        frame >= (q.desde ?? -Infinity) ? (
          <div
            key={j}
            style={{
              position: "absolute",
              left: q.x * k,
              top: q.y * k,
              width: q.w * k,
              height: q.h * k,
              background: q.fondo ?? "#FFFFFF",
              borderRadius: q.redondo ? "50%" : (q.radio ?? 4) * k,
              display: "flex",
              alignItems: "center",
              justifyContent: q.redondo || q.centrado ? "center" : "flex-start",
              fontFamily: UI,
              fontWeight: q.peso ?? 700,
              fontSize: (q.size ?? 26) * k,
              color: q.color ?? "#141414",
              whiteSpace: "nowrap",
            }}
          >
            {q.texto}
          </div>
        ) : null,
      )}
    </div>
  );

  return (
    <div style={{ position: "relative", width: w, height: h, background: "#FFFFFF", overflow: "hidden" }}>
      {anterior && entra > 0 ? captura(anterior, -w * (1 - entra) * 0.35) : null}
      {captura(actual, w * entra)}
      {/* barra de estado */}
      <div style={{ position: "absolute", left: 0, right: 0, top: 0, height: barra, display: "flex", alignItems: "center", justifyContent: "space-between", padding: `0 ${22 * k}px`, fontFamily: UI, fontWeight: 600, fontSize: 15 * k, color: "#141414" }}>
        <span>21:40</span>
        <span style={{ letterSpacing: 2 }}>▮▮▮ ◔</span>
      </div>
      {toques.map((t, j) => {
        const p = interpolate(frame, [t.at, t.at + 14], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
        if (frame < t.at || frame > t.at + 16) return null;
        return (
          <div
            key={j}
            style={{
              position: "absolute",
              left: t.x * k,
              top: barra + t.y * k,
              width: 70 * k,
              height: 70 * k,
              translate: "-50% -50%",
              borderRadius: "50%",
              background: "rgba(245,197,24,0.45)",
              border: `${3 * k}px solid ${K.amarillo}`,
              scale: String(0.4 + p * 1.2),
              opacity: 1 - p,
            }}
          />
        );
      })}
      {children}
    </div>
  );
};

/** Dónde cae un punto de la captura dentro de la pantalla (para poner cosas encima). */
export const enPantalla = (w: number, h: number, x: number, y: number) => {
  const k = w / CAPTURA.w;
  const barra = Math.max(26 * k, (h - CAPTURA.h * k) * 0.45);
  return { left: x * k, top: barra + y * k };
};

export type Movimiento = { rx?: number; ry?: number; rz?: number; x?: number; y?: number; s?: number };

/** Medidas de la pantalla del <Celular3D> de cierto ancho (para ubicar cosas con enPantalla). */
export const pantallaDeCelular = (ancho = 560) => {
  const borde = ancho * 0.035;
  const w = ancho - borde * 2;
  return { w, h: w * (CAPTURA.h / CAPTURA.w) + w * 0.12, borde };
};

/**
 * Celular 3D de verdad: cuerpo con espesor (capas apiladas), frente con la
 * pantalla y dorso amarillo con el logo. Gira entero: `mov(frame)` devuelve
 * la rotación, la posición y la escala de cada fotograma.
 *
 * `capas`: pedazos de la pantalla que se despegan hacia adelante ("vista
 * explotada"), para mostrar las partes de la app.
 */
export const Celular3D: React.FC<{
  mov: (frame: number) => Movimiento;
  pasos: Paso[];
  toques?: Toque[];
  capas?: Capa[];
  ancho?: number;
  /** El dorso lleva el logo de MODO YA o el de MODO YA Riders. */
  riders?: boolean;
  children?: React.ReactNode;
}> = ({ mov, pasos, toques, capas = [], ancho = 560, riders = false, children }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const m = { rx: 0, ry: 0, rz: 0, x: 0, y: 0, s: 1, ...mov(frame) };
  const { w, h, borde } = pantallaDeCelular(ancho);
  const alto = h + borde * 2;
  const radio = ancho * 0.13;
  const espesor = ancho * 0.07;
  const N = 14;
  // reflejo que barre la pantalla según hacia dónde mira el celular
  const brillo = ((((m.ry % 360) + 540) % 360) - 180) / 90;

  const cara: React.CSSProperties = { position: "absolute", inset: 0, borderRadius: radio, backfaceVisibility: "hidden" };

  return (
    <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", perspective: 2600 }}>
      <div
        style={{
          width: ancho,
          height: alto,
          position: "relative",
          transformStyle: "preserve-3d",
          transform: `translate(${m.x}px, ${m.y}px) scale(${m.s}) rotateX(${m.rx}deg) rotateY(${m.ry}deg) rotateZ(${m.rz}deg)`,
        }}
      >
        {/* el canto: capas apiladas del espesor del celular */}
        {Array.from({ length: N }).map((_, i) => (
          <div
            key={i}
            style={{
              position: "absolute",
              inset: 0,
              borderRadius: radio,
              background: i === 0 || i === N - 1 ? "#2A2A2E" : "#1B1B1F",
              transform: `translateZ(${-espesor / 2 + (espesor * i) / (N - 1)}px)`,
              boxShadow: "inset 0 0 0 2px rgba(255,255,255,0.06)",
            }}
          />
        ))}

        {/* frente */}
        <div style={{ ...cara, background: "#0B0B0D", transform: `translateZ(${espesor / 2 + 0.5}px)`, padding: borde, boxShadow: "inset 0 0 0 2px rgba(255,255,255,0.12)" }}>
          <div style={{ width: w, height: h, borderRadius: radio - borde, overflow: "hidden", position: "relative" }}>
            <Pantalla w={w} h={h} pasos={pasos} toques={toques}>
              {children}
            </Pantalla>
            <div
              style={{
                position: "absolute",
                inset: 0,
                background: `linear-gradient(115deg, transparent ${30 + brillo * 30}%, rgba(255,255,255,0.28) ${40 + brillo * 30}%, transparent ${52 + brillo * 30}%)`,
                pointerEvents: "none",
              }}
            />
          </div>
          {/* la isla de la cámara */}
          <div style={{ position: "absolute", top: borde + w * 0.03, left: "50%", translate: "-50% 0", width: w * 0.28, height: w * 0.07, borderRadius: 99, background: "#0B0B0D" }} />
        </div>

        {/* dorso: amarillo con el logo */}
        <div style={{ ...cara, background: `linear-gradient(160deg, ${K.amarillo2}, ${K.amarillo} 55%, #D9A90E)`, transform: `rotateY(180deg) translateZ(${espesor / 2 + 0.5}px)`, display: "flex", alignItems: "center", justifyContent: "center" }}>
          <div style={{ position: "absolute", top: ancho * 0.07, left: ancho * 0.07, width: ancho * 0.34, height: ancho * 0.34, borderRadius: ancho * 0.08, background: "rgba(10,10,10,0.88)", display: "grid", gridTemplateColumns: "1fr 1fr", padding: ancho * 0.04, gap: ancho * 0.03 }}>
            {[0, 1, 2].map((i) => (
              <div key={i} style={{ borderRadius: "50%", background: "radial-gradient(#3a3a44, #050505 70%)", border: "3px solid #2a2a2a" }} />
            ))}
          </div>
          <Img src={staticFile(riders ? "marca/logo-riders.png" : "marca/logo.png")} style={{ width: ancho * 0.62, marginTop: ancho * 0.3, filter: "drop-shadow(0 6px 10px rgba(0,0,0,0.25))" }} />
        </div>

        {/* la vista explotada: pedazos de la pantalla que salen hacia adelante */}
        {capas.map((c, i) => {
          const t = pop(frame, fps, c.at, 14, 0.8);
          const vuelve = c.hasta !== undefined ? interpolate(frame, [c.hasta, c.hasta + 12], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO }) : 1;
          const p = frame < c.at ? 0 : t * vuelve;
          if (p <= 0.001) return null;
          const pos = enPantalla(w, h, c.x, c.y);
          const k = w / CAPTURA.w;
          const actual = [...pasos].reverse().find((q) => frame >= q.desde) ?? pasos[0];
          return (
            <div
              key={i}
              style={{
                position: "absolute",
                left: borde + pos.left,
                top: borde + pos.top,
                width: c.w * k,
                height: c.h * k,
                borderRadius: 14 * k,
                overflow: "hidden",
                transform: `translateZ(${espesor / 2 + 2 + p * (c.z ?? 160)}px) scale(${1 + p * 0.08})`,
                boxShadow: `0 ${30 * p}px ${60 * p}px rgba(0,0,0,${0.5 * p}), 0 0 0 ${3 * p}px ${K.amarillo}`,
                backgroundImage: `url(${staticFile(actual.src)})`,
                backgroundSize: `${CAPTURA.w * k}px ${CAPTURA.h * k}px`,
                backgroundPosition: `${-c.x * k}px ${-c.y * k}px`,
              }}
            />
          );
        })}
      </div>
    </AbsoluteFill>
  );
};

/**
 * La mano que agarra el celular (foto generada, pantalla recortada). Atrás de
 * la mano va la pantalla real, encajada en el hueco.
 */
export const Mano: React.FC<{
  pasos: Paso[];
  toques?: Toque[];
  /** Alto de la imagen en px. */
  alto?: number;
  mov?: (frame: number) => Movimiento;
  children?: React.ReactNode;
}> = ({ pasos, toques, alto = 1920, mov = () => ({}), children }) => {
  const frame = useCurrentFrame();
  const m = { rz: 0, x: 0, y: 0, s: 1, ...mov(frame) };
  const ancho = alto * mano.aspecto;
  const sw = mano.w * ancho;
  const sh = mano.h * alto;
  return (
    <AbsoluteFill style={{ justifyContent: "center", alignItems: "center" }}>
      <div style={{ position: "relative", width: ancho, height: alto, transform: `translate(${m.x}px, ${m.y}px) rotate(${m.rz}deg) scale(${m.s})` }}>
        <div style={{ position: "absolute", left: mano.x * ancho, top: mano.y * alto, width: sw, height: sh, borderRadius: sw * 0.1, overflow: "hidden" }}>
          <Pantalla w={sw} h={sh} pasos={pasos} toques={toques}>
            {children}
          </Pantalla>
        </div>
        <Img src={staticFile("ia/mano-celular.png")} style={{ position: "absolute", inset: 0, width: "100%", height: "100%" }} />
      </div>
    </AbsoluteFill>
  );
};

/** Medidas de la pantalla dentro de la mano, para ubicar cosas encima con enPantalla(). */
export const pantallaDeMano = (alto = 1920) => ({ w: mano.w * alto * mano.aspecto, h: mano.h * alto });

/** El dedo que entra, toca y se va. (x, y) es donde toca, en px del cuadro. */
export const Dedo: React.FC<{ x: number; y: number; at: number; size?: number }> = ({ x, y, at, size = 560 }) => {
  const frame = useCurrentFrame();
  const entra = interpolate(frame, [at - 14, at], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  const sale = interpolate(frame, [at + 6, at + 20], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing2 });
  if (frame < at - 14 || frame > at + 22) return null;
  const aprieta = frame >= at && frame < at + 5 ? 0.94 : 1;
  // La punta del dedo está arriba al ~45% del ancho de la imagen.
  return (
    <div
      style={{
        position: "absolute",
        left: x - size * 0.45,
        top: y - size * 0.1,
        width: size,
        height: size,
        transform: `translateY(${(entra + sale) * 700}px) scale(${aprieta})`,
        transformOrigin: "45% 10%",
        filter: "drop-shadow(0 30px 40px rgba(0,0,0,0.5))",
      }}
    >
      <Img src={staticFile("ia/dedo.png")} style={{ width: "100%", height: "100%" }} />
    </div>
  );
};

const Easing2 = (t: number) => t * t;
