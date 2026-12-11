import { Audio } from "@remotion/media";
import React from "react";
import { AbsoluteFill, Img, interpolate, Sequence, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/l11x/vo.json";
import { EXPO, pop } from "../anim";
import { Celular3D } from "../kit/celular3d";
import { Golpe } from "../kit/escena";
import { Foto, Plato } from "../kit/foto";
import { MapaMalargue } from "../kit/mapa";
import { Lineas, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo, UI } from "../kit/tokens";
import { Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { Entre, Proximamente, Resplandor } from "./comun";

/**
 * LANZAMIENTO · "Se viene", versión extendida (~22 s). La misma música del
 * teaser, pero entera hasta que explota: el tema tiene un silencio a los 21 s
 * y el golpe a los 23,80 s. La cuenta regresiva de la voz ("tres, dos,
 * uno") cae en ese silencio y la explosión, en el golpe; desde ahí cada corte
 * va a tempo (un golpe cada 15 fotogramas, 120 BPM).
 *
 * El golpe del video se calcula desde la voz y la música se corre para que
 * coincida: si se regenera la voz, sigue sincronizado solo.
 */
const V = armarVoz(vo as VoData);
export const LANZ11X_FRAMES = V.total;

const GOLPE_MUSICA = Math.round(23.8 * 30);
const TEMPO = 15;
const at = (id: string, w?: string) => V.inicioDe(id) + (w ? V.at(id, w) : 0);
/** El golpe: un tiempo después del "uno", como si fuera el "¡cero!". */
const D = at("cuenta", "uno") + 25;
/** Cuánto del principio de la música se saltea para que su golpe caiga en D. */
const SALTEA = GOLPE_MUSICA - D;

export const Lanz11SeVieneExtendido: React.FC = () => {
  const cierre = V.inicioDe("cierre");
  const golpes = Array.from({ length: Math.ceil((V.total - D) / TEMPO) }, (_, k) => D + k * TEMPO);
  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Punch en={golpes} fuerza={0.55}>
          <Entre desde={0} hasta={V.inicioDe("viene")}>
            <Gancho />
          </Entre>
          <Entre desde={V.inicioDe("viene")} hasta={V.inicioDe("faltaba")}>
            <Viene desde={V.inicioDe("viene")} />
          </Entre>
          <Entre desde={V.inicioDe("faltaba")} hasta={V.inicioDe("sin")}>
            <Faltaba desde={V.inicioDe("faltaba")} hasta={V.inicioDe("sin")} />
          </Entre>
          <Entre desde={V.inicioDe("sin")} hasta={V.inicioDe("aca")}>
            <Sin />
          </Entre>
          <Entre desde={V.inicioDe("aca")} hasta={V.inicioDe("cuenta")}>
            <Aca desde={V.inicioDe("aca")} hasta={V.inicioDe("cuenta")} />
          </Entre>
          <Entre desde={V.inicioDe("cuenta")} hasta={D}>
            <Cuenta />
          </Entre>
          <Entre desde={D} hasta={cierre}>
            <Explota />
          </Entre>
          <Entre desde={cierre} hasta={V.total}>
            <Final desde={cierre} />
          </Entre>
        </Punch>

        <Golpe at={D} color={K.blanco} dur={8} />
        <Golpe at={cierre} />

        {/* Voz y música armadas acá (no PistaVoz): la música va corrida y sube en la explosión. */}
        <Audio name="Voz" src={staticFile("vo/l11x/vo.wav")} volume={0.78} />
        {/* trimBefore y no un <Sequence> negativo: con la Sequence, el volumen recibía otro reloj y quedaba corrido. */}
        <Audio
          name="Música modo-ya-teaser (corrida al golpe)"
          src={staticFile("music/modo-ya-teaser.mp3")}
          trimBefore={SALTEA}
          volume={(v) => interpolate(v, [0, 8, D - 4, D, cierre - 6, cierre, V.finDeVoz, V.finDeVoz + 8, V.total - 20, V.total - 1], [0, 0.2, 0.2, 0.55, 0.55, 0.24, 0.24, 0.5, 0.5, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" })}
        />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

/** "Malargüe…": la ciudad de noche, desde arriba, y un latido. */
const Gancho: React.FC = () => {
  const frame = useCurrentFrame();
  return (
    <AbsoluteFill>
      <div style={{ opacity: 0.55 + 0.1 * Math.sin(frame / 6) }}>
        <MapaMalargue recorrido="largo" at={-60} desde={9999} dur={1} zoom={(f) => 1.0 + f / 300} sigue={0} etiquetas={[]} />
      </div>
      <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 50%, transparent 20%, rgba(10,10,10,0.9) 75%)" }} />
      <Sfx name="thud" at={2} volume={0.5} />
      <Sfx name="thud" at={18} volume={0.4} />
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", paddingBottom: 200 }}>
        <Pastilla texto="Malargüe" at={4} size={44} />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

/** ALGO / SE VIENE, con parpadeo de señal. */
const Viene: React.FC<{ desde: number }> = ({ desde }) => {
  const frame = useCurrentFrame();
  const f = frame - desde;
  const parpadeo = f < 8 && f % 3 === 0 ? 0.3 : 1;
  return (
    <AbsoluteFill style={{ opacity: parpadeo }}>
      <Resplandor fuerza={0.3} />
      <Lineas cantidad={10} opacidad={0.2} velocidad={0.8} />
      <Sfx name="glitch" at={desde} volume={0.45} />
      <Sfx name="impact" at={desde + 4} volume={0.45} />
      <AbsoluteFill style={{ justifyContent: "center", gap: 40, paddingBottom: 200 }}>
        <Palabrazo texto="ALGO" at={desde} size={260} />
        <Palabrazo texto="SE VIENE" at={desde + 6} size={200} />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

/** Lo que pasaba antes, en blanco y negro y entrecortado. */
const Faltaba: React.FC<{ desde: number; hasta: number }> = ({ desde, hasta }) => {
  const frame = useCurrentFrame();
  const mitad = Math.round((desde + hasta) / 2);
  const corte = frame < mitad;
  return (
    <AbsoluteFill>
      <Sfx name="glitch" at={desde} volume={0.35} />
      <Sfx name="glitch" at={mitad} volume={0.35} />
      <AbsoluteFill style={{ filter: "grayscale(1) contrast(1.1)", opacity: 0.85 }}>
        {corte ? <Foto src="ia/caminando-pizza.jpg" dur={mitad - desde} oscuro={0.8} zoom={[1.15, 1.08]} /> : <Foto src="ia/esperando-celu.jpg" dur={hasta - mitad} oscuro={0.8} zoom={[1.15, 1.08]} />}
      </AbsoluteFill>
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0` }}>
        <Titular texto="Algo que te *faltaba*." at={desde + 2} size={110} maxWidth={940} />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

/** SIN LLAMAR. SIN SALIR. SIN ESPERAR. — una por palabra. */
const Sin: React.FC = () => {
  const frame = useCurrentFrame();
  const items: [string, number][] = [
    ["SIN LLAMAR.", at("sin", "llamar") - 8],
    ["SIN SALIR.", at("sin", "salir") - 8],
    ["SIN ESPERAR.", at("sin", "esperar") - 8],
  ];
  const i = items.reduce((acc, [, a], k) => (frame >= a ? k : acc), 0);
  const [texto, a] = items[i];
  return (
    <AbsoluteFill>
      <Lineas cantidad={14} opacidad={0.25} velocidad={1.4} />
      {items.map(([t, a2]) => (
        <Sfx key={t} name="thud" at={a2 + 2} volume={0.55} />
      ))}
      <AbsoluteFill style={{ justifyContent: "center", paddingBottom: 200 }}>
        <Palabrazo key={texto} texto={texto} at={a} size={170} />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

/** De acá: el mapa real, con la moto cruzando el centro. */
const Aca: React.FC<{ desde: number; hasta: number }> = ({ desde, hasta }) => (
  <AbsoluteFill>
    <Sfx name="whooshLong" at={desde} volume={0.4} />
    <MapaMalargue recorrido="centro" at={desde - 30} desde={desde} dur={hasta - desde + 20} zoom={2.2} sigue={0.8} etiquetas={[]} />
    <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 20, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 38%)" }}>
      <Titular texto="Algo *de acá*." at={desde + 2} size={120} maxWidth={940} />
      <Titular texto="Para *los de acá*." at={at("aca", "para") - 4} size={86} maxWidth={940} />
    </AbsoluteFill>
  </AbsoluteFill>
);

/** 3, 2, 1 en el silencio de la música, cada vez más sacudido. */
const Cuenta: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const nums: [string, number][] = [
    ["3", at("cuenta", "tres") - 2],
    ["2", at("cuenta", "dos") - 2],
    ["1", at("cuenta", "uno") - 2],
  ];
  const i = nums.reduce((acc, [, a], k) => (frame >= a ? k : acc), -1);
  const tension = interpolate(frame, [V.inicioDe("cuenta"), D], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const sacude = tension * 14;
  return (
    <AbsoluteFill>
      <Resplandor fuerza={0.15 + tension * 0.35} />
      <Sfx name="riser" at={V.inicioDe("cuenta")} volume={0.45} />
      <Sfx name="whooshLong" at={D - 12} volume={0.45} />
      {nums.map(([n, a]) => (
        <Sfx key={n} name="tick" at={a + 2} volume={0.6} />
      ))}
      {i >= 0 ? (
        <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", paddingBottom: 160, translate: `${Math.sin(frame * 2.3) * sacude}px ${Math.cos(frame * 1.7) * sacude}px` }}>
          <span key={i} style={{ ...titulo(720, 125), color: K.amarillo, lineHeight: 0.85, scale: String(1.6 - 0.6 * pop(frame, fps, nums[i][1], 12, 0.6)), textShadow: "0 0 80px rgba(245,197,24,0.5)" }}>
            {nums[i][0]}
          </span>
        </AbsoluteFill>
      ) : null}
    </AbsoluteFill>
  );
};

/** Lo que dura un golpe, y qué se ve en cada uno. Alterna amarillo y negro. */
type Tarjeta = { palabra: string; fondo: "amarillo" | "negro"; visual: React.ReactNode };
const TARJETAS: Tarjeta[] = [
  { palabra: "PEDÍ", fondo: "amarillo", visual: <Plato src="ia/pizza.png" at={-100} size={820} y={1050} giro={-8} /> },
  { palabra: "MANDÁ", fondo: "negro", visual: <Celular3D ancho={520} pasos={[{ src: "app/mandado.jpg", desde: 0 }]} mov={(f) => ({ ry: 24 - (f % TEMPO) * 3, rx: 8, y: 200, s: 1 })} /> },
  { palabra: "SEGUILO", fondo: "negro", visual: <MapaMalargue recorrido="centro" at={-100} desde={-40} dur={80} zoom={2.6} sigue={0.9} etiquetas={[]} /> },
  { palabra: "LLEGA", fondo: "amarillo", visual: <Plato src="ia/burger.png" at={-100} size={820} y={1050} giro={6} /> },
  { palabra: "YA", fondo: "negro", visual: <Plato src="ia/helado.png" at={-100} size={760} y={1050} giro={-6} /> },
  { palabra: "MALARGÜE", fondo: "amarillo", visual: null },
];

/** La explosión: el logo de golpe con ondas, y después un corte por golpe. */
const Explota: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const k = Math.floor((frame - D) / TEMPO);
  const desde = D + k * TEMPO;
  if (k === 0) {
    const t = pop(frame, fps, D, 9, 0.8);
    return (
      <AbsoluteFill style={{ background: K.amarillo, justifyContent: "center", alignItems: "center" }}>
        <Sfx name="impact" at={D} volume={0.4} />
        {[0, 5, 10].map((d) => {
          const r = interpolate(frame - D - d, [0, 14], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
          return <div key={d} style={{ position: "absolute", width: 1400 * r, height: 1400 * r, borderRadius: 9999, border: `${24 * (1 - r)}px solid ${K.negro}`, opacity: 1 - r }} />;
        })}
        <Img src={staticFile("marca/logo.png")} style={{ width: 760, scale: String(2.6 - 1.6 * t), filter: "drop-shadow(0 20px 40px rgba(0,0,0,0.35))" }} />
      </AbsoluteFill>
    );
  }
  const c = TARJETAS[(k - 1) % TARJETAS.length];
  const am = c.fondo === "amarillo";
  return (
    <AbsoluteFill style={{ background: am ? K.amarillo : K.negro }}>
      {/* Sin efecto propio por corte: el golpe lo pone la música (con uno por foto, se pisaban). */}
      {am ? null : <Resplandor fuerza={0.3} />}
      <Sequence from={desde} layout="none">
        {c.visual}
      </Sequence>
      <AbsoluteFill style={{ justifyContent: c.visual ? "flex-start" : "center", paddingTop: c.visual ? SEGURO.arriba - 20 : 0, paddingBottom: c.visual ? 0 : 160 }}>
        <Palabrazo key={k} texto={c.palabra} at={desde} size={c.visual ? 200 : 230} color={am ? K.negro : K.amarillo} />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

/** "MODO YA. Muy pronto.": el logo late con cada golpe. */
const Final: React.FC<{ desde: number }> = ({ desde }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const latido = 1 + 0.05 * Math.max(0, 1 - ((frame - D) % TEMPO) / 6);
  const entra = pop(frame, fps, desde, 10, 0.8);
  return (
    <AbsoluteFill>
      <Resplandor y="42%" fuerza={0.35} />
      <Lineas cantidad={14} opacidad={0.28} desde={desde} />
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", gap: 70, paddingBottom: 220 }}>
        <Img src={staticFile("marca/logo.png")} style={{ width: 620, scale: String((0.6 + 0.4 * entra) * latido) }} />
        <Proximamente at={at("cierre", "muy") - 6} />
        <div style={{ fontFamily: UI, fontWeight: 600, fontSize: 40, color: "rgba(255,255,255,0.8)", opacity: interpolate(frame, [at("cierre", "muy") + 10, at("cierre", "muy") + 22], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }) }}>
          Activá las notificaciones 🔔
        </div>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};
