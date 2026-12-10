import React from "react";
import { AbsoluteFill, Series, useCurrentFrame } from "remotion";
import vo from "../../public/vo/r16/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Mano } from "../kit/celular3d";
import { Escena, Golpe } from "../kit/escena";
import { Foto, Plato } from "../kit/foto";
import { Eta, MapaMalargue } from "../kit/mapa";
import { Burbuja, Reloj } from "../kit/mensajes";
import { Nieve, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { BarraApp, Celular, Codigo, Renglon } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { PARCHES_INICIO } from "./Reel11PorDentro";

/**
 * REEL 16 — "La previa". Historia larga (~50 s): seis amigos, partido en media
 * hora, la heladera vacía y nadie quiere salir. Se cuenta con calma —una
 * escena por momento, la hora arriba como en una crónica— y con golpes solo en
 * los remates, no en cada corte.
 */
const V = armarVoz(vo as VoData);
export const REEL16_FRAMES = V.total;

const ESCENAS: [string, string, React.FC][] = [
  ["gancho", "La heladera", () => <Gancho />],
  ["problema", "Nadie sale", () => <Problema />],
  ["grupo", "La discusión", () => <Grupo />],
  ["app", "MODO YA", () => <App />],
  ["pedido", "El pedido", () => <Pedido />],
  ["espera", "La moto", () => <Espera />],
  ["llega", "El timbre", () => <Llega />],
  ["final", "Partido, pizza, amigos", () => <Final />],
];

export const Reel16LaPrevia: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={[V.inicioDe("app"), V.inicioDe("llega"), V.inicioDe("cierre")]} fuerza={0.7}>
        <Series>
          {ESCENAS.map(([id, nombre, C]) => (
            <Series.Sequence key={id} durationInFrames={V.dur(id)} name={nombre}>
              <C />
            </Series.Sequence>
          ))}
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Para que la previa sea en casa." cta="Descargá la app" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("app")} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r16/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-historia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** La hora arriba, como un cartel de crónica, y el título de la escena. */
const Arriba: React.FC<{ hora?: string; texto: string; at?: number; size?: number }> = ({ hora, texto, at = 2, size = 92 }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 20 }}>
    {hora ? <Pastilla texto={hora} at={1} /> : null}
    <Titular texto={texto} at={at} size={size} maxWidth={940} />
  </AbsoluteFill>
);

const Gancho: React.FC = () => {
  const frame = useCurrentFrame();
  const vacia = V.at("gancho", "vacía");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")} trama={false}>
      <Sfx name="whooshLong" at={0} volume={0.4} />
      <Sfx name="open" at={vacia - 8} volume={0.6} />
      <Sfx name="boing" at={vacia} volume={0.45} rate={0.8} />
      {frame < vacia - 6 ? (
        <Foto src="ia/amigos-sillon.jpg" dur={vacia} oscuro={0.85} zoom={[1.05, 1.18]} />
      ) : (
        <Foto src="ia/heladera-vacia.jpg" dur={60} oscuro={0.8} zoom={[1.2, 1.1]} />
      )}
      {frame < vacia - 6 ? (
        <Arriba hora="Sábado · 21:30" texto="Partido en *media hora*." />
      ) : (
        <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba + 40 }}>
          <Palabrazo texto="VACÍA." at={vacia} size={220} color={K.blanco} />
        </AbsoluteFill>
      )}
    </Escena>
  );
};

/** Tres razones para no salir, una por una, sobre la calle helada. */
const Problema: React.FC = () => {
  const frio = V.at("problema", "frío");
  const auto = V.at("problema", "auto");
  const cerro = V.at("problema", "cerró");
  return (
    <Escena fondo="negro" dur={V.dur("problema")} trama={false}>
      <Sfx name="thud" at={frio} volume={0.5} />
      <Sfx name="thud" at={auto} volume={0.5} rate={1.08} />
      <Sfx name="error" at={cerro} volume={0.4} />
      <Foto src="ia/calle-invierno.jpg" dur={V.dur("problema")} oscuro={0.9} zoom={[1.1, 1.25]} />
      <Nieve cantidad={60} viento={5} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 26 }}>
        <Titular texto="Afuera, *2°*." at={frio - 4} size={110} />
        <Titular texto="El auto, *no está*." at={auto - 4} size={90} />
        <Titular texto="El kiosco, *cerrado*." at={cerro - 4} size={90} />
      </AbsoluteFill>
    </Escena>
  );
};

