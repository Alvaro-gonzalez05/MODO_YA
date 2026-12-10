import React from "react";
import { AbsoluteFill, Series, interpolate } from "remotion";
import vo from "../../public/vo/r05/vo.json";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Eta, MapaMalargue } from "../kit/mapa";
import { Lineas, Palabrazo } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { EXPO } from "../anim";

/**
 * REEL 05 — "El recorrido". Motion graphics puro sobre el mapa real.
 *
 * El mapa no se corta entre escenas: es un solo plano que arranca con la
 * ciudad entera, baja a la moto y la acompaña hasta la puerta. Por eso va
 * afuera de la <Series>, y las escenas solo ponen el texto encima.
 */
const V = armarVoz(vo as VoData);
export const REEL05_FRAMES = V.total;

export const Reel05ElRecorrido: React.FC = () => {
  const sale = V.inicioDe("sale");
  const fin = V.inicioDe("cierre");
  const viaje = { desde: sale + 4, dur: fin - sale - 22 };
  // abierto en el gancho (se ve Malargüe entera), cerrado sobre la moto después
  const zoom = (f: number) => interpolate(f, [0, sale - 6, sale + 20], [1.05, 1.25, 2.6], { extrapolateRight: "clamp", easing: EXPO });
  const sigue = (f: number) => interpolate(f, [sale - 6, sale + 20], [0, 0.9], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Sfx name="riser" at={0} volume={0.3} />
        <Sfx name="whooshLong" at={sale - 6} volume={0.5} />
        <Sfx name="ding" at={viaje.desde + viaje.dur} volume={0.6} />
        <Sfx name="success" at={viaje.desde + viaje.dur + 4} volume={0.4} />

        <MapaMalargue recorrido="largo" alReves at={0} desde={viaje.desde} dur={viaje.dur} zoom={zoom} sigue={sigue} etiquetas={["Local", "Tu casa"]} nombres />
        <Lineas cantidad={10} opacidad={0.16} desde={sale} />

        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Malargüe">
            <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 30%)" }}>
              <Pastilla texto="Mapa real de Malargüe" at={2} />
              <div style={{ height: 24 }} />
              <Titular texto="Calle por *calle*." at={V.at("gancho", "Calle")} size={110} />
            </AbsoluteFill>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("sale")} name="Sale">
            <Arriba texto="Sale del *local*…" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cruza")} name="Cruza">
            <Arriba texto="Cruza el *centro*…" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("llega")} name="Llega">
            <AbsoluteFill style={{ padding: `${SEGURO.arriba - 20}px ${SEGURO.costado}px 0`, gap: 20, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 28%)" }}>
              <Palabrazo texto="¡LLEGÓ!" at={Math.max(0, viaje.desde + viaje.dur - V.inicioDe("llega"))} size={170} />
            </AbsoluteFill>
            <AbsoluteFill style={{ justifyContent: "flex-end", alignItems: "center", paddingBottom: 640 }}>
              <Eta at={0} desde={viaje.desde - V.inicioDe("llega")} dur={viaje.dur} minutos={7} />
            </AbsoluteFill>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Seguilo en vivo, desde que sale hasta que llega." cta="Descargá la app" at={2} />
            </Escena>
          </Series.Sequence>
        </Series>

        <Golpe at={fin} />
        <Subtitulos paginas={V.paginas} ocultarDesde={fin} />
        <PistaVoz src="vo/r05/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

const Arriba: React.FC<{ texto: string }> = ({ texto }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 26%)" }}>
    <Sfx name="pop" at={2} volume={0.4} />
    <Titular texto={texto} at={1} size={104} />
  </AbsoluteFill>
);
