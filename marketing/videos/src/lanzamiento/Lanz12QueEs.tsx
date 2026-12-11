import React from "react";
import { AbsoluteFill, Easing, interpolate, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/l12/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Celular3D } from "../kit/celular3d";
import { Escena, Golpe } from "../kit/escena";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO, UI } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { PARCHES_INICIO } from "../reels/Reel11PorDentro";
import { Entre, Proximamente, Resplandor } from "./comun";

/**
 * LANZAMIENTO · DÍA 12 — "¿Qué es MODO YA?". Ya se muestra la app real en un
 * celular 3D: qué hace, que también hay mandados, y que ya casi está. Sin
 * fecha ni "en revisión": solo "próximamente".
 */
const V = armarVoz(vo as VoData);
export const LANZ12_FRAMES = V.total;

const suave = { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.65, 0, 0.35, 1) } as const;

export const Lanz12QueEs: React.FC = () => {
  const app = V.inicioDe("app");
  const pedis = V.inicioDe("pedis");
  const mandado = V.inicioDe("mandado");
  const casi = V.inicioDe("casi");
  const cierre = V.inicioDe("cierre");

  // Entra de espaldas girando, se queda de frente, y al final sube y se achica.
  const mov = (f: number) => ({
    ry: interpolate(f, [0, app, pedis, pedis + 14, mandado, mandado + 14, casi, casi + 16, cierre - 14, cierre], [210, 0, 0, -18, -18, 16, 16, 0, 0, -340], suave),
    rx: interpolate(f, [0, app, casi + 16], [16, 6, 4], suave),
    y: interpolate(f, [0, app, casi, casi + 16, cierre - 14, cierre], [760, 120, 120, -300, -300, -900], suave),
    s: interpolate(f, [0, app, pedis, pedis + 14, casi, casi + 16], [0.5, 0.92, 0.92, 0.82, 0.82, 0.5], suave),
  });

  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Escena fondo="negro" dur={V.total} camara={false}>
          <Resplandor y="55%" fuerza={0.22} />
          <Lineas cantidad={12} opacidad={0.18} />
        </Escena>

        <Sfx name="whooshLong" at={0} volume={0.5} />
        <Sfx name="impact" at={app} volume={0.45} />
        <Sfx name="swipe" at={mandado} volume={0.45} />
        <Sfx name="whoosh" at={casi} volume={0.4} />
        <Sfx name="whip" at={cierre - 14} volume={0.5} />

        <Entre desde={0} hasta={cierre + 2}>
          <Punch en={[app, mandado]} fuerza={0.5}>
            <Celular3D
              ancho={600}
              mov={mov}
              pasos={[
                { src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO },
                { src: "app/mandado.jpg", desde: mandado + 4 },
              ]}
            />
          </Punch>
        </Entre>

        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="¿Qué es?">
            <Arriba texto="¿Qué es *MODO YA*?" size={120} />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("app")} name="El delivery de Malargüe">
            <Arriba texto="El delivery de *Malargüe*, en una app." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("pedis")} name="Qué hace">
            <Arriba texto="Hecha *para acá*." />
            <Chips />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("mandado")} name="Mandados">
            <Arriba texto="¿Un *mandado*? También." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("casi")} name="Próximamente">
            <Casi />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Muy pronto, en tu celular." cta="Activá las notificaciones" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>

        <Golpe at={V.inicioDe("cierre")} />
        <PistaVoz src="vo/l12/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

const Arriba: React.FC<{ texto: string; size?: number }> = ({ texto, size = 100 }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 80}px ${SEGURO.costado}px 0` }}>
    <Titular texto={texto} at={1} size={size} maxWidth={940} />
  </AbsoluteFill>
);

/** Las tres cosas que hace, cada una en la palabra que la nombra, encima del celular. */
const Chips: React.FC = () => {
  const items: [string, string, number][] = [
    ["🏪", "Locales de acá", V.at("pedis", "locales")],
    ["💳", "Pagás con tarjeta", V.at("pedis", "tarjeta")],
    ["🛵", "La moto, en vivo", V.at("pedis", "moto")],
  ];
  return (
    <AbsoluteFill style={{ justifyContent: "flex-end", alignItems: "center", paddingBottom: SEGURO.abajo + 20, gap: 22 }}>
      {items.map(([icono, texto, at]) => (
        <Chip key={texto} icono={icono} texto={texto} at={at - 2} />
      ))}
    </AbsoluteFill>
  );
};

export const Chip: React.FC<{ icono: string; texto: string; at: number }> = ({ icono, texto, at }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  if (frame < at) return null;
  const t = pop(frame, fps, at, 12, 0.6);
  return (
    <>
      <Sfx name="pop" at={at} volume={0.5} />
      <div style={{ display: "flex", alignItems: "center", gap: 18, padding: "20px 36px", borderRadius: 99, background: K.amarillo, color: K.negro, fontFamily: UI, fontWeight: 800, fontSize: 46, scale: String(0.6 + 0.4 * t), opacity: Math.min(1, t * 1.5), boxShadow: "0 20px 50px rgba(0,0,0,0.5)" }}>
        <span>{icono}</span>
        <span>{texto}</span>
      </div>
    </>
  );
};

/** Ya casi: el celular sube y abajo aparece el cartel de PRÓXIMAMENTE. */
const Casi: React.FC = () => {
  const lista = V.at("casi", "casi");
  const prepara = V.at("casi", "preparate");
  return (
    <AbsoluteFill style={{ alignItems: "center", justifyContent: "flex-end", paddingBottom: SEGURO.abajo + 10, gap: 40 }}>
      <Sfx name="success2" at={lista} volume={0.45} />
      <Sfx name="riser" at={prepara - 6} volume={0.3} />
      <Titular texto="Ya *casi* está." at={lista - 4} size={100} align="center" maxWidth={940} />
      <Proximamente at={prepara - 2} />
    </AbsoluteFill>
  );
};
