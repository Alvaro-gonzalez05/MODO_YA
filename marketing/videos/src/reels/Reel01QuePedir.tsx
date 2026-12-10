import React from "react";
import { AbsoluteFill, Series } from "remotion";
import vo from "../../public/vo/r01/vo.json";
import { Escena, Golpe, Ruta } from "../kit/escena";
import { Cierre } from "../kit/cierre";
import { Plato, Ruleta } from "../kit/foto";
import { Lineas, Punch } from "../kit/ritmo";
import { Burbuja, Reloj } from "../kit/mensajes";
import { K, SEGURO } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { BarraApp, Celular, Local, Renglon } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 01 — "Estás en Malargüe y no sabés qué pedir".
 *
 * El problema que ya tiene el que mira (la indecisión y el grupo de WhatsApp),
 * y después la app como el atajo. Negro casi todo: amarillo solo en los golpes
 * y en lo que queremos que se recuerde.
 */
const V = armarVoz(vo as VoData);
export const REEL01_FRAMES = V.total;

export const Reel01QuePedir: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["vueltas", "abris", "pedis", "cierre"].map(V.inicioDe)}>
      <Series>
        <Series.Sequence durationInFrames={V.dur("gancho")} name="Gancho">
          <Gancho />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("vueltas")} name="Las vueltas">
          <Vueltas />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("abris")} name="Abrís la app">
          <Abris />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("pedis")} name="Pagás">
          <Pedis />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
          <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
            <Cierre frase="Todo Malargüe, en tu teléfono." cta="Descargá la app" at={2} />
          </Escena>
        </Series.Sequence>
      </Series>
      </Punch>

      {/* los cortes caen sobre el pulso y se tapan con un golpe de color */}
      <Golpe at={V.inicioDe("vueltas")} />
      <Golpe at={V.inicioDe("abris")} />
      <Golpe at={V.inicioDe("pedis")} color={K.blanco} dur={7} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r01/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** 21:40 en Malargüe, hambre y cero ideas. */
