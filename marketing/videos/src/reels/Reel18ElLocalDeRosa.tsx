import React from "react";
import { AbsoluteFill, interpolate, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/r18/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Foto, Plato } from "../kit/foto";
import { Eta, MapaMalargue } from "../kit/mapa";
import { Aviso, Burbuja } from "../kit/mensajes";
import { Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, UI } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { BarraApp, Celular } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 18 — "El local de Rosa". Historia de comercio (~50 s): el viernes de
 * una rotisería antes (WhatsApp, papelitos, vueltos) y ahora (entra cobrado,
 * pasa el rider, el cliente lo sigue). Le habla al dueño de un local, con un
 * personaje en vez de un argumento de venta.
 */
const V = armarVoz(vo as VoData);
export const REEL18_FRAMES = V.total;

export const Reel18ElLocalDeRosa: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={[V.inicioDe("ahora"), V.inicioDe("final"), V.inicioDe("cierre")]} fuerza={0.7}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Rosa">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("antes")} name="El caos">
            <Antes />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("errores")} name="Papelitos">
            <Errores />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("ahora")} name="Ahora">
            <Ahora />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("acepta")} name="Pasa el rider">
            <Escena fondo="negro" dur={V.dur("acepta")} trama={false}>
              <Sfx name="tap" at={V.at("acepta", "acepta")} volume={0.6} />
              <Sfx name="ding" at={V.at("acepta", "rider")} volume={0.5} />
              <Foto src="ia/rosa-feliz.jpg" dur={V.dur("acepta")} oscuro={0.9} zoom={[1.3, 1.45]} foco="75% center" />
              <Arriba texto="Acepta, cocina… y pasa *el rider*." />
            </Escena>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("seguis")} name="En vivo">
            <Seguis />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("final")} name="Ordenado">
            <Escena fondo="negro" dur={V.dur("final")} trama={false}>
              <Sfx name="impact" at={V.at("final", "ordenado")} volume={0.55} />
              <Foto src="ia/rosa-tranquila.jpg" dur={V.dur("final")} oscuro={0.9} zoom={[1.2, 1.05]} />
              <Arriba hora="Viernes · 22:30" texto="El viernes sigue siendo *viernes*." />
              <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", paddingTop: 200 }}>
                <Palabrazo texto="ORDENADO." at={V.at("final", "ordenado")} size={124} />
              </AbsoluteFill>
            </Escena>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="¿Tenés un local? Anotarse es gratis." cta="Pre-inscribí tu local" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("ahora")} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r18/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-historia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Arriba: React.FC<{ hora?: string; texto: string; at?: number }> = ({ hora, texto, at = 2 }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 20, background: "linear-gradient(180deg, rgba(10,10,10,0.75) 0%, rgba(10,10,10,0) 38%)" }}>
    {hora ? <Pastilla texto={hora} at={1} /> : null}
    <Titular texto={texto} at={at} size={90} maxWidth={940} />
  </AbsoluteFill>
);

const Gancho: React.FC = () => (
  <Escena fondo="negro" dur={V.dur("gancho")} trama={false}>
    <Sfx name="whooshLong" at={0} volume={0.4} />
    <Sfx name="pop" at={V.at("gancho", "empanadas")} volume={0.5} />
    <Foto src="ia/rosa-feliz.jpg" dur={V.dur("gancho")} oscuro={0.9} zoom={[1.15, 1.05]} foco="35% center" />
    <Arriba hora="Rotisería · Malargüe" texto="Ella es *Rosa*." />
    <Plato src="ia/empanadas.png" at={V.at("gancho", "empanadas")} size={480} x={760} y={1150} giro={8} />
  </Escena>
);

/** El viernes de antes: los mensajes llueven sobre la foto de Rosa con el teléfono. */
const Antes: React.FC = () => {
  const wa = V.at("antes", "WhatsApp");
  const tel = V.at("antes", "teléfono");
  const pap = V.at("antes", "papelitos");
  return (
    <Escena fondo="negro" dur={V.dur("antes")}>
      <Sfx name="notify" at={wa} volume={0.5} />
      <Sfx name="notify" at={wa + 7} volume={0.5} rate={1.08} />
      <Sfx name="notify" at={tel} volume={0.5} rate={0.94} />
      <Sfx name="notify" at={tel + 7} volume={0.5} rate={1.12} />
      <Sfx name="drop" at={pap} volume={0.5} />
      <Foto src="ia/rosa-mostrador.jpg" dur={V.dur("antes")} oscuro={0.9} zoom={[1.05, 1.25]} />
      <AbsoluteFill style={{ background: "rgba(10,10,10,0.5)" }} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 20 }}>
        <Pastilla texto="Viernes · 21:00" at={1} />
        <Titular texto="Un *caos*." at={3} size={110} />
        <div style={{ height: 10 }} />
        <Aviso app="WhatsApp" texto="Hola Rosa, ¿me guardás una docena?" at={wa} />
        <Aviso app="WhatsApp" texto="¿Hacen envíos a la Villa?" at={wa + 7} x={30} />
        <Aviso app="Llamada perdida" texto="+54 9 260 …" at={tel} canal="llamada" />
        <Aviso app="Llamada perdida" texto="+54 9 260 …" at={tel + 7} x={30} canal="llamada" />
      </AbsoluteFill>
    </Escena>
  );
};

