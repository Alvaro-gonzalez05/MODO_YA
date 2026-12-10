import React from "react";
import { AbsoluteFill, Series, useCurrentFrame } from "remotion";
import vo from "../../public/vo/r02/vo.json";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Foto, Plato } from "../kit/foto";
import { Eta, MapaMalargue } from "../kit/mapa";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { BarraApp, Celular, Codigo, Paso } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 02 — "No querés salir".
 *
 * El invierno de Malargüe como gancho, y después lo único que la competencia
 * (el teléfono, el WhatsApp del local) no puede dar: ver dónde está tu pedido.
 * El seguimiento en vivo y el código de entrega son los dos momentos que tienen
 * que quedar.
 */
const V = armarVoz(vo as VoData);
export const REEL02_FRAMES = V.total;

export const Reel02NoSalir: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["pedis", "seguis", "codigo", "cierre"].map(V.inicioDe)}>
      <Series>
        <Series.Sequence durationInFrames={V.dur("gancho")} name="Cinco grados">
          <Gancho />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("pedis")} name="Pedís desde la cama">
          <Pedis />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("seguis")} name="Lo seguís en vivo">
          <Seguis />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("codigo")} name="El código">
          <CodigoEscena />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
          <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
            <Cierre frase="Sin salir, sin llamar, sin esperar." cta="Descargá la app" at={2} />
          </Escena>
        </Series.Sequence>
      </Series>
      </Punch>

      <Golpe at={V.inicioDe("pedis")} />
      <Golpe at={V.inicioDe("seguis")} />
      <Golpe at={V.inicioDe("codigo")} color={K.blanco} dur={7} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("codigo")} />
      <PistaVoz src="vo/r02/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** Cinco grados afuera. Vos, adentro. */
const Gancho: React.FC = () => {
  const frame = useCurrentFrame();
  const perfecto = V.at("gancho", "Perfecto");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")}>
      <Sfx name="whooshLong" at={0} volume={0.5} />
      <Sfx name="thud" at={perfecto - 3} volume={0.65} />

      {/* Afuera: la calle helada. En "Perfecto", corte a tu cama. */}
      {frame < perfecto - 3 ? <Foto src="ia/calle-invierno.jpg" dur={perfecto} oscuro={0.85} zoom={[1.15, 1.05]} /> : <Foto src="ia/cama-celular.jpg" dur={40} oscuro={0.8} zoom={[1.12, 1.18]} />}
      {/* Por encima de los 1300 px: ahí abajo van los subtítulos. */}
      <Plato src="ia/burger.png" at={perfecto - 2} size={420} x={820} y={1110} giro={-8} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0` }}>
        <Pastilla texto="Malargüe · ahora" at={2} />
        <div style={{ height: 40 }} />
        <div style={{ display: "flex", alignItems: "baseline", gap: 22 }}>
          <span style={{ ...titulo(300, 125), color: K.amarillo }}>5°</span>
          <span style={{ ...titulo(70, 118), color: "rgba(255,255,255,0.55)" }}>afuera</span>
        </div>
        <div style={{ height: 34 }} />
        <Titular texto="Y vos *no te movés* de ahí." at={10} size={102} maxWidth={860} />
        <div style={{ height: 28 }} />
        <Titular texto="*Perfecto.*" at={perfecto - 4} size={110} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Pedís desde la cama y el local lo acepta. */
const Pedis: React.FC = () => {
  const acepta = V.at("pedis", "acepta");
  return (
    <Escena fondo="negro" dur={V.dur("pedis")} trama={false}>
      <Sfx name="tap" at={3} volume={0.55} />
      <Sfx name="success2" at={acepta} volume={0.6} />

      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingBottom: 290 }}>
        <Celular at={0} w={620} h={1080} rot={8}>
          <BarraApp titulo="Pedido MY-8641" />
          <div style={{ padding: "40px 34px", display: "flex", flexDirection: "column", gap: 34 }}>
            <Paso texto="Pedido pagado" at={6} hecho={10} />
            <Paso texto="El local lo aceptó" at={12} hecho={acepta} />
            <Paso texto="Preparando tu pedido" at={18} hecho={acepta + 14} />
            <Paso texto="En camino" at={24} />
            <Paso texto="Entregado" at={30} />
          </div>
        </Celular>
      </AbsoluteFill>

      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 70 }}>
        <Bajada texto="Vos no te levantaste de la cama." at={acepta} size={40} align="center" />
      </AbsoluteFill>
    </Escena>
  );
};

/** El seguimiento en vivo: la moto cruzando Malargüe por las calles de verdad. */
const Seguis: React.FC = () => {
  const vivo = V.at("seguis", "seguís");
  const dur = V.dur("seguis");
  const viaje = { desde: 6, dur: dur - 16 };
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <Sfx name="swooshDown" at={1} volume={0.5} />
      <Sfx name="blip" at={vivo} volume={0.45} />
      <Sfx name="riser" at={6} volume={0.3} />
      <Sfx name="ding" at={viaje.desde + viaje.dur} volume={0.5} />

      {/* La cámara arranca abierta (se ve la ciudad) y se acerca a la moto. */}
      <MapaMalargue
        recorrido="centro"
        at={0}
        desde={viaje.desde}
        dur={viaje.dur}
        zoom={(f) => 1.5 + Math.min(1, f / 40) * 1.1}
        sigue={(f) => Math.min(1, f / 30) * 0.85}
        etiquetas={["Pizzería", "Tu casa"]}
      />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 22, background: "linear-gradient(180deg, rgba(10,10,10,0.92) 0%, rgba(10,10,10,0) 30%)" }}>
        <Pastilla texto="En vivo" at={2} />
        <Titular texto="Mirá *dónde está*." at={6} size={104} maxWidth={880} />
        <div style={{ height: 8 }} />
        <div>
          <Eta at={vivo} desde={viaje.desde} dur={viaje.dur} minutos={6} />
        </div>
      </AbsoluteFill>
    </Escena>
  );
};

/** El código de entrega: cuatro números, y el pedido es tuyo. */
const CodigoEscena: React.FC = () => {
  const tuyo = V.at("codigo", "tuyo");
  return (
    <Escena fondo="negro" dur={V.dur("codigo")} trama>
      <Lineas cantidad={14} opacidad={0.25} />
      <Sfx name="pluck" at={4} volume={0.55} />
      <Sfx name="powerup" at={tuyo - 4} volume={0.5} />

      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", gap: 56, paddingBottom: 120 }}>
        <Bajada texto="Tu código de entrega" at={2} size={44} align="center" color="rgba(255,255,255,0.6)" />
        <Codigo valor="4821" at={6} size={150} />
        <div style={{ height: 10 }} />
        <Titular texto="Se lo decís y *ya es tuyo*." at={tuyo - 8} size={82} align="center" maxWidth={820} />
      </AbsoluteFill>
    </Escena>
  );
};
