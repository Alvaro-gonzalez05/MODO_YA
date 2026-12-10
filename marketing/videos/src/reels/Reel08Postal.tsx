import React from "react";
import { AbsoluteFill, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/r08/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Foto } from "../kit/foto";
import { Eta } from "../kit/mapa";
import { Punch } from "../kit/ritmo";
import { K, SEGURO, titulo, UI } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 08 — "Postal". Orgullo de lugar: lo lindo de Malargüe y, al final, lo
 * que le faltaba. Las fotos son reales y con licencia libre (el crédito va
 * en cada una y en public/fotos/CREDITOS.md).
 */
const V = armarVoz(vo as VoData);
export const REEL08_FRAMES = V.total;

export const Reel08Postal: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["castillos", "campo", "falta", "app", "cierre"].map(V.inicioDe)} fuerza={0.7}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Volcanes">
            <Postal src="fotos/payun.jpg" lugar="Payún Matrú" credito="rodoluca · CC BY-SA 3.0" texto="*Volcanes*…" pan={[0, -60]} dur={V.dur("gancho")} />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("castillos")} name="Castillos">
            <Postal src="fotos/pincheira.jpg" lugar="Castillos de Pincheira" credito="Alejandra Cartamil · CC BY-SA 4.0" texto="Castillos de *piedra*…" pan={[40, -40]} dur={V.dur("castillos")} />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("campo")} name="Laguna y gauchos">
            <Campo />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("falta")} name="Lo que faltaba">
            <Escena fondo="negro" dur={V.dur("falta")} trama={false}>
              <Sfx name="thud" at={2} volume={0.6} />
              <Foto src="fotos/tormenta.jpg" dur={V.dur("falta")} oscuro={0.9} zoom={[1.3, 1.15]} credito="fainmen · CC BY-SA 2.0" />
              <AbsoluteFill style={{ background: "rgba(10,10,10,0.45)" }} />
              <AbsoluteFill style={{ padding: `${SEGURO.arriba + 60}px ${SEGURO.costado}px 0` }}>
                <Titular texto="Le faltaba *delivery de verdad*." at={4} size={110} maxWidth={920} />
              </AbsoluteFill>
            </Escena>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("app")} name="De acá">
            <DeAca />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Hecho en Malargüe, para Malargüe." cta="Descargá la app" at={2} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("falta")} color={K.negro} dur={8} />
      <Golpe at={V.inicioDe("app")} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r08/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** Una foto del lugar con su nombre en un cartel, como pin de mapa. */
const Postal: React.FC<{ src: string; lugar: string; credito: string; texto: string; pan?: [number, number]; dur: number }> = ({ src, lugar, credito, texto, pan, dur }) => {
  return (
    <AbsoluteFill>
      <Sfx name="whoosh" at={0} volume={0.45} />
      <Sfx name="pop" at={6} volume={0.4} />
      <Foto src={src} dur={dur} zoom={[1.12, 1.28]} pan={pan} oscuro={0.8} credito={credito} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 26 }}>
        <Cartel texto={lugar} at={5} />
        <Titular texto={texto} at={2} size={120} />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

const Cartel: React.FC<{ texto: string; at: number }> = ({ texto, at }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 12, 0.6);
  return (
    <div style={{ display: "flex" }}>
      <div
        style={{
          display: "flex",
          alignItems: "center",
          gap: 14,
          padding: "14px 26px",
          borderRadius: 999,
          background: K.amarillo,
          color: K.negro,
          fontFamily: UI,
          fontWeight: 700,
          fontSize: 34,
          opacity: t,
          scale: String(0.7 + 0.3 * t),
          transformOrigin: "left center",
        }}
      >
        📍 {texto}
      </div>
    </div>
  );
};

/** Lagunas y montaña, y a mitad de la frase, los gauchos. */
const Campo: React.FC = () => {
  const frame = useCurrentFrame();
  const gauchos = V.at("campo", "gauchos");
  const dur = V.dur("campo");
  return (
    <AbsoluteFill>
      {frame < gauchos - 4 ? (
        <Postal src="fotos/llancanelo.jpg" lugar="Laguna de Llancanelo" credito="Ccarosio · CC BY-SA 4.0" texto="*Lagunas*, montaña…" pan={[-30, 30]} dur={gauchos} />
      ) : (
        <AbsoluteFill>
          <Sfx name="whip" at={gauchos - 4} volume={0.5} />
          <Foto src="fotos/cajon-grande.jpg" dur={dur} zoom={[1.3, 1.15]} oscuro={0.8} credito="Nicolas Solop · CC BY-SA 2.0" foco="30% center" />
          <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0` }}>
            <div style={{ ...titulo(118, 125), color: K.blanco }}>
              y <span style={{ color: K.amarillo }}>gauchos</span> de verdad.
            </div>
          </AbsoluteFill>
        </AbsoluteFill>
      )}
    </AbsoluteFill>
  );
};

/** Locales de acá, riders de acá: el rider en las calles de Malargüe. */
const DeAca: React.FC = () => {
  const vivo = V.at("app", "vivo");
  const dur = V.dur("app");
  return (
    <Escena fondo="negro" dur={dur} trama={false}>
      <Sfx name="zapup" at={2} volume={0.4} />
      <Sfx name="blip" at={vivo} volume={0.5} />
      <Foto src="ia/rider-noche.jpg" dur={dur} zoom={[1.05, 1.2]} oscuro={0.95} />
      {/* el cielo de la foto es claro: sin esto el amarillo no se lee */}
      <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(10,10,10,0.75) 0%, rgba(10,10,10,0.35) 40%, rgba(10,10,10,0) 60%)" }} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 10 }}>
        <Titular texto="Locales *de acá*." at={2} size={100} />
        <Titular texto="Riders *de acá*." at={12} size={100} />
        <div style={{ height: 24 }} />
        <div>
          <Eta at={vivo - 4} desde={vivo} dur={60} minutos={5} />
        </div>
      </AbsoluteFill>
    </Escena>
  );
};