/** Los papelitos se caen, uno se pierde, y falta cambio. */
const Errores: React.FC = () => {
  const perdia = V.at("errores", "perdía");
  const cambio = V.at("errores", "cambio");
  const NOTAS = ["12 carne — Gómez", "6 jyq + 1 pollo", "Docena surtida, San Martín 340", "2 pizzas — ¿pagó?"];
  return (
    <Escena fondo="negro" dur={V.dur("errores")} trama>
      <Sfx name="whoosh" at={perdia} volume={0.5} rate={0.8} />
      <Sfx name="error" at={perdia + 4} volume={0.4} />
      <Sfx name="cash" at={cambio} volume={0.35} rate={0.7} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 30}px ${SEGURO.costado}px 0`, gap: 18 }}>
        <Titular texto="Y siempre alguno se *perdía*." at={1} size={86} maxWidth={940} />
        <div style={{ position: "relative", height: 640 }}>
          {NOTAS.map((n, i) => (
            <Papelito key={i} texto={n} i={i} at={2 + i * 4} cae={i === 2 ? perdia : undefined} />
          ))}
        </div>
        <Burbuja texto="¿tenés cambio de 20 mil? 😬" at={cambio - 6} />
      </AbsoluteFill>
    </Escena>
  );
};

const Papelito: React.FC<{ texto: string; i: number; at: number; cae?: number }> = ({ texto, i, at, cae }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 13, 0.6);
  const caida = cae !== undefined ? interpolate(frame, [cae, cae + 22], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }) : 0;
  const giro = [-6, 5, -3, 7][i];
  return (
    <div
      style={{
        position: "absolute",
        left: 40 + (i % 2) * 440,
        top: 20 + Math.floor(i / 2) * 300,
        width: 400,
        height: 250,
        padding: 26,
        background: "#FFF3A8",
        color: "#2A2A2A",
        fontFamily: "'Comic Sans MS', 'Segoe Print', cursive",
        fontSize: 40,
        lineHeight: 1.2,
        boxShadow: "0 18px 30px rgba(0,0,0,0.45)",
        opacity: t * (1 - caida * 0.6),
        transform: `translateY(${caida * 900}px) rotate(${giro + caida * 70}deg) scale(${0.7 + 0.3 * t})`,
      }}
    >
      {texto}
    </div>
  );
};

/** Ahora: los pedidos entran a la app, cada uno con su dirección y ya pagado. */
const Ahora: React.FC = () => {
  const cobrados = V.at("ahora", "cobrados");
  const dir = V.at("ahora", "dirección");
  return (
    <Escena fondo="negro" dur={V.dur("ahora")} trama>
      <Sfx name="swipe" at={2} volume={0.5} />
      <Sfx name="notify" at={8} volume={0.5} />
      <Sfx name="cash" at={cobrados} volume={0.55} />
      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingTop: 200 }}>
        <Celular at={0} w={620} h={1060} rot={-5}>
          <BarraApp titulo="Pedidos de hoy" />
          <div style={{ padding: 28, display: "flex", flexDirection: "column", gap: 20 }}>
            <Pedido codigo="#8641" detalle="1 docena de carne" dir="San Martín 340" at={8} pagado={cobrados} />
            <Pedido codigo="#8642" detalle="6 jamón y queso + 1 pollo" dir="Barrio Martín Güemes" at={dir} pagado={cobrados + 4} />
            <Pedido codigo="#8643" detalle="Docena surtida" dir="Av. Roca 1120" at={dir + 8} pagado={cobrados + 8} />
          </div>
        </Celular>
      </AbsoluteFill>
      <Arriba texto="Ahora entran *ya cobrados*." at={cobrados - 10} />
    </Escena>
  );
};

const Pedido: React.FC<{ codigo: string; detalle: string; dir: string; at: number; pagado: number }> = ({ codigo, detalle, dir, at, pagado }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 14, 0.6);
  const p = pop(frame, fps, pagado, 12, 0.5);
  return (
    <div style={{ padding: "22px 24px", borderRadius: 22, background: "rgba(255,255,255,0.06)", border: "2px solid rgba(255,255,255,0.1)", fontFamily: UI, color: K.blanco, opacity: t, translate: `${(1 - t) * 80}px 0` }}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
        <span style={{ fontWeight: 700, fontSize: 32 }}>{codigo}</span>
        {frame >= pagado ? (
          <span style={{ padding: "6px 16px", borderRadius: 99, background: "#1E9E5A", fontWeight: 700, fontSize: 24, scale: String(0.7 + 0.3 * p) }}>PAGADO</span>
        ) : null}
      </div>
      <div style={{ fontSize: 28, marginTop: 8 }}>{detalle}</div>
      <div style={{ fontSize: 24, marginTop: 4, color: "rgba(255,255,255,0.6)" }}>📍 {dir}</div>
    </div>
  );
};

/** El cliente lo sigue en vivo; Rosa no sale ni cuenta vueltos. */
const Seguis: React.FC = () => {
  const dur = V.dur("seguis");
  const vueltos = V.at("seguis", "vueltos");
  return (
    <Escena fondo="negro" dur={dur} trama={false} camara={false}>
      <Sfx name="blip" at={4} volume={0.45} />
      <Sfx name="ding" at={dur - 8} volume={0.45} />
      <MapaMalargue recorrido="corto" at={0} desde={6} dur={dur - 14} zoom={2.6} sigue={0.6} etiquetas={["Lo de Rosa", "Cliente"]} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 18, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 32%)" }}>
        <Titular texto="El cliente lo sigue *en vivo*." at={2} size={84} maxWidth={940} />
        <div>
          <Eta at={4} desde={6} dur={dur - 14} minutos={6} />
        </div>
        <Bajada texto="Sin salir a repartir. Sin vueltos." at={vueltos - 8} size={42} />
      </AbsoluteFill>
    </Escena>
  );
};
