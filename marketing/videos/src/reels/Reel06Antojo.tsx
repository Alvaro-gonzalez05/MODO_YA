import React from "react";
import { AbsoluteFill, Series } from "remotion";
import vo from "../../public/vo/r06/vo.json";
import { Cierre } from "../kit/cierre";
import { Escena } from "../kit/escena";
import { Plato } from "../kit/foto";
import { Barrido, Lineas, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { BarraApp, Celular, Local } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 06 — "Antojo". El más rápido: un plato por golpe, al ritmo de la voz.
 *
 * Cada comida cae de golpe con su nombre enorme. Sin explicar nada hasta el
 * final: es para frenar el pulgar en el feed, no para contar la app.
 */
const V = armarVoz(vo as VoData);
export const REEL06_FRAMES = V.total;

const PLATOS: { id: string; palabra: string; src: string; color: string }[] = [
  { id: "pizza", palabra: "¿PIZZA?", src: "ia/pizza.png", color: K.amarillo },
  { id: "empanadas", palabra: "¿EMPANADAS?", src: "ia/empanadas.png", color: K.blanco },
  { id: "lomo", palabra: "¿UN LOMO?", src: "ia/lomo.png", color: K.amarillo },
  { id: "burger", palabra: "¿BURGER?", src: "ia/burger.png", color: K.blanco },
  { id: "helado", palabra: "¿HELADO?", src: "ia/helado.png", color: K.amarillo },
];

export const Reel06Antojo: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={[...PLATOS.map((p) => V.inicioDe(p.id)), V.inicioDe("todo"), V.inicioDe("cierre")]} fuerza={1.3}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="¿Qué pinta?">
            <Escena fondo="amarillo" dur={V.dur("gancho")} trama={false}>
              <Sfx name="impact" at={1} volume={0.6} />
              <Lineas cantidad={18} color={K.negro} opacidad={0.2} velocidad={1.5} />
              <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", paddingBottom: 200 }}>
                <Palabrazo texto="¿QUÉ PINTA" at={1} size={150} color={K.negro} />
                <Palabrazo texto="HOY?" at={6} size={230} color={K.negro} />
              </AbsoluteFill>
            </Escena>
          </Series.Sequence>
          {PLATOS.map((p, i) => (
            <Series.Sequence key={p.id} durationInFrames={V.dur(p.id)} name={p.palabra}>
              <Golpazo {...p} i={i} />
            </Series.Sequence>
          ))}
          <Series.Sequence durationInFrames={V.dur("todo")} name="Una sola app">
            <Todo />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Pedí, y llega ya." cta="Descargá la app" at={2} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      {PLATOS.map((p, i) => (i % 2 ? <Barrido key={p.id} at={V.inicioDe(p.id)} dur={8} /> : null))}

      <Subtitulos paginas={V.paginas} ocultarDesde={0} />
      <PistaVoz src="vo/r06/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** Un plato: cae, la palabra enorme arriba, rayas de velocidad atrás. */
const Golpazo: React.FC<{ id: string; palabra: string; src: string; color: string; i: number }> = ({ id, palabra, src, color, i }) => (
  <Escena fondo="negro" dur={V.dur(id)} trama={false}>
    <Sfx name={i % 2 ? "whip" : "whoosh"} at={0} volume={0.5} />
    <Sfx name="impact" at={3} volume={0.5} rate={1 + i * 0.05} />
    <Lineas cantidad={16} opacidad={0.3} velocidad={1.8} color={color} />
    {/* resplandor de la marca detrás del plato */}
    <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 56%, rgba(245,197,24,0.16), transparent 55%)" }} />
    <Plato src={src} at={2} size={900} x={540} y={1060} giro={i % 2 ? 5 : -5} rota={i === 0 ? 0.5 : 0} />
    <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba + 20 }}>
      {/* El tamaño sale del largo: "¿EMPANADAS?" a 160 px no entraba en 1080. */}
      <Palabrazo texto={palabra} at={0} size={Math.min(160, 940 / (palabra.length * 0.82))} color={color} />
    </AbsoluteFill>
  </Escena>
);

/** Todo eso, en una app: la lista de locales de Malargüe. */
const Todo: React.FC = () => (
  <Escena fondo="negro" dur={V.dur("todo")} trama>
    <Sfx name="swipe" at={2} volume={0.5} />
    <Sfx name="pop" at={10} volume={0.4} />
    <Sfx name="pop" at={15} volume={0.4} rate={1.08} />
    <Sfx name="pop" at={20} volume={0.4} rate={0.94} />
    <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 40 }}>
      <Titular texto="Todo, en *una sola app*." at={2} size={84} align="center" maxWidth={900} />
    </AbsoluteFill>
    <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingTop: 260 }}>
      <Celular at={0} w={600} h={1040} rot={-6}>
        <BarraApp titulo="Abiertos ahora" />
        <div style={{ padding: 22, display: "flex", flexDirection: "column", gap: 16 }}>
          <Local nombre="Don Luis" rubro="Pizzas" minutos="25 min" foto="pizza-plato.webp" off="20% OFF" at={8} destacado />
          <Local nombre="Doña Rosa" rubro="Empanadas" minutos="20 min" foto="empanadas-sarten.webp" at={13} />
          <Local nombre="El Lomo" rubro="Sándwiches" minutos="35 min" foto="lomo.webp" at={18} />
          <Local nombre="La Esquina" rubro="Hamburguesas" minutos="30 min" foto="burger-doble.webp" at={23} />
          <Local nombre="Heladería Sur" rubro="Helados" minutos="15 min" foto="helado.webp" at={28} />
        </div>
      </Celular>
    </AbsoluteFill>
  </Escena>
);