const Gancho: React.FC = () => {
  // "no" matchearía "noche", que se dice antes: se busca por la palabra siguiente.
  const noSabes = V.at("gancho", "sabés");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")}>
      <Sfx name="whoosh" at={1} volume={0.6} />
      <Sfx name="thud" at={noSabes - 2} volume={0.7} />

      {/* Los platos cambian solos hasta el "no sabés": no te decidís. Por
          encima de los 1300 px, que es donde entran los subtítulos. */}
      <Ruleta srcs={["ia/pizza.png", "ia/burger.png", "ia/empanadas.png", "ia/lomo.png", "ia/milanesa.png"]} at={10} cada={7} vueltas={Math.max(1, Math.floor((noSabes - 10) / 35))} size={620} y={1010} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0` }}>
        <Pastilla texto="Malargüe · 21:40" at={2} />
        <div style={{ height: 44 }} />
        <Titular texto="Estás en *Malargüe* y no sabés *qué pedir*." at={8} size={106} maxWidth={900} />
      </AbsoluteFill>
    </Escena>
  );
};

/** El grupo de WhatsApp: mucho audio, cero decisión, media hora al pedo. */
const Vueltas: React.FC = () => {
  const media = V.at("vueltas", "media");
  return (
    <Escena fondo="negro" dur={V.dur("vueltas")} trama={false}>
      <Sfx name="notify" at={4} volume={0.5} />
      <Sfx name="notify" at={18} volume={0.5} rate={1.1} />
      <Sfx name="notify" at={32} volume={0.5} rate={0.93} />
      <Sfx name="error" at={media - 2} volume={0.45} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 26 }}>
        <Titular texto="Y ahí empieza." at={0} size={82} color="rgba(255,255,255,0.55)" />
        <div style={{ height: 14 }} />
        <Burbuja texto="che, ¿qué pedimos?" at={4} />
        <Burbuja texto="pizza 🍕" at={18} mia />
        <Burbuja texto="nooo, ayer comimos pizza. hamburguesa" at={32} />
        <Burbuja texto="..." at={46} mia />

        {/* El reloj va acá adentro y no pegado abajo: ahí lo taparían los subtítulos. */}
        <div style={{ height: 30 }} />
        <div style={{ display: "flex", justifyContent: "center" }}>
          <Reloj at={media - 6} desde={0} hasta={30} dur={22} />
        </div>
      </AbsoluteFill>
    </Escena>
  );
};

/** La app: los locales de Malargüe que están abiertos ahora. */
const Abris: React.FC = () => {
  const abiertos = V.at("abris", "abiertos");
  return (
    <Escena fondo="negro" dur={V.dur("abris")} trama={false}>
      <Sfx name="swipe" at={2} volume={0.6} />
      <Sfx name="pop" at={14} volume={0.5} />
      <Sfx name="pop" at={20} volume={0.5} rate={1.06} />
      <Sfx name="pop" at={26} volume={0.5} rate={0.95} />
      <Sfx name="ding" at={abiertos} volume={0.5} />

      <Lineas cantidad={12} opacidad={0.22} />
      <Ruta x={40} desde={0} dur={V.dur("abris")} paradas={[520, 980, 1420]} />

      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingBottom: 260 }}>
        <Celular at={2} w={620} h={1180} rot={-7}>
          <BarraApp titulo="Locales abiertos" />
          <div style={{ padding: "22px 22px", display: "flex", flexDirection: "column", gap: 16 }}>
            <Local nombre="Don Luis" rubro="Pizzas" minutos="25 min" foto="pizza-plato.webp" off="20% OFF" at={14} destacado />
            <Local nombre="La Esquina" rubro="Hamburguesas" minutos="30 min" foto="burger-doble.webp" at={20} />
            <Local nombre="Doña Rosa" rubro="Empanadas" minutos="20 min" foto="empanadas-sarten.webp" at={26} />
            <Local nombre="El Lomo" rubro="Sándwiches" minutos="35 min" foto="lomo.webp" at={32} />
            <Local nombre="Heladería Sur" rubro="Helados" minutos="15 min" foto="helado.webp" at={38} />
          </div>
        </Celular>
      </AbsoluteFill>

      {/* Arriba y no abajo: la franja de abajo es de los subtítulos. */}
      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 60 }}>
        <Bajada texto="Abiertos ahora, con precio y demora." at={abiertos} size={40} align="center" />
      </AbsoluteFill>
    </Escena>
  );
};

/** Pagás con la tarjeta adentro de la app. No llamás a nadie. */
const Pedis: React.FC = () => {
  const pagas = V.at("pedis", "pagás");
  const listo = V.at("pedis", "listo");
  return (
    <Escena fondo="negro" dur={V.dur("pedis")} trama={false}>
      <Sfx name="tap" at={4} volume={0.6} />
      <Sfx name="cash" at={pagas} volume={0.55} />
      <Sfx name="success" at={listo - 2} volume={0.6} />

      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingBottom: 280 }}>
        <Celular at={0} w={620} h={1080} rot={6}>
          <BarraApp titulo="Tu pedido" />
          <div style={{ padding: 30, display: "flex", flexDirection: "column", gap: 22 }}>
            <Renglon k="1× Muzzarella grande" v="$9.800" at={4} />
            <Renglon k="2× Empanadas de carne" v="$2.400" at={8} />
            <Renglon k="Envío" v="$1.350" at={12} />
            <div style={{ height: 2, background: "rgba(255,255,255,0.1)", margin: "6px 0" }} />
            <Renglon k="Total" v="$13.550" at={16} fuerte />

            <div style={{ height: 18 }} />
            <div
              style={{
                padding: "26px 30px",
                borderRadius: 24,
                background: "rgba(255,255,255,0.05)",
                border: "2px solid rgba(255,255,255,0.1)",
                fontFamily: "Outfit, sans-serif",
                fontSize: 30,
                color: "rgba(255,255,255,0.75)",
                display: "flex",
                justifyContent: "space-between",
              }}
            >
              <span>Visa ••••4218</span>
              <span style={{ color: K.amarillo }}>Cambiar</span>
            </div>

            <div
              style={{
                marginTop: 10,
                padding: "30px 0",
                borderRadius: 999,
                background: K.amarillo,
                color: K.negro,
                textAlign: "center",
                fontFamily: "Archivo, sans-serif",
                fontStyle: "italic",
                fontWeight: 900,
                fontVariationSettings: '"wdth" 112',
                fontSize: 42,
              }}
            >
              Pagar $13.550
            </div>
          </div>
        </Celular>
      </AbsoluteFill>

      <Plato src="ia/empanadas.png" at={listo} size={460} x={830} y={1150} giro={-10} />
      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 70 }}>
        <Titular texto="Sin llamar a *nadie*." at={listo - 6} size={76} align="center" />
      </AbsoluteFill>
    </Escena>
  );
};
