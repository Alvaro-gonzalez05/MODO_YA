import React from "react";
import { AbsoluteFill, Img, interpolate, Series, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { pop } from "../anim";
import vo from "../../public/vo/l11/vo.json";
import { Cierre } from "../kit/cierre";
import { Celular3D } from "../kit/celular3d";
import { Escena, Golpe } from "../kit/escena";
import { Ruleta } from "../kit/foto";
import { MapaMalargue } from "../kit/mapa";
import { Lineas, Palabrazo } from "../kit/ritmo";
import { K, SEGURO, UI } from "../kit/tokens";
import { Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { Entre, Resplandor } from "./comun";

/**
 * LANZAMIENTO · DÍA 11 — "Algo se viene" (versión corta). Arranca con una
 * notificación de MODO YA y "no digas que no te avisamos", para que no
 * empiece igual que la versión extendida. El avance: no se explica la app,
 * se dan tres pistas cortas (la moto, los locales, el celular de espaldas con
 * el logo) y "muy pronto". Es para generar intriga antes de que salga.
 */
const V = armarVoz(vo as VoData);
export const LANZ11_FRAMES = V.total;

export const Lanz11SeViene: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Series>
        <Series.Sequence durationInFrames={V.dur("aviso")} name="No digas que no te avisamos">
          <Aviso />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("gancho")} name="Algo se viene">
          <Gancho />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("pistas")} name="Tres pistas">
          <Pistas />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("cierre")} name="Muy pronto">
          <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
            <Cierre frase="Algo se viene para Malargüe." cta="Muy pronto" at={4} />
          </Escena>
        </Series.Sequence>
      </Series>

      <Golpe at={V.inicioDe("gancho")} />
      <Golpe at={V.inicioDe("pistas")} />
      <Golpe at={V.inicioDe("cierre")} />
      {/* Subtítulos solo en "algo se viene": el aviso y las pistas ya tienen su título. */}
      <Entre desde={V.inicioDe("gancho")} hasta={V.inicioDe("pistas")}>
        <Subtitulos paginas={V.paginas} />
      </Entre>
      <PistaVoz src="vo/l11/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-teaser" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** La notificación que cae, como la del celular, y "no digas que no te avisamos". */
const Aviso: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, 2, 13, 0.7);
  return (
    <Escena fondo="negro" dur={V.dur("aviso")}>
      <Resplandor y="30%" fuerza={0.2} />
      <Sfx name="notify" at={2} volume={0.6} />
      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 20, gap: 120 }}>
        <div style={{ width: 940, display: "flex", gap: 26, alignItems: "center", padding: "30px 34px", borderRadius: 40, background: "rgba(255,255,255,0.94)", fontFamily: UI, color: K.negro, translate: `0 ${(1 - t) * -320}px`, opacity: Math.min(1, t * 2), boxShadow: "0 30px 80px rgba(0,0,0,0.5)" }}>
          <div style={{ width: 96, height: 96, borderRadius: 24, background: K.negro, display: "grid", placeItems: "center", flexShrink: 0 }}>
            <Img src={staticFile("marca/pin-moto.png")} style={{ width: 72 }} />
          </div>
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ display: "flex", justifyContent: "space-between", fontSize: 30, fontWeight: 700 }}>
              <span>MODO YA</span>
              <span style={{ color: "#888", fontWeight: 500 }}>ahora</span>
            </div>
            <div style={{ fontSize: 36, fontWeight: 500, marginTop: 4 }}>Algo se viene para Malargüe 👀</div>
          </div>
        </div>
        <Titular texto="No digas que *no te avisamos*." at={V.at("aviso", "no") - 4} size={116} align="center" maxWidth={940} />
      </AbsoluteFill>
    </Escena>
  );
};

const Gancho: React.FC = () => {
  const algo = V.at("gancho", "algo");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")}>
      <Resplandor fuerza={0.3} />
      <Lineas cantidad={10} opacidad={0.18} velocidad={0.8} />
      <Sfx name="riser" at={0} volume={0.4} />
      <Sfx name="glitch" at={algo - 2} volume={0.45} />
      <Sfx name="impact" at={algo + 2} volume={0.5} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba + 40}px ${SEGURO.costado}px 0`, alignItems: "center", gap: 60 }}>
        <Pastilla texto="Malargüe" at={4} />
        <Palabrazo texto="ALGO" at={algo - 2} size={260} />
        <Palabrazo texto="SE VIENE" at={algo + 6} size={200} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Tres cortes, uno por pista, cada uno en la palabra que lo nombra. */
const Pistas: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = V.dur("pistas");
  const locales = V.at("pistas", "locales") - 6;
  const bolsillo = V.at("pistas", "bolsillo") - 6;
  // el celular gira de espaldas: se ve el dorso amarillo con el logo, nunca la pantalla
  const ry = interpolate(frame, [bolsillo, dur], [230, 160], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return (
    <Escena fondo="negro" dur={dur} camara={false}>
      <Sfx name="whoosh" at={0} volume={0.45} />
      <Sfx name="glitch" at={locales} volume={0.4} />
      <Sfx name="glitch" at={bolsillo} volume={0.4} />
      <Sfx name="whooshLong" at={bolsillo + 2} volume={0.4} />

      <Entre desde={0} hasta={locales}>
        <div style={{ opacity: 0.85 }}>
          <MapaMalargue recorrido="centro" at={-60} desde={0} dur={locales + 20} zoom={2.6} sigue={0.9} etiquetas={[]} />
        </div>
        <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 35%)" }} />
        <Arriba texto="Tiene *moto*." />
      </Entre>

      <Entre desde={locales} hasta={bolsillo}>
        <Resplandor fuerza={0.25} />
        <Ruleta srcs={["ia/pizza.png", "ia/empanadas.png", "ia/lomo.png", "ia/burger.png", "ia/helado.png"]} at={locales + 2} cada={4} vueltas={1} size={700} y={1000} />
        <Arriba texto="Los locales *de acá*." />
      </Entre>

      <Entre desde={bolsillo} hasta={dur}>
        <Resplandor fuerza={0.3} />
        <Celular3D ancho={560} pasos={[{ src: "app/inicio.jpg", desde: 0 }]} mov={(f) => ({ ry, rx: 8, rz: -4, y: 120 + Math.sin(f / 14) * 10, s: interpolate(f, [bolsillo, bolsillo + 12], [0.6, 0.9], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }) })} />
        <Arriba texto="Y entra en tu *bolsillo*." />
      </Entre>
    </Escena>
  );
};

const Arriba: React.FC<{ texto: string }> = ({ texto }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 60}px ${SEGURO.costado}px 0` }}>
    <Titular texto={texto} at={1} size={108} maxWidth={940} />
  </AbsoluteFill>
);
