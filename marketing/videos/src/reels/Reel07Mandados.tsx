import React from "react";
import { AbsoluteFill, Series } from "remotion";
import vo from "../../public/vo/r07/vo.json";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { MapaMalargue } from "../kit/mapa";
import { Burbuja } from "../kit/mensajes";
import { Lineas, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { BarraApp, Celular, Renglon } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 07 — "Mandados". La cadetería: no es solo comida.
 *
 * La moto hace un recorrido con varias paradas (farmacia, kiosco, lo de tu
 * vieja) para que se entienda de un vistazo que pasa a buscar y trae. Los
 * mandados se pagan en efectivo (los pedidos de comida, con tarjeta).
 */
const V = armarVoz(vo as VoData);
export const REEL07_FRAMES = V.total;

export const Reel07Mandados: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["mandados", "paradas", "pago", "cierre"].map(V.inicioDe)}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="¿Te olvidaste algo?">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("mandados")} name="Mandados">
            <Escena fondo="amarillo" dur={V.dur("mandados")} trama={false}>
              <Sfx name="impact" at={2} volume={0.6} />
              <Lineas cantidad={20} color={K.negro} opacidad={0.2} velocidad={1.6} />
              <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", gap: 20, paddingBottom: 260 }}>
                <Palabrazo texto="TAMBIÉN" at={1} size={120} color={K.negro} />
                <Palabrazo texto="MANDADOS" at={V.at("mandados", "mandados") - 2} size={180} color={K.negro} wdth={112} />
              </AbsoluteFill>
            </Escena>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("paradas")} name="Las paradas">
            <Paradas />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("pago")} name="Efectivo">
            <Pago />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Tu cadete en Malargüe." cta="Pedí un mandado" at={2} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("mandados")} />
      <Golpe at={V.inicioDe("paradas")} color={K.negro} dur={8} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r07/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Gancho: React.FC = () => {
  const sobre = V.at("gancho", "sobre");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")} trama={false}>
      <Sfx name="notify" at={3} volume={0.5} />
      <Sfx name="notify" at={sobre - 6} volume={0.5} rate={1.1} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 26 }}>
        <Titular texto="¿Te *olvidaste* algo?" at={1} size={100} maxWidth={900} />
        <div style={{ height: 20 }} />
        <Burbuja texto="ma, me dejé las llaves en tu casa 😩" at={4} mia />
        <Burbuja texto="¿alguien me alcanza este sobre al centro?" at={sobre - 6} />
      </AbsoluteFill>
    </Escena>
  );
};

/** La moto pasa por todas las paradas del mandado. */
const Paradas: React.FC = () => {
  const dur = V.dur("paradas");
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <Sfx name="zapup" at={4} volume={0.4} />
      <Sfx name="blip" at={Math.round(dur * 0.32)} volume={0.5} />
      <Sfx name="blip" at={Math.round(dur * 0.58)} volume={0.5} />
      <Sfx name="ding" at={dur - 6} volume={0.5} />
      <MapaMalargue
        recorrido="mandado"
        at={0}
        desde={4}
        dur={dur - 8}
        zoom={1.55}
        sigue={0.45}
        etiquetas={["Farmacia", "Kiosco", "Lo de tu vieja", "Tu casa"]}
      />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 30}px ${SEGURO.costado}px 0`, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 26%)" }}>
        <Pastilla texto="Cadetería" at={1} />
        <div style={{ height: 18 }} />
        <Titular texto="Pasa, *lo busca* y te lo trae." at={4} size={84} maxWidth={900} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Los mandados se pagan en efectivo, al recibir. */
const Pago: React.FC = () => {
  const efectivo = V.at("pago", "efectivo");
  return (
    <Escena fondo="negro" dur={V.dur("pago")} trama>
      <Sfx name="cash" at={efectivo} volume={0.55} />
      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingBottom: 300 }}>
        <Celular at={0} w={600} h={900} rot={7}>
          <BarraApp titulo="Tu mandado" />
          <div style={{ padding: 30, display: "flex", flexDirection: "column", gap: 24 }}>
            <Renglon k="Retiro" v="Farmacia" at={4} />
            <Renglon k="Parada" v="Kiosco" at={8} />
            <Renglon k="Entrega" v="Tu casa" at={12} />
            <div style={{ height: 2, background: "rgba(255,255,255,0.1)" }} />
            <Renglon k="Pagás al recibir" v="Efectivo" at={efectivo} fuerte />
          </div>
        </Celular>
      </AbsoluteFill>
      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 60 }}>
        <Bajada texto="Pagás cuando te llega." at={efectivo} size={44} align="center" />
      </AbsoluteFill>
    </Escena>
  );
};
