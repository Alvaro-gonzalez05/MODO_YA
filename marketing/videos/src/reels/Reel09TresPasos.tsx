import React from "react";
import { AbsoluteFill, Series } from "remotion";
import vo from "../../public/vo/r09/vo.json";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Plato } from "../kit/foto";
import { MapaMalargue } from "../kit/mapa";
import { Lineas, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { BarraApp, Celular, Local, Renglon } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 09 — "Tres pasos". El tutorial: cómo se pide, con el celular en
 * primer plano y un número enorme por paso. Sirve también fijado arriba de
 * todo en el perfil, para el que llega por primera vez.
 */
const V = armarVoz(vo as VoData);
export const REEL09_FRAMES = V.total;

export const Reel09TresPasos: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["uno", "dos", "tres", "cierre"].map(V.inicioDe)}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Tres pasos">
            <Escena fondo="amarillo" dur={V.dur("gancho")} trama={false}>
              <Sfx name="impact" at={2} volume={0.6} />
              <Lineas cantidad={16} color={K.negro} opacidad={0.18} />
              <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", gap: 10, paddingBottom: 280 }}>
                <Palabrazo texto="PEDIR ES" at={1} size={120} color={K.negro} />
                <Palabrazo texto="1 · 2 · 3" at={V.at("gancho", "tres")} size={220} color={K.negro} />
              </AbsoluteFill>
            </Escena>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("uno")} name="Elegís">
            <Paso n="1" texto="Elegís." dur={V.dur("uno")}>
              <BarraApp titulo="Abiertos ahora" />
              <div style={{ padding: 22, display: "flex", flexDirection: "column", gap: 16 }}>
                <Local nombre="Don Luis" rubro="Pizzas" minutos="25 min" foto="pizza-plato.webp" off="20% OFF" at={6} destacado />
                <Local nombre="Doña Rosa" rubro="Empanadas" minutos="20 min" foto="empanadas-sarten.webp" at={10} />
                <Local nombre="El Lomo" rubro="Sándwiches" minutos="35 min" foto="lomo.webp" at={14} />
                <Local nombre="Heladería Sur" rubro="Helados" minutos="15 min" foto="helado.webp" at={18} />
              </div>
            </Paso>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("dos")} name="Pagás">
            <Paso n="2" texto="Pagás." dur={V.dur("dos")}>
              <BarraApp titulo="Tu pedido" />
              <div style={{ padding: 28, display: "flex", flexDirection: "column", gap: 20 }}>
                <Renglon k="1× Muzzarella" v="$9.800" at={4} />
                <Renglon k="Envío" v="$1.350" at={8} />
                <Renglon k="Total" v="$11.150" at={12} fuerte />
                <div style={{ marginTop: 16, padding: "26px 0", borderRadius: 999, background: K.amarillo, color: K.negro, textAlign: "center", ...titulo(38, 112) }}>
                  Pagar con tarjeta
                </div>
              </div>
              <Sfx name="cash" at={V.at("dos", "tarjeta")} volume={0.5} />
            </Paso>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("tres")} name="Lo seguís">
            <Paso n="3" texto="Lo seguís." dur={V.dur("tres")}>
              <MapaMalargue recorrido="centro" at={0} desde={6} dur={V.dur("tres") - 14} zoom={2.6} sigue={0.6} ancho={560} alto={1090} etiquetas={["", "Tu casa"]} />
            </Paso>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Así de fácil." cta="Descargá la app" at={2} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("uno")} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r09/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** Un paso: el número gigante atrás, el título arriba y el celular. */
const Paso: React.FC<{ n: string; texto: string; dur: number; children: React.ReactNode }> = ({ n, texto, dur, children }) => (
  <Escena fondo="negro" dur={dur} trama>
    <Sfx name="whoosh" at={0} volume={0.45} />
    <Sfx name="pop" at={3} volume={0.45} />
    {/* el número, enorme y recortado detrás del celular */}
    <AbsoluteFill style={{ justifyContent: "center", alignItems: "flex-start", paddingLeft: 10, paddingBottom: 300 }}>
      <div style={{ ...titulo(900, 100), color: "rgba(245,197,24,0.16)", lineHeight: 0.8 }}>{n}</div>
    </AbsoluteFill>
    <AbsoluteFill style={{ padding: `${SEGURO.arriba - 50}px ${SEGURO.costado}px 0`, flexDirection: "row", alignItems: "baseline", gap: 24 }}>
      <span style={{ ...titulo(130, 120), color: K.amarillo }}>{n}</span>
      <Titular texto={texto} at={2} size={100} />
    </AbsoluteFill>
    <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingTop: 280 }}>
      <Celular at={0} w={590} h={1120} rot={n === "2" ? 7 : -7}>
        {children}
      </Celular>
    </AbsoluteFill>
    {n === "3" ? <Plato src="ia/pizza.png" at={dur - 18} size={380} x={860} y={1180} giro={10} /> : null}
  </Escena>
);
