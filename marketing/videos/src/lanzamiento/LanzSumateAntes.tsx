import React from "react";
import { AbsoluteFill, Img, interpolate, Series, staticFile, useCurrentFrame } from "remotion";
import vo from "../../public/vo/ls/vo.json";
import { EXPO } from "../anim";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Lineas, Palabrazo } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { Resplandor } from "./comun";
import { Chip } from "./Lanz12QueEs";

/**
 * LANZAMIENTO — "Sumate antes de que salga". Le habla a la vez al dueño de un
 * local y al que tiene moto: la app sale pronto y ya se están sumando, así
 * arrancan el primer día. Anotarse es gratis (link en la bio).
 */
const V = armarVoz(vo as VoData);
export const LANZ_SUMATE_FRAMES = V.total;

export const LanzSumateAntes: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Series>
        <Series.Sequence durationInFrames={V.dur("gancho")} name="¿Local o moto?">
          <Gancho />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("sale")} name="Ya estamos sumando">
          <Sale />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("primero")} name="Desde el primer día">
          <Escena fondo="amarillo" dur={V.dur("primero")}>
            <Sfx name="impact" at={V.at("primero", "primer") - 2} volume={0.55} />
            <AbsoluteFill style={{ justifyContent: "center", padding: `0 ${SEGURO.costado}px`, paddingBottom: 200, gap: 30 }}>
              <Titular texto="Si te anotás ahora, arrancás" at={2} size={80} color={K.negro} acento={K.blanco} align="center" maxWidth={940} />
              <Palabrazo texto="DESDE EL" at={V.at("primero", "desde") - 2} size={150} color={K.negro} />
              <Palabrazo texto="PRIMER DÍA" at={V.at("primero", "primer") - 2} size={150} color={K.negro} />
            </AbsoluteFill>
          </Escena>
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
          <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
            <Cierre frase="Anotarse es gratis." cta="Link en la bio" at={4} />
          </Escena>
        </Series.Sequence>
      </Series>

      <Golpe at={V.inicioDe("sale")} />
      <Golpe at={V.inicioDe("primero")} color={K.blanco} dur={6} />
      <Golpe at={V.inicioDe("cierre")} />
      <PistaVoz src="vo/ls/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** Pantalla partida: arriba el local, abajo el rider, cada uno en su pregunta. */
const Gancho: React.FC = () => {
  const frame = useCurrentFrame();
  const moto = V.at("gancho", "moto") - 6;
  const baja = interpolate(frame, [moto, moto + 12], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  const mitad = (src: string, texto: string, at: number, top: number, dy = 0, alto = 960) => (
    <div style={{ position: "absolute", left: 0, right: 0, top, height: alto, overflow: "hidden", translate: `0 ${dy}px` }}>
      <Img src={staticFile(src)} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(10,10,10,0.75) 0%, rgba(10,10,10,0) 45%)" }} />
      <div style={{ position: "absolute", left: SEGURO.costado, right: SEGURO.costado, top: top === 0 ? SEGURO.arriba - 40 : 60 }}>
        <Titular texto={texto} at={at} size={104} maxWidth={940} />
      </div>
    </div>
  );
  return (
    <Escena fondo="negro" dur={V.dur("gancho")} camara={false}>
      <Sfx name="whooshLong" at={0} volume={0.45} />
      <Sfx name="swooshDown" at={moto} volume={0.5} />
      {/* el local ocupa todo hasta que aparece la moto, y ahí se parte la pantalla */}
      {mitad("ia/rosa-feliz.jpg", "¿Tenés un *local*?", 3, 0, 0, 960 + baja * 960)}
      {frame >= moto ? mitad("ia/rider-casco.jpg", "¿O una *moto*?", moto + 4, 960, baja * 960) : null}
      <div style={{ position: "absolute", left: 0, right: 0, top: 956, height: 8, background: K.amarillo, opacity: frame >= moto + 6 ? 1 : 0 }} />
    </Escena>
  );
};

const Sale: React.FC = () => (
  <Escena fondo="negro" dur={V.dur("sale")}>
    <Resplandor y="45%" fuerza={0.28} />
    <Lineas cantidad={12} opacidad={0.2} />
    <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba, gap: 40 }}>
      <Img src={staticFile("marca/logo.png")} style={{ width: 460 }} />
      <Titular texto="sale *muy pronto*." at={V.at("sale", "muy") - 6} size={104} align="center" maxWidth={940} />
      <Titular texto="Ya estamos sumando" at={V.at("sale", "estamos") - 6} size={72} align="center" maxWidth={940} />
      <div style={{ display: "flex", gap: 20 }}>
        <Chip icono="🏪" texto="Locales" at={V.at("sale", "locales") - 2} />
        <Chip icono="🛵" texto="Riders" at={V.at("sale", "riders") - 2} />
      </div>
    </AbsoluteFill>
  </Escena>
);
