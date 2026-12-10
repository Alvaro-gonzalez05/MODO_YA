import React from "react";
import { AbsoluteFill, Series, useCurrentFrame } from "remotion";
import vo from "../../public/vo/r04/vo.json";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Foto, Plato } from "../kit/foto";
import { Eta, MapaMalargue } from "../kit/mapa";
import { Contador, Lineas, Nieve, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 04 — "Ir a buscarlo".
 *
 * Una historia corta: el antojo de noche, el frío, las veinte cuadras a pie y
 * la pizza que llega fría. Después se rebobina y el mismo viaje lo hace la
 * moto. Es el contraste que más se entiende en Malargüe en invierno.
 */
const V = armarVoz(vo as VoData);
export const REEL04_FRAMES = V.total;

export const Reel04IrABuscarlo: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["caminata", "llegas", "corte", "moto", "cierre"].map(V.inicioDe)}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="El antojo">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("caminata")} name="Veinte cuadras">
            <Caminata />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("llegas")} name="Fría">
            <Llegas />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("corte")} name="Rebobinemos">
            <Corte />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("moto")} name="La moto">
            <Moto />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="El antojo viaja, vos no." cta="Descargá la app" at={2} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("caminata")} color={K.blanco} dur={8} />
      <Golpe at={V.inicioDe("moto")} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r04/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-frio" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Gancho: React.FC = () => {
  const pizza = V.at("gancho", "pizza");
  const bajoCero = V.at("gancho", "Tres");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")} trama={false}>
      <Sfx name="whooshLong" at={0} volume={0.4} />
      <Sfx name="thud" at={bajoCero} volume={0.6} />
      <Sfx name="pop" at={pizza} volume={0.6} />

      <Foto src="ia/calle-invierno.jpg" dur={V.dur("gancho")} oscuro={0.9} zoom={[1.2, 1.05]} />
      <Nieve cantidad={60} viento={4} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0` }}>
        <Pastilla texto="Malargüe · 23:00" at={2} />
        <div style={{ height: 30 }} />
        <div style={{ display: "flex", alignItems: "baseline", gap: 18 }}>
          <Contador desde={2} hasta={-3} at={bajoCero - 6} dur={14} sufijo="°" size={260} color={K.blanco} />
        </div>
        <div style={{ height: 20 }} />
        <Titular texto="Y se te antojó una *pizza*." at={pizza - 8} size={92} maxWidth={900} />
      </AbsoluteFill>

      <Plato src="ia/pizza.png" at={pizza} size={520} x={560} y={1060} rota={0.4} />
    </Escena>
  );
};

/** Las veinte cuadras a pie, contadas sobre el mapa de verdad. */
const Caminata: React.FC = () => {
  const dur = V.dur("caminata");
  const vuelta = V.at("caminata", "vuelta");
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      {Array.from({ length: Math.floor(dur / 9) }).map((_, i) => (
        <Sfx key={i} name="tap2" at={i * 9} volume={0.22} rate={0.8 + (i % 2) * 0.1} />
      ))}
      <Sfx name="error" at={vuelta} volume={0.35} />

      <MapaMalargue recorrido="largo" aPie at={0} desde={4} dur={dur - 8} zoom={1.15} etiquetas={["Vos", "Pizzería"]} />
      <Nieve cantidad={40} viento={5} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 30}px ${SEGURO.costado}px 0`, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 28%)" }}>
        <div style={{ display: "flex", alignItems: "baseline", gap: 20 }}>
          <Contador desde={0} hasta={20} at={4} dur={dur - 20} size={200} />
          <span style={{ ...titulo(64, 118), color: K.blanco }}>cuadras</span>
        </div>
        <Bajada texto={`De ida. ${" "}Y después, la vuelta.`} at={vuelta - 10} size={40} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Llegás congelado, y la pizza también. */
const Llegas: React.FC = () => {
  const fria = V.at("llegas", "fría");
  return (
    <Escena fondo="negro" dur={V.dur("llegas")}>
      <Sfx name="swooshDown" at={1} volume={0.4} />
      <Sfx name="boing" at={fria} volume={0.5} rate={0.8} />

      {/* La pizza "se enfría": se apaga y se pone azul. */}
      <div style={{ filter: `grayscale(0.7) brightness(0.75) hue-rotate(170deg)` }}>
        <Plato src="ia/pizza.png" at={2} size={640} x={540} y={980} entrada="sube" />
      </div>
      <Nieve cantidad={50} viento={2} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, alignItems: "center" }}>
        <Titular texto="Llegás *congelado*." at={2} size={96} align="center" />
        <div style={{ height: 30 }} />
        <Palabrazo texto="FRÍA." at={fria - 2} size={170} color="#8FD3FF" />
      </AbsoluteFill>
    </Escena>
  );
};

/** "Pará. Rebobinemos": efecto de casete rebobinando. */
const Corte: React.FC = () => {
  const frame = useCurrentFrame();
  return (
    <Escena fondo="negro" dur={V.dur("corte")} trama={false} camara={false}>
      <Sfx name="glitch" at={0} volume={0.6} />
      <Sfx name="whip" at={8} volume={0.5} rate={0.7} />
      <Lineas cantidad={24} color={K.blanco} opacidad={0.35} velocidad={-1.6} />
      {/* líneas de barrido de video viejo */}
      <AbsoluteFill style={{ backgroundImage: "repeating-linear-gradient(0deg, rgba(255,255,255,0.05) 0 2px, transparent 2px 6px)", translate: `0 ${(frame * 7) % 6}px` }} />
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", gap: 30, paddingBottom: 200 }}>
        <Palabrazo texto="PARÁ." at={1} size={210} />
        <div style={{ ...titulo(70, 118), color: K.blanco, opacity: frame % 16 < 10 ? 1 : 0.3 }}>◀◀ REBOBINÁ</div>
      </AbsoluteFill>
    </Escena>
  );
};

/** El mismo viaje, ahora lo hace la moto. */
const Moto: React.FC = () => {
  const dur = V.dur("moto");
  const noTeMoves = V.at("moto", "movés");
  const viaje = { desde: 8, dur: Math.round(dur * 0.62) };
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <Sfx name="zapup" at={6} volume={0.4} />
      <Sfx name="ding" at={viaje.desde + viaje.dur} volume={0.55} />
      <Sfx name="success2" at={noTeMoves} volume={0.4} />

      <MapaMalargue recorrido="largo" alReves at={0} desde={viaje.desde} dur={viaje.dur} zoom={(f) => 1.15 + Math.min(1, f / 30) * 0.7} sigue={0.7} etiquetas={["Pizzería", "Vos"]} />
      <Lineas cantidad={10} opacidad={0.2} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 30}px ${SEGURO.costado}px 0`, gap: 22, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 30%)" }}>
        <Titular texto="El viaje lo hace *la moto*." at={2} size={92} maxWidth={900} />
        <div>
          <Eta at={10} desde={viaje.desde} dur={viaje.dur} minutos={8} />
        </div>
      </AbsoluteFill>

      <Plato src="ia/pizza.png" at={viaje.desde + viaje.dur + 2} size={440} x={780} y={1080} giro={8} />
    </Escena>
  );
};
