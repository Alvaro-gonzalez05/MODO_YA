import React from "react";
import { Easing, Img, interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import mapa from "../mapa/malargue.json";
import { EXPO, pop } from "../anim";
import { K, UI } from "./tokens";

/*
 * El mapa de Malargüe con las calles de verdad (OpenStreetMap, ver
 * scripts/mapa_osm.mjs) y la moto de la marca recorriéndolo. Es el gesto
 * central de MODO YA: "seguilo en vivo".
 *
 * Todo se dibuja en las unidades del mapa (≈1000×940) y una cámara (escala +
 * traslado) lo lleva al cuadro. Los grosores se dividen por la escala para que
 * se vean igual con cualquier zoom.
 */

export type Recorrido = keyof typeof mapa.recorridos;
type P = [number, number];

const largoAcumulado = (ps: P[]) => {
  const l = [0];
  for (let i = 1; i < ps.length; i++) l.push(l[i - 1] + Math.hypot(ps[i][0] - ps[i - 1][0], ps[i][1] - ps[i - 1][1]));
  return l;
};

/** Punto a la fracción `p` del largo del recorrido, y hacia dónde va (para dar vuelta la moto). */
const sobreElCamino = (ps: P[], l: number[], p: number) => {
  const obj = l[l.length - 1] * Math.min(1, Math.max(0, p));
  let i = 1;
  while (i < ps.length - 1 && l[i] < obj) i++;
  const k = l[i] === l[i - 1] ? 0 : (obj - l[i - 1]) / (l[i] - l[i - 1]);
  return { x: ps[i - 1][0] + (ps[i][0] - ps[i - 1][0]) * k, y: ps[i - 1][1] + (ps[i][1] - ps[i - 1][1]) * k, dx: ps[i][0] - ps[i - 1][0] };
};

const d = (ps: number[][]) => "M" + ps.map((p) => `${p[0]} ${p[1]}`).join("L");

export const MapaMalargue: React.FC<{
  recorrido: Recorrido;
  /** Fotograma en que la moto arranca, y cuánto tarda en llegar. */
  desde: number;
  dur: number;
  /** Fotograma en que se empieza a dibujar el mapa. */
  at?: number;
  /** 1 = el mapa entero de ancho. Puede variar con el tiempo. */
  zoom?: number | ((frame: number) => number);
  /** 0 = la cámara mira el recorrido entero; 1 = va pegada a la moto. */
  sigue?: number | ((frame: number) => number);
  etiquetas?: string[];
  ancho?: number;
  alto?: number;
  /** A pie: línea blanca punteada y una persona en vez de la moto. */
  aPie?: boolean;
  /** Nombres de las avenidas. */
  nombres?: boolean;
  /** El mismo recorrido, de atrás para adelante (la vuelta). */
  alReves?: boolean;
}> = ({ recorrido, desde, dur, at = 0, zoom = 1, sigue = 0, etiquetas = [], ancho = 1080, alto = 1920, aPie = false, nombres = false, alReves = false }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const original = mapa.recorridos[recorrido];
  const ps = (alReves ? [...original.p].reverse() : original.p) as P[];
  const r = { paradas: alReves ? original.paradas.map((i) => ps.length - 1 - i).reverse() : original.paradas };
  const l = largoAcumulado(ps);

  const p = interpolate(frame, [desde, desde + dur], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: aPie ? Easing.linear : Easing.inOut(Easing.cubic),
  });
  const moto = sobreElCamino(ps, l, p);

  // la cámara
  const xs = ps.map((q) => q[0]);
  const ys = ps.map((q) => q[1]);
  const centro = { x: (Math.min(...xs) + Math.max(...xs)) / 2, y: (Math.min(...ys) + Math.max(...ys)) / 2 };
  const z = typeof zoom === "function" ? zoom(frame) : zoom;
  const sg = typeof sigue === "function" ? sigue(frame) : sigue;
  const s = (ancho / mapa.W) * z;
  const cx = centro.x + (moto.x - centro.x) * sg;
  const cy = centro.y + (moto.y - centro.y) * sg;
  const aPantalla = (x: number, y: number) => ({ left: ancho / 2 + (x - cx) * s, top: alto / 2 + (y - cy) * s });

  const aparece = interpolate(frame, [at, at + 24], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  const motoPos = aPantalla(moto.x, moto.y);
  const llego = frame >= desde + dur;

  return (
    <div style={{ position: "relative", width: ancho, height: alto, overflow: "hidden" }}>
      <svg width={ancho} height={alto} style={{ position: "absolute", inset: 0 }}>
        <g transform={`translate(${ancho / 2 - cx * s} ${alto / 2 - cy * s}) scale(${s})`}>
          {mapa.calles.map((c, i) => (
            // Las calles se "encienden" en cascada: el mapa se arma solo.
            <path
              key={i}
              d={d(c.p)}
              fill="none"
              stroke={c.n === 3 ? "rgba(255,255,255,0.34)" : c.n === 2 ? "rgba(255,255,255,0.22)" : "rgba(255,255,255,0.12)"}
              strokeWidth={(c.n === 3 ? 7 : c.n === 2 ? 5 : 3) / s}
              strokeLinecap="round"
              strokeLinejoin="round"
              pathLength={1}
              strokeDasharray={1}
              strokeDashoffset={1 - interpolate(aparece, [((i % 40) / 40) * 0.5, ((i % 40) / 40) * 0.5 + 0.5], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" })}
            />
          ))}
          {/* el recorrido: apagado de fondo y encendido a la par de la moto */}
          <path d={d(ps)} fill="none" stroke={aPie ? "rgba(255,255,255,0.18)" : "rgba(245,197,24,0.22)"} strokeWidth={12 / s} strokeLinecap="round" strokeLinejoin="round" opacity={aparece} />
          <path
            d={d(ps)}
            fill="none"
            stroke={aPie ? K.blanco : K.amarillo}
            strokeWidth={12 / s}
            strokeLinecap="round"
            strokeLinejoin="round"
            pathLength={1}
            strokeDasharray={1}
            strokeDashoffset={1 - p}
            style={aPie ? undefined : { filter: `drop-shadow(0 0 ${10 / s}px rgba(245,197,24,0.9))` }}
          />
        </g>
      </svg>

      {nombres
        ? mapa.calles
            .filter((c) => c.n === 3 && c.nombre && c.p.length > 3)
            .filter((c, i, a) => a.findIndex((x) => x.nombre?.split(" (")[0] === c.nombre?.split(" (")[0]) === i)
            .map((c, i) => {
              const m = c.p[Math.floor(c.p.length / 2)];
              const q = aPantalla(m[0], m[1]);
              return (
                <div
                  key={i}
                  style={{
                    position: "absolute",
                    ...q,
                    translate: "-50% -50%",
                    fontFamily: UI,
                    fontSize: 24,
                    fontWeight: 600,
                    letterSpacing: "0.08em",
                    textTransform: "uppercase",
                    color: "rgba(255,255,255,0.45)",
                    whiteSpace: "nowrap",
                    opacity: aparece,
                  }}
                >
                  {c.nombre?.split(" (")[0]}
                </div>
              );
            })
        : null}

      {r.paradas.map((idx, i) => {
        const q = aPantalla(ps[idx][0], ps[idx][1]);
        const ultima = i === r.paradas.length - 1;
        const alcanzada = p * l[l.length - 1] >= l[idx] - 0.5;
        const t = pop(frame, fps, at + 8 + i * 5, 12, 0.6);
        const latido = 0.5 + 0.5 * Math.sin(frame / 6);
        return (
          <React.Fragment key={i}>
            <div
              style={{
                position: "absolute",
                ...q,
                translate: "-50% -50%",
                width: 34 + latido * 30,
                height: 34 + latido * 30,
                borderRadius: "50%",
                background: ultima ? "rgba(245,197,24,0.25)" : "rgba(255,255,255,0.18)",
                opacity: t,
              }}
            />
            <div
              style={{
                position: "absolute",
                ...q,
                translate: "-50% -50%",
                width: 30,
                height: 30,
                borderRadius: "50%",
                background: alcanzada || ultima ? K.amarillo : K.blanco,
                border: `5px solid ${K.negro}`,
                scale: String(t),
              }}
            />
            {etiquetas[i] ? (
              <div
                style={{
                  position: "absolute",
                  left: q.left,
                  top: q.top - 46,
                  translate: "-50% -100%",
                  padding: "12px 22px",
                  borderRadius: 16,
                  background: ultima ? K.amarillo : K.negro3,
                  color: ultima ? K.negro : K.blanco,
                  border: ultima ? "none" : "2px solid rgba(255,255,255,0.16)",
                  fontFamily: UI,
                  fontWeight: 700,
                  fontSize: 32,
                  whiteSpace: "nowrap",
                  boxShadow: "0 12px 30px rgba(0,0,0,0.5)",
                  opacity: t,
                  scale: String(0.8 + 0.2 * t),
                }}
              >
                {etiquetas[i]}
              </div>
            ) : null}
          </React.Fragment>
        );
      })}

      {/* ODbL: los datos del mapa piden el crédito a la vista. */}
      <div style={{ position: "absolute", right: 24, bottom: Math.min(alto - 30, 470), fontFamily: UI, fontSize: 18, color: "rgba(255,255,255,0.4)", opacity: aparece }}>
        Mapa © OpenStreetMap
      </div>

      {/* la moto (el pin de la marca) o la persona a pie */}
      <div
        style={{
          position: "absolute",
          ...motoPos,
          translate: "-50% -82%",
          width: aPie ? 96 : 170,
          opacity: aparece,
          scale: String(llego ? 1 + 0.08 * Math.max(0, 1 - (frame - desde - dur) / 8) : 1),
        }}
      >
        {aPie ? (
          <div style={{ fontSize: 84, textAlign: "center", transform: `scaleX(${moto.dx < 0 ? 1 : -1})`, filter: "drop-shadow(0 8px 14px rgba(0,0,0,0.6))" }}>🚶</div>
        ) : (
          <Img
            src={staticFile("marca/pin-moto.png")}
            style={{
              width: "100%",
              // El dibujo mira a la derecha: si va para la izquierda, se espeja.
              transform: `scaleX(${moto.dx < -0.5 ? -1 : 1}) rotate(${Math.sin(frame / 3) * 1.5}deg)`,
              filter: "drop-shadow(0 14px 22px rgba(0,0,0,0.65)) drop-shadow(0 0 18px rgba(245,197,24,0.45))",
            }}
          />
        )}
      </div>
    </div>
  );
};

/** Chip de tiempo estimado que va bajando mientras la moto avanza. */
export const Eta: React.FC<{ desde: number; dur: number; minutos: number; at?: number }> = ({ desde, dur, minutos, at = 0 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 13, 0.6);
  const quedan = Math.ceil(interpolate(frame, [desde, desde + dur], [minutos, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }));
  return (
    <div
      style={{
        display: "inline-flex",
        alignItems: "center",
        gap: 18,
        padding: "18px 30px",
        borderRadius: 999,
        background: K.negro,
        border: `3px solid ${K.amarillo}`,
        color: K.blanco,
        fontFamily: UI,
        fontWeight: 700,
        fontSize: 40,
        opacity: t,
        scale: String(0.85 + 0.15 * t),
        boxShadow: "0 14px 40px rgba(0,0,0,0.55)",
      }}
    >
      <span style={{ color: K.amarillo }}>●</span>
      {quedan > 0 ? `Llega en ${quedan} min` : "¡Llegó!"}
    </div>
  );
};