/** El grupo discute y el reloj corre. */
const Grupo: React.FC = () => {
  const reloj = V.at("grupo", "reloj");
  return (
    <Escena fondo="negro" dur={V.dur("grupo")} trama={false}>
      <Sfx name="notify" at={V.at("grupo", "pizza")} volume={0.45} />
      <Sfx name="notify" at={V.at("grupo", "empanadas")} volume={0.45} rate={1.1} />
      <Sfx name="notify" at={V.at("grupo", "lomo")} volume={0.45} rate={0.93} />
      <Sfx name="tick" at={reloj} volume={0.5} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 20}px ${SEGURO.costado}px 0`, gap: 22 }}>
        <Pastilla texto="Grupo · La previa 🏆" at={1} />
        {/* el chat más grande: en la escena larga, si no, sobra mucho negro */}
        <div style={{ zoom: 1.4, display: "flex", flexDirection: "column", gap: 18, marginTop: 10 }}>
        <Burbuja texto="pizza y listo 🍕" at={V.at("grupo", "pizza") - 4} />
        <Burbuja texto="nooo empanadas" at={V.at("grupo", "empanadas") - 4} mia />
        <Burbuja texto="el lomo de siempre, no se discute" at={V.at("grupo", "lomo") - 4} />
        </div>
        <div style={{ height: 24 }} />
        <div style={{ display: "flex", justifyContent: "center" }}>
          <Reloj at={reloj - 6} desde={0} hasta={20} dur={30} />
        </div>
      </AbsoluteFill>
    </Escena>
  );
};

/** Juli saca el celu: la app real, en la mano. */
const App: React.FC = () => {
  const abiertos = V.at("app", "abiertos");
  return (
    <Escena fondo="negro" dur={V.dur("app")} trama={false} camara={false}>
      <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 62%, rgba(245,197,24,0.22), transparent 58%)" }} />
      <Sfx name="whooshLong" at={0} volume={0.45} />
      <Sfx name="ding" at={abiertos} volume={0.45} />
      <Mano
        pasos={[{ src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO }]}
        mov={(f) => {
          const t = pop(f, 30, 2, 13, 0.9);
          return { y: 110 + (1 - t) * 1500 + Math.sin(f / 20) * 6, rz: (1 - t) * 14 };
        }}
      />
      <Arriba texto="Juli abre *MODO YA*." />
    </Escena>
  );
};

/** El pedido y el pago con tarjeta, con la comida volando alrededor del celular. */
const Pedido: React.FC = () => {
  const tarjeta = V.at("pedido", "tarjeta");
  const docena = V.at("pedido", "docena");
  return (
    <Escena fondo="negro" dur={V.dur("pedido")} trama>
      <Sfx name="pop" at={4} volume={0.5} />
      <Sfx name="pop" at={docena} volume={0.5} rate={1.1} />
      <Sfx name="cash" at={tarjeta} volume={0.55} />
      <Plato src="ia/pizza.png" at={2} size={420} x={220} y={1180} giro={-10} />
      <Plato src="ia/empanadas.png" at={docena} size={400} x={880} y={1200} giro={10} />
      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingBottom: 260 }}>
        <Celular at={0} w={600} h={980} rot={5}>
          <BarraApp titulo="Tu pedido" />
          <div style={{ padding: 30, display: "flex", flexDirection: "column", gap: 22 }}>
            <Renglon k="2× Muzzarella grande" v="$19.600" at={4} />
            <Renglon k="1 docena de empanadas" v="$9.400" at={docena} />
            <Renglon k="Envío" v="$1.350" at={docena + 6} />
            <Renglon k="Total" v="$30.350" at={docena + 12} fuerte />
            <div style={{ marginTop: 18, padding: "28px 0", borderRadius: 999, background: K.amarillo, color: K.negro, textAlign: "center", ...titulo(38, 112) }}>
              Pagar con tarjeta
            </div>
          </div>
        </Celular>
      </AbsoluteFill>
      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 60 }}>
        <Bajada texto="Nadie junta plata." at={tarjeta + 4} size={46} align="center" />
      </AbsoluteFill>
    </Escena>
  );
};

/** La moto cruzando Malargüe, con los nombres de las avenidas. */
const Espera: React.FC = () => {
  const dur = V.dur("espera");
  const moto = V.at("espera", "moto");
  const celu = V.at("espera", "celu");
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <Sfx name="blip" at={moto} volume={0.5} />
      <Sfx name="riser" at={moto + 10} volume={0.25} />
      <MapaMalargue
        recorrido="largo"
        alReves
        at={0}
        desde={moto}
        dur={dur - moto - 6}
        zoom={(f) => 1.2 + Math.min(1, Math.max(0, f - moto) / 40) * 0.9}
        sigue={(f) => Math.min(0.8, Math.max(0, f - moto) / 40)}
        etiquetas={["Pizzería", "Lo de Fede"]}
        nombres
      />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 20, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 30%)" }}>
        <Pastilla texto="21:48 · En camino" at={1} />
        <Titular texto="Todos mirando *el celu*." at={celu - 6} size={88} maxWidth={940} />
        <div>
          <Eta at={moto} desde={moto} dur={dur - moto - 6} minutos={9} />
        </div>
      </AbsoluteFill>
    </Escena>
  );
};

/** El timbre, el código y las cajas. */
const Llega: React.FC = () => {
  const codigo = V.at("llega", "código");
  return (
    <Escena fondo="negro" dur={V.dur("llega")} trama={false}>
      <Sfx name="ding" at={2} volume={0.6} />
      <Sfx name="ding" at={10} volume={0.6} rate={0.84} />
      <Sfx name="success" at={codigo + 10} volume={0.45} />
      <Foto src="ia/rider-puerta.jpg" dur={V.dur("llega")} oscuro={0.85} zoom={[1.15, 1.05]} />
      <Arriba hora="21:59 · ¡Timbre!" texto="Justo para el *arranque*." />
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", paddingTop: 300 }}>
        <Bajada texto="Código de entrega" at={codigo - 4} size={40} align="center" />
        <div style={{ height: 18 }} />
        <Codigo valor="4821" at={codigo} size={90} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Partido. Pizza. Amigos. Una palabra por golpe sobre el festejo. */
const Final: React.FC = () => {
  const palabras: [string, string][] = [
    ["Partido", "PARTIDO."],
    ["Pizza", "PIZZA."],
    ["Amigos", "AMIGOS."],
  ];
  const sillon = V.at("final", "sillón");
  return (
    <Escena fondo="negro" dur={V.dur("final")} trama={false}>
      <Foto src="ia/amigos-festejo.jpg" dur={V.dur("final")} oscuro={0.85} zoom={[1.2, 1.05]} />
      {palabras.map(([w], i) => (
        <Sfx key={w} name="impact" at={V.at("final", w)} volume={0.45} rate={1 + i * 0.06} />
      ))}
      <Sfx name="success2" at={sillon} volume={0.4} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 6 }}>
        {palabras.map(([w, t], i) => (
          <Palabrazo key={w} texto={t} at={V.at("final", w)} size={150} color={i === 1 ? K.amarillo : K.blanco} />
        ))}
        <div style={{ height: 20 }} />
        <Bajada texto="Y nadie se movió del sillón." at={sillon - 8} size={46} />
      </AbsoluteFill>
    </Escena>
  );
};
