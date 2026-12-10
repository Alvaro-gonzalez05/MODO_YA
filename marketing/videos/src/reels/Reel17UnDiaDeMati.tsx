import React from "react";
import { AbsoluteFill, Easing, interpolate, Series } from "remotion";
import vo from "../../public/vo/r17/vo.json";
import { Cierre } from "../kit/cierre";
import { Celular3D } from "../kit/celular3d";
import { Escena, Golpe } from "../kit/escena";
import { Foto } from "../kit/foto";
import { MapaMalargue } from "../kit/mapa";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { Codigo, Paso } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 17 — "Un día de Mati". Mini documental (~50 s) de un rider: se conecta,
 * hace un pedido, un mandado, y se desconecta cuando quiere. La hora va arriba
 * en cada escena para que se sienta el paso de la jornada.
 *
 * No promete ganancias: cuenta cómo funciona. "No compra ni pone plata" es
 * textual de la pantalla de mandados de la app.
 */
const V = armarVoz(vo as VoData);
export const REEL17_FRAMES = V.total;

const suave = { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.65, 0, 0.35, 1) } as const;

export const Reel17UnDiaDeMati: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={[V.inicioDe("primero"), V.inicioDe("mandado"), V.inicioDe("cierre")]} fuerza={0.6}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Mati">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("conecta")} name="Conectarme">
            <Conecta />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("primero")} name="Primer viaje">
            <Viaje id="primero" hora="19:20 · Primer viaje" titulo="La app le marca *el camino*." recorrido="centro" etiquetas={["Pizzería", "Cliente"]} />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("entrega")} name="Entrega">
            <Entrega />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("mandado")} name="Mandado">
            <Viaje id="mandado" hora="20:40 · Mandado" titulo="Un *sobre*, de punta a punta." recorrido="largo" etiquetas={["Retira", "Entrega"]} bajada="No compra ni pone plata: solo lleva y trae." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("papeles")} name="Papeles">
            <Papeles />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierra")} name="Se desconecta">
            <Escena fondo="negro" dur={V.dur("cierra")} trama={false}>
              <Sfx name="toggle" at={V.at("cierra", "desconecta")} volume={0.5} />
              <Foto src="ia/rider-noche.jpg" dur={V.dur("cierra")} oscuro={0.95} zoom={[1.2, 1.05]} />
              <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(10,10,10,0.75) 0%, rgba(10,10,10,0.3) 40%, rgba(10,10,10,0) 60%)" }} />
              <Arriba hora="23:00 · Desconectado" texto="En *sus horarios*." at={V.at("cierra", "sus") - 6} />
            </Escena>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Repartí en Malargüe, en tus horarios." cta="Sumate como rider" at={4} riders />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("conecta")} color={K.negro} dur={8} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r17/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-jornada" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Arriba: React.FC<{ hora?: string; texto: string; at?: number }> = ({ hora, texto, at = 2 }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 20 }}>
    {hora ? <Pastilla texto={hora} at={1} /> : null}
    <Titular texto={texto} at={at} size={92} maxWidth={940} />
  </AbsoluteFill>
);

const Gancho: React.FC = () => (
  <Escena fondo="negro" dur={V.dur("gancho")} trama={false}>
    <Sfx name="whooshLong" at={0} volume={0.4} />
    <Foto src="ia/rider-casco.jpg" dur={V.dur("gancho")} oscuro={0.9} zoom={[1.05, 1.2]} />
    <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(10,10,10,0.7) 0%, rgba(10,10,10,0) 45%)" }} />
    <AbsoluteFill style={{ padding: `${SEGURO.arriba - 20}px ${SEGURO.costado}px 0`, gap: 18 }}>
      <Pastilla texto="Rider · Malargüe" at={2} />
      <Titular texto="Él es *Mati*." at={V.at("gancho", "Mati") - 4} size={130} />
      <Bajada texto="Hace un mes que reparte con MODO YA." at={V.at("gancho", "hace") - 4} size={44} />
    </AbsoluteFill>
  </Escena>
);

