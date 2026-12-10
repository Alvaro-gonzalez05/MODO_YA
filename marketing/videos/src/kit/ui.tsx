import React from "react";
import { Img, interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { EXPO, pop } from "../anim";
import { K, UI } from "./tokens";

/**
 * Celular con espesor. No es 3D de verdad: son dos capas con `perspective`,
 * que a esta escala se ve igual y renderiza en una fracción del tiempo.
 */
export const Celular: React.FC<{
  at?: number;
  w?: number;
  h?: number;
  rot?: number;
  children: React.ReactNode;
  /** Flota apenas, para que no parezca una captura pegada. */
  flota?: boolean;
}> = ({ at = 0, w = 560, h = 1150, rot = -9, children, flota = true }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 16, 0.9);
  const y = flota ? Math.sin((frame - at) / 26) * 10 : 0;

  return (
    <div style={{ perspective: 2200, opacity: t }}>
      <div
        style={{
          width: w,
          height: h,
          borderRadius: 62,
          background: K.negro2,
          border: `4px solid #2E2E2E`,
          padding: 14,
          transform: `rotateY(${rot}deg) rotateX(3deg) translateY(${y + (1 - t) * 70}px) scale(${0.9 + 0.1 * t})`,
          transformStyle: "preserve-3d",
          boxShadow: `0 60px 90px rgba(0,0,0,0.6), 0 0 0 2px rgba(245,197,24,0.18), 0 26px 70px rgba(245,197,24,0.14)`,
        }}
      >
        <div
          style={{
            width: "100%",
            height: "100%",
            borderRadius: 50,
            background: K.negro,
            overflow: "hidden",
            position: "relative",
          }}
        >
          {children}
        </div>
      </div>
    </div>
  );
};

/** La barra de arriba de la app: hora, nombre de la pantalla. */
export const BarraApp: React.FC<{ titulo: string }> = ({ titulo }) => (
  <div
    style={{
      padding: "34px 30px 18px",
      display: "flex",
      flexDirection: "column",
      gap: 14,
      borderBottom: `1px solid rgba(255,255,255,0.08)`,
    }}
  >
    <div style={{ display: "flex", justifyContent: "space-between", fontFamily: UI, fontSize: 21, color: "rgba(255,255,255,0.5)" }}>
      <span>21:40</span>
      <span>Malargüe</span>
    </div>
    <div
      style={{
        fontFamily: "Archivo, sans-serif",
        fontStyle: "italic",
        fontWeight: 900,
        fontVariationSettings: '"wdth" 118',
        fontSize: 40,
        color: K.blanco,
      }}
    >
      {titulo}
    </div>
  </div>
);

/** Tarjeta de un local en la lista, con su foto, su rubro y su descuento. */
export const Local: React.FC<{
  nombre: string;
  rubro: string;
  minutos: string;
  foto?: string;
  off?: string;
  at?: number;
  destacado?: boolean;
}> = ({ nombre, rubro, minutos, foto, off, at = 0, destacado }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 15, 0.6);
  return (
    <div
      style={{
        display: "flex",
        gap: 20,
        alignItems: "center",
        padding: 18,
        borderRadius: 26,
        background: destacado ? "rgba(245,197,24,0.11)" : "rgba(255,255,255,0.045)",
        border: `2px solid ${destacado ? "rgba(245,197,24,0.5)" : "rgba(255,255,255,0.07)"}`,
        opacity: t,
        translate: `${(1 - t) * 44}px 0`,
      }}
    >
      <div
        style={{
          width: 96,
          height: 96,
          borderRadius: 22,
          background: K.negro3,
          overflow: "hidden",
          flex: "0 0 auto",
          display: "grid",
          placeItems: "center",
        }}
      >
        {foto ? <Img src={staticFile(`comida/${foto}`)} style={{ width: "128%", height: "128%", objectFit: "contain" }} /> : null}
      </div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontFamily: UI, fontWeight: 600, fontSize: 32, color: K.blanco, whiteSpace: "nowrap", overflow: "hidden" }}>{nombre}</div>
        <div style={{ fontFamily: UI, fontSize: 24, color: "rgba(255,255,255,0.5)", marginTop: 4 }}>
          {rubro} · {minutos}
        </div>
      </div>
      {off ? (
        <div
          style={{
            background: K.amarillo,
            color: K.negro,
            fontFamily: "Archivo, sans-serif",
            fontStyle: "italic",
            fontWeight: 900,
            fontVariationSettings: '"wdth" 112',
            fontSize: 24,
            padding: "7px 13px",
            borderRadius: 11,
            flex: "0 0 auto",
          }}
        >
          {off}
        </div>
      ) : null}
    </div>
  );
};

