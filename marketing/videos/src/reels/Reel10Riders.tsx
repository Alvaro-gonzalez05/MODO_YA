import React from "react";
import { AbsoluteFill, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/r10/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Foto } from "../kit/foto";
import { MapaMalargue } from "../kit/mapa";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO, UI } from "../kit/tokens";
import { Boton, Pastilla, Titular } from "../kit/tipo";
import { BarraApp, Celular } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 10 — "Riders". Le habla al que tiene moto: sumarse a repartir.
 * Termina con el logo de MODO YA Riders, que es el de la app del rider.
 */
const V = armarVoz(vo as VoData);
export const REEL10_FRAMES = V.total;

export const Reel10Riders: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["horarios", "app", "cierre"].map(V.inicioDe)}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="¿Tenés moto?">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("horarios")} name="Tus horarios">
            <Horarios />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("app")} name="La app del rider">
            <App />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Repartí en tus horarios, por todo Malargüe." cta="Sumate como rider" at={2} riders />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("horarios")} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r10/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Gancho: React.FC = () => {
  const plata = V.at("gancho", "ganar");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")} trama={false}>
      <Sfx name="whooshLong" at={0} volume={0.45} />
      <Sfx name="cash" at={plata} volume={0.5} />
      <Foto src="ia/rider-noche.jpg" dur={V.dur("gancho")} zoom={[1.25, 1.08]} oscuro={0.85} />
      <Lineas cantidad={10} opacidad={0.25} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 14 }}>
        <Titular texto="¿Tenés *moto*?" at={1} size={130} />
        <Titular texto="¿Querés *ganar plata*?" at={plata - 6} size={100} maxWidth={900} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Mañana, tarde o noche: te conectás cuando querés. */
const Horarios: React.FC = () => {
  const tus = V.at("horarios", "tus");
  return (
    <Escena fondo="amarillo" dur={V.dur("horarios")} trama={false}>
      <Sfx name="toggle" at={tus} volume={0.5} />
      <Sfx name="toggle" at={tus + 8} volume={0.5} rate={1.1} />
      <Lineas cantidad={14} color={K.negro} opacidad={0.15} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 40 }}>
        <Titular texto="En *tus horarios*." at={2} size={120} color={K.negro} acento={K.blanco} />
        <div style={{ display: "flex", flexDirection: "column", gap: 22, marginTop: 20 }}>
          <Turno texto="Mañana" at={tus - 4} activo={tus} />
          <Turno texto="Tarde" at={tus} />
          <Turno texto="Noche" at={tus + 4} activo={tus + 8} />
        </div>
      </AbsoluteFill>
    </Escena>
  );
};

const Turno: React.FC<{ texto: string; at: number; activo?: number }> = ({ texto, at, activo }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 13, 0.6);
  const on = activo !== undefined && frame >= activo;
  const k = activo !== undefined ? pop(frame, fps, activo, 14, 0.5) : 0;
  return (
    <div
      style={{
        display: "flex",
        justifyContent: "space-between",
        alignItems: "center",
        padding: "30px 36px",
        borderRadius: 30,
        background: K.negro,
        color: K.blanco,
        fontFamily: UI,
        fontWeight: 700,
        fontSize: 48,
        opacity: t,
        translate: `${(1 - t) * 60}px 0`,
      }}
    >
      {texto}
      <div style={{ width: 120, height: 66, borderRadius: 99, background: on ? K.amarillo : "rgba(255,255,255,0.18)", position: "relative" }}>
        <div style={{ position: "absolute", top: 7, left: 7 + 54 * k, width: 52, height: 52, borderRadius: "50%", background: on ? K.negro : K.blanco }} />
      </div>
    </div>
  );
};

/** La app del rider: le llega el pedido, lo acepta y el mapa le marca el camino. */
const App: React.FC = () => {
  const dur = V.dur("app");
  const acepta = V.at("app", "recorrido") - 10;
  return (
    <Escena fondo="negro" dur={dur} trama>
      <Sfx name="notify" at={4} volume={0.55} />
      <Sfx name="tap" at={acepta} volume={0.55} />
      <Sfx name="success2" at={dur - 18} volume={0.45} />
      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingBottom: 180 }}>
        <Celular at={0} w={600} h={1180} rot={-6}>
          <BarraApp titulo="MODO YA Riders" />
          <div style={{ padding: 22, display: "flex", flexDirection: "column", gap: 18 }}>
            <Pastilla texto="Pedido nuevo · 1,8 km" at={4} size={28} />
            <div style={{ position: "relative", height: 560, borderRadius: 24, overflow: "hidden", background: K.negro2 }}>
              <MapaMalargue recorrido="corto" at={4} desde={acepta + 4} dur={dur - acepta - 20} zoom={3.2} sigue={0.4} ancho={556} alto={560} etiquetas={["Retirás", "Entregás"]} />
            </div>
            <div style={{ display: "flex", justifyContent: "center", marginTop: 6 }}>
              <Boton texto="Aceptar viaje" at={8} size={40} apreta={acepta} />
            </div>
          </div>
        </Celular>
      </AbsoluteFill>
    </Escena>
  );
};