/** La app real del rider: pasa de "Desconectado" a "Conectado". */
const Conecta: React.FC = () => {
  const dur = V.dur("conecta");
  const tap = V.at("conecta", "Conectarme");
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 62%, rgba(245,197,24,0.2), transparent 55%)" }} />
      <Lineas cantidad={10} opacidad={0.18} desde={tap} />
      <Sfx name="tap" at={tap} volume={0.7} />
      <Sfx name="powerup" at={tap + 4} volume={0.45} />
      <Celular3D
        ancho={600}
        riders
        mov={(f) => ({
          ry: interpolate(f, [0, 22, tap, tap + 14, dur], [160, -12, -12, 10, 4], suave),
          rx: 8,
          y: interpolate(f, [0, 22], [420, 130], suave),
          s: interpolate(f, [0, 22], [0.6, 0.9], suave),
        })}
        pasos={[
          {
            src: "app/rider-inicio.jpg",
            desde: 0,
            parches: [
              { x: 36, y: 104, w: 300, h: 42, texto: "Conectado", size: 29, color: "#1E9E5A", desde: tap + 3 },
              { x: 36, y: 144, w: 330, h: 22, texto: "Te llegan los viajes cerca tuyo", size: 15, peso: 400, color: "#5B5B66", desde: tap + 3 },
              { x: 41, y: 179, w: 350, h: 46, texto: "Conectado ✓", size: 20, fondo: "#141414", color: "#FFFFFF", radio: 23, centrado: true, desde: tap + 3 },
            ],
          },
        ]}
        toques={[{ x: 216, y: 202, at: tap }]}
      />
      <Arriba hora="19:00 · Sale del taller" texto="Casco, y *Conectarme*." />
    </Escena>
  );
};

/** Un viaje sobre el mapa real; la moto sale cuando la voz nombra el camino. */
const Viaje: React.FC<{
  id: "primero" | "mandado";
  hora: string;
  titulo: string;
  recorrido: "centro" | "largo";
  etiquetas: string[];
  bajada?: string;
}> = ({ id, hora, titulo, recorrido, etiquetas, bajada }) => {
  const dur = V.dur(id);
  const sale = Math.min(30, Math.round(dur * 0.25));
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <Sfx name="zapup" at={sale} volume={0.4} />
      <Sfx name="ding" at={dur - 10} volume={0.45} />
      <MapaMalargue
        recorrido={recorrido}
        at={0}
        desde={sale}
        dur={dur - sale - 12}
        zoom={(f) => 1.2 + Math.min(1, f / 40) * 0.8}
        sigue={(f) => Math.min(0.75, f / 50)}
        etiquetas={etiquetas}
        nombres
      />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 20, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 30%)" }}>
        <Pastilla texto={hora} at={1} />
        <Titular texto={titulo} at={4} size={84} maxWidth={940} />
        {bajada ? <Bajada texto={bajada} at={V.at("mandado", "solo") - 8} size={40} /> : null}
      </AbsoluteFill>
    </Escena>
  );
};

const Entrega: React.FC = () => {
  const codigo = V.at("entrega", "código");
  const entregado = V.at("entrega", "entregado");
  return (
    <Escena fondo="negro" dur={V.dur("entrega")} trama={false}>
      <Sfx name="ding" at={2} volume={0.5} />
      <Sfx name="success" at={entregado} volume={0.45} />
      <Foto src="ia/rider-puerta.jpg" dur={V.dur("entrega")} oscuro={0.85} zoom={[1.1, 1.2]} />
      <Arriba hora="19:31 · En la puerta" texto="El cliente dice *el código*." />
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", paddingTop: 320 }}>
        <Codigo valor="7350" at={codigo + 4} size={90} />
        <div style={{ height: 24 }} />
        <Bajada texto="✓ Pedido entregado" at={entregado} size={46} align="center" color={K.amarillo} />
      </AbsoluteFill>
    </Escena>
  );
};

/** La documentación real de la app, y cada papel se tilda cuando se nombra. */
const Papeles: React.FC = () => {
  const dur = V.dur("papeles");
  const lic = V.at("papeles", "licencia");
  const seg = V.at("papeles", "seguro");
  const dni = V.at("papeles", "DNI");
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <AbsoluteFill style={{ background: "radial-gradient(circle at 30% 60%, rgba(245,197,24,0.18), transparent 55%)" }} />
      <Sfx name="whip" at={0} volume={0.45} />
      {[lic, seg, dni].map((a, i) => (
        <Sfx key={i} name="pop" at={a} volume={0.5} rate={1 + i * 0.07} />
      ))}
      <Sfx name="success2" at={V.at("papeles", "aprobado")} volume={0.45} />
      <Celular3D
        ancho={520}
        riders
        mov={(f) => ({ ry: interpolate(f, [0, 20, dur], [-150, 18, 24], suave), rx: 6, x: -170, y: 160, s: interpolate(f, [0, 20], [0.6, 0.85], suave) })}
        pasos={[{ src: "app/rider-documentos.jpg", desde: 0 }]}
        capas={[{ x: 20, y: 114, w: 392, h: 132, at: V.at("papeles", "aprobado") - 4, z: 200 }]}
      />
      <Arriba hora="Siempre" texto="Papeles *al día*." />
      <AbsoluteFill style={{ justifyContent: "center", paddingLeft: 610, paddingRight: 40, paddingTop: 260, gap: 26 }}>
        <Paso texto="Licencia" at={lic - 2} hecho={lic + 4} />
        <Paso texto="Seguro" at={seg - 2} hecho={seg + 4} />
        <Paso texto="DNI" at={dni - 2} hecho={dni + 4} />
      </AbsoluteFill>
    </Escena>
  );
};