/** Un renglón del seguimiento del pedido: punto, texto y tilde cuando pasa. */
export const Paso: React.FC<{ texto: string; at: number; hecho?: number }> = ({ texto, at, hecho }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 15, 0.6);
  const listo = hecho !== undefined && frame >= hecho;
  return (
    <div style={{ display: "flex", alignItems: "center", gap: 20, opacity: t, translate: `0 ${(1 - t) * 22}px` }}>
      <div
        style={{
          width: 42,
          height: 42,
          borderRadius: "50%",
          background: listo ? K.amarillo : "transparent",
          border: `3px solid ${listo ? K.amarillo : "rgba(255,255,255,0.3)"}`,
          display: "grid",
          placeItems: "center",
          color: K.negro,
          fontSize: 24,
          fontWeight: 900,
          flex: "0 0 auto",
        }}
      >
        {listo ? "✓" : ""}
      </div>
      <div
        style={{
          fontFamily: UI,
          fontWeight: listo ? 600 : 400,
          fontSize: 31,
          color: listo ? K.blanco : "rgba(255,255,255,0.45)",
        }}
      >
        {texto}
      </div>
    </div>
  );
};

// El recorrido del mapa: dos tramos de bézier, en el sistema del viewBox.
// Se guardan los puntos de control (y no solo el `d`) porque la moto tiene que
// ir sobre la curva, no sobre la recta entre los extremos.
const TRAMOS: [number, number][][] = [
  [[60, 360], [150, 300], [150, 190], [250, 170]],
  [[250, 170], [350, 150], [400, 150], [440, 60]],
];
const RUTA = "M 60 360 C 150 300, 150 190, 250 170 S 400 150, 440 60";

const bezier = (ps: [number, number][], t: number): [number, number] => {
  const u = 1 - t;
  const [a, b, c, d] = ps;
  return [
    u * u * u * a[0] + 3 * u * u * t * b[0] + 3 * u * t * t * c[0] + t * t * t * d[0],
    u * u * u * a[1] + 3 * u * u * t * b[1] + 3 * u * t * t * c[1] + t * t * t * d[1],
  ];
};

/** Muestreo del recorrido con su longitud acumulada, para avanzar a velocidad pareja. */
const MUESTRAS = (() => {
  const pts: { x: number; y: number; l: number }[] = [];
  let largo = 0;
  let prev: [number, number] | null = null;
  for (const tramo of TRAMOS) {
    for (let i = 0; i <= 120; i++) {
      const [x, y] = bezier(tramo, i / 120);
      if (prev) largo += Math.hypot(x - prev[0], y - prev[1]);
      pts.push({ x, y, l: largo });
      prev = [x, y];
    }
  }
  return { pts, largo };
})();

/** Dónde está la moto cuando lleva recorrida la fracción `p` del camino. */
const enElCamino = (p: number) => {
  const objetivo = MUESTRAS.largo * Math.min(1, Math.max(0, p));
  const { pts } = MUESTRAS;
  let i = 1;
  while (i < pts.length - 1 && pts[i].l < objetivo) i++;
  const a = pts[i - 1];
  const b = pts[i];
  const k = b.l === a.l ? 0 : (objetivo - a.l) / (b.l - a.l);
  return { x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k };
};

/**
 * El mapita con la moto que avanza. Es el gesto de "seguilo en vivo", que es
 * lo que más se repite en la comunicación de la app.
 */
export const Mapa: React.FC<{ at?: number; desde?: number; dur?: number; alto?: number }> = ({
  at = 0,
  desde = 0,
  dur = 90,
  alto = 420,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 16, 0.8);
  const p = interpolate(frame, [desde, desde + dur], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: EXPO,
  });
  const moto = enElCamino(p);

  return (
    <div
      style={{
        position: "relative",
        height: alto,
        borderRadius: 28,
        overflow: "hidden",
        background: K.negro2,
        border: `2px solid rgba(255,255,255,0.08)`,
        opacity: t,
      }}
    >
      {/* la grilla de calles */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          backgroundImage: `linear-gradient(rgba(255,255,255,0.05) 2px, transparent 2px), linear-gradient(90deg, rgba(255,255,255,0.05) 2px, transparent 2px)`,
          backgroundSize: "72px 72px",
        }}
      />
      {/* preserveAspectRatio="none": el viewBox tiene que mapear 1 a 1 contra la
          caja, si no la moto (que se posiciona en %) queda corrida del recorrido. */}
      <svg
        viewBox="0 0 500 400"
        preserveAspectRatio="none"
        style={{ position: "absolute", inset: 0, width: "100%", height: "100%" }}
      >
        <path d={RUTA} fill="none" stroke="rgba(245,197,24,0.26)" strokeWidth={9} strokeLinecap="round" />
        {/* pathLength=1 normaliza el largo del trazo: el relleno va exactamente
            a la par de la moto sin tener que adivinar cuánto mide la curva.
            Ojo: NO se puede usar `vector-effect: non-scaling-stroke` acá. Con
            eso, los guiones pasan a medirse en píxeles de pantalla y no en
            unidades del viewBox, y la normalización deja de valer: el relleno
            se queda atrás de la moto. */}
        <path
          d={RUTA}
          fill="none"
          stroke={K.amarillo}
          strokeWidth={9}
          strokeLinecap="round"
          pathLength={1}
          strokeDasharray={1}
          strokeDashoffset={1 - p}
        />
      </svg>

      {/* Los dos extremos van afuera del SVG para que sigan siendo redondos. */}
      <Punto x={12} y={90} color={K.blanco} size={24} />
      <Punto x={88} y={15} color={K.amarillo} size={30} />
      {/* la moto */}
      <div
        style={{
          position: "absolute",
          left: `${(moto.x / 500) * 100}%`,
          top: `${(moto.y / 400) * 100}%`,
          translate: "-50% -50%",
          width: 74,
          height: 74,
          borderRadius: "50%",
          background: K.negro,
          border: `3px solid ${K.amarillo}`,
          display: "grid",
          placeItems: "center",
          fontSize: 36,
          boxShadow: "0 0 26px rgba(245,197,24,0.6)",
        }}
      >
        🛵
      </div>
    </div>
  );
};

/** Punto fijo del mapa (el local y el destino), en porcentaje de la caja. */
const Punto: React.FC<{ x: number; y: number; color: string; size: number }> = ({ x, y, color, size }) => (
  <div
    style={{
      position: "absolute",
      left: `${x}%`,
      top: `${y}%`,
      translate: "-50% -50%",
      width: size,
      height: size,
      borderRadius: "50%",
      background: color,
    }}
  />
);

/** El código de entrega: cuatro dígitos en una pastilla amarilla. */
export const Codigo: React.FC<{ valor: string; at?: number; size?: number }> = ({ valor, at = 0, size = 70 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 11, 0.6);
  return (
    <div style={{ display: "flex", gap: size * 0.2, opacity: t }}>
      {valor.split("").map((c, i) => {
        const s = pop(frame, fps, at + i * 3, 11, 0.5);
        return (
          <div
            key={i}
            style={{
              width: size * 1.05,
              height: size * 1.38,
              borderRadius: size * 0.25,
              background: K.amarillo,
              color: K.negro,
              display: "grid",
              placeItems: "center",
              fontFamily: "Archivo, sans-serif",
              fontStyle: "italic",
              fontWeight: 900,
              fontVariationSettings: '"wdth" 110',
              fontSize: size,
              scale: String(0.7 + 0.3 * s),
            }}
          >
            {c}
          </div>
        );
      })}
    </div>
  );
};

/** Una foto de comida flotando, con sombra. Sale del celular hacia el cuadro. */
export const Comida: React.FC<{
  archivo: string;
  at?: number;
  size?: number;
  x: number;
  y: number;
  giro?: number;
}> = ({ archivo, at = 0, size = 420, x, y, giro = -8 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 13, 0.8);
  const flote = Math.sin((frame - at) / 24) * 12;
  return (
    <div
      style={{
        position: "absolute",
        left: x,
        top: y,
        width: size,
        translate: "-50% -50%",
        opacity: t,
        transform: `rotate(${giro}deg) translateY(${flote + (1 - t) * 90}px) scale(${0.76 + 0.24 * t})`,
        filter: "drop-shadow(0 34px 28px rgba(0,0,0,0.55))",
      }}
    >
      <Img src={staticFile(`comida/${archivo}`)} style={{ width: "100%" }} />
    </div>
  );
};

/** Renglón de precio, con el valor tachado cuando hay descuento o envío gratis. */
export const Renglon: React.FC<{
  k: string;
  v: string;
  tachado?: string;
  at?: number;
  fuerte?: boolean;
}> = ({ k, v, tachado, at = 0, fuerte }) => {
  const frame = useCurrentFrame();
  const t = interpolate(frame, [at, at + 10], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: EXPO,
  });
  return (
    <div
      style={{
        display: "flex",
        justifyContent: "space-between",
        alignItems: "baseline",
        gap: 20,
        fontFamily: UI,
        fontSize: fuerte ? 38 : 31,
        fontWeight: fuerte ? 600 : 400,
        color: fuerte ? K.blanco : "rgba(255,255,255,0.62)",
        opacity: t,
        translate: `0 ${(1 - t) * 12}px`,
      }}
    >
      <span>{k}</span>
      <span style={{ display: "flex", gap: 14, alignItems: "baseline" }}>
        {tachado ? <s style={{ color: "rgba(255,255,255,0.32)" }}>{tachado}</s> : null}
        <b style={{ color: tachado ? K.amarillo : undefined, fontWeight: 700 }}>{v}</b>
      </span>
    </div>
  );
};
