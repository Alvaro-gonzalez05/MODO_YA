import React from "react";
import { AbsoluteFill, Easing, interpolate, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/r19/vo.json";
import mano from "../mapa/mano.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Dedo, enPantalla, Mano, pantallaDeMano } from "../kit/celular3d";
import { Escena, Golpe } from "../kit/escena";
import { Foto, Plato } from "../kit/foto";
import { Contador, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo, UI } from "../kit/tokens";
import { Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { PARCHES_INICIO } from "./Reel11PorDentro";

/**
 * REEL 19 — "Calor". El espejo de los reels de invierno: mediodía de verano
 * en Malargüe, 34 grados, nadie quiere salir. Adentro de la app REAL se busca
 * "helado", se agrega al pedido y un rider lo deja en la puerta.
 */
const V = armarVoz(vo as VoData);
export const REEL19_FRAMES = V.total;

const BAJA = 90;
const P = pantallaDeMano();
const k = P.w / 432;
/** Un punto de la captura, en px del cuadro (para que el dedo toque justo ahí). */
const alCuadro = (x: number, y: number) => {
  const q = enPantalla(P.w, P.h, x, y);
  return { x: mano.x * 1080 + q.left, y: mano.y * 1920 + BAJA + q.top };
};

export const Reel19Calor: React.FC = () => {
  const app = V.inicioDe("app");
  const pedis = V.inicioDe("pedis");
  const rider = V.inicioDe("rider");
  const escribe = app + V.at("app", "helado") - 8;
  const tapHelado = pedis + V.at("pedis", "dulce");
  const tapBebida = pedis + V.at("pedis", "gaseosa");
  const confirma = pedis + V.at("pedis", "pinte") - 4;

  const mov = (f: number) => {
    const t = pop(f, 30, app - 6, 13, 0.9);
    const sale = interpolate(f, [rider - 12, rider + 2], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.in(Easing.cubic) });
    return { y: BAJA + (1 - t) * 1500 + sale * 1700 + Math.sin(f / 20) * 6, rz: (1 - t) * -14 + Math.sin(f / 26) * 0.8 + sale * 10 };
  };
  const dedoHelado = alCuadro(378, 308);
  const dedoBebida = alCuadro(378, 400);

  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="34 grados">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("salir")} name="Ni loco">
            <NiLoco />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("app") + V.dur("pedis")} name="La app">
            <Escena fondo="negro" dur={V.dur("app") + V.dur("pedis")} camara={false}>
              <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 62%, rgba(255,140,40,0.25), transparent 60%)" }} />
            </Escena>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("rider")} name="En la puerta">
            <Puerta />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="El calor, que se quede afuera." cta="Pedí desde la app" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>

        {/* La mano con la app va por encima de las dos escenas del medio */}
        <Sfx name="whooshLong" at={app - 8} volume={0.5} />
        <Sfx name="thud" at={app + 4} volume={0.45} />
        <Sfx name="keyboard" at={escribe} volume={0.35} />
        <Sfx name="swipe" at={pedis - 2} volume={0.4} />
        <Sfx name="tap" at={tapHelado} volume={0.7} />
        <Sfx name="pop" at={tapHelado + 2} volume={0.5} />
        <Sfx name="tap" at={tapBebida} volume={0.7} />
        <Sfx name="pop" at={tapBebida + 2} volume={0.5} />
        <Sfx name="cash" at={confirma} volume={0.45} />
        <Sfx name="whip" at={rider - 12} volume={0.5} />

        <Entre desde={app - 10} hasta={rider + 4}>
          <Punch en={[tapHelado, tapBebida]} fuerza={0.45}>
            <Mano
              mov={mov}
              pasos={[{ src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO }]}
              toques={[
                { x: 378, y: 308, at: tapHelado },
                { x: 378, y: 400, at: tapBebida },
              ]}
            >
              <Busqueda at={escribe} />
              <Resultados at={pedis} helado={tapHelado} bebida={tapBebida} />
              <Confirmado at={confirma} />
            </Mano>
            <Dedo x={dedoHelado.x} y={dedoHelado.y} at={tapHelado} />
            <Dedo x={dedoBebida.x} y={dedoBebida.y} at={tapBebida} />
            {/* Lo que se agrega salta afuera del celu, a los costados */}
            <Fuera hasta={rider - 10}>
              {/* a la izquierda y arriba a la derecha: abajo están la mano y el dedo */}
              <Plato src="ia/helado.png" at={tapHelado + 2} size={360} x={170} y={1000} giro={-10} />
              <Plato src="ia/bebida-fria.png" at={tapBebida + 2} size={340} x={930} y={690} giro={8} />
            </Fuera>
          </Punch>
        </Entre>

        {/* Títulos de la parte de la app, arriba del celular */}
        <Arriba desde={app} hasta={pedis} texto="Buscás *helado*." />
        <Arriba desde={pedis} hasta={rider - 8} texto="Lo que *pinte*." />

        <Golpe at={V.inicioDe("salir")} />
        <Golpe at={rider} color={K.blanco} dur={6} />
        <Golpe at={V.inicioDe("cierre")} />

        <Subtitulos paginas={V.paginas} ocultarDesde={app} />
        <PistaVoz src="vo/r19/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-verano" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

const Entre: React.FC<{ desde: number; hasta: number; children: React.ReactNode }> = ({ desde, hasta, children }) => {
  const f = useCurrentFrame();
  return f >= desde && f < hasta ? <>{children}</> : null;
};

const Fuera: React.FC<{ hasta: number; children: React.ReactNode }> = ({ hasta, children }) => {
  const frame = useCurrentFrame();
  const o = interpolate(frame, [hasta - 6, hasta], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return <AbsoluteFill style={{ opacity: o }}>{children}</AbsoluteFill>;
};

const Arriba: React.FC<{ desde: number; hasta: number; texto: string }> = ({ desde, hasta, texto }) => {
  const frame = useCurrentFrame();
  if (frame < desde || frame >= hasta) return null;
  return (
    <AbsoluteFill style={{ padding: `${SEGURO.arriba - 80}px ${SEGURO.costado}px 0` }}>
      <Titular texto={texto} at={desde + 1} size={100} maxWidth={940} />
    </AbsoluteFill>
  );
};

/**
 * El sol del mediodía: tono cálido encima de la foto, un resplandor arriba que
 * late y el aire que "tiembla" (desplazamiento con ruido, más fuerte abajo).
 */
const Calor: React.FC<{ children: React.ReactNode; id: string }> = ({ children, id }) => {
  const frame = useCurrentFrame();
  const fy = 0.045 + 0.006 * Math.sin(frame / 5);
  const late = 0.55 + 0.15 * Math.sin(frame / 9);
  return (
    <AbsoluteFill>
      <svg width="0" height="0" style={{ position: "absolute" }}>
        <filter id={id}>
          <feTurbulence type="turbulence" baseFrequency={`0.006 ${fy}`} numOctaves={2} seed={3} />
          <feDisplacementMap in="SourceGraphic" scale={8} xChannelSelector="R" yChannelSelector="G" />
        </filter>
      </svg>
      <AbsoluteFill style={{ filter: `url(#${id})` }}>{children}</AbsoluteFill>
      <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(255,150,40,0.28), rgba(255,90,0,0.12) 60%, rgba(0,0,0,0) 100%)", mixBlendMode: "overlay" }} />
      <AbsoluteFill style={{ background: `radial-gradient(circle at 78% 6%, rgba(255,250,215,${late}) 0%, rgba(255,200,80,${late * 0.45}) 16%, transparent 42%)` }} />
    </AbsoluteFill>
  );
};

/** Mediodía, la calle vacía, y el termómetro que no para de subir. */
const Gancho: React.FC = () => {
  const grados = V.at("gancho", "treinta");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")} camara={false}>
      <Sfx name="riser" at={0} volume={0.35} />
      <Sfx name="impact" at={grados + 10} volume={0.55} />
      <Calor id="calor-calle">
        <Foto src="ia/calle-calor.jpg" dur={V.dur("gancho")} oscuro={0.85} zoom={[1.06, 1.18]} foco="center 60%" />
      </Calor>
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0` }}>
        <Pastilla texto="Malargüe · 13:00" at={2} />
        <div style={{ height: 30 }} />
        <Titular texto="Mediodía." at={4} size={110} />
        <div style={{ height: 10 }} />
        <Contador desde={21} hasta={34} at={2} dur={grados + 10} sufijo="°" size={300} color={K.amarillo} />
        <span style={{ ...titulo(64, 118), color: K.blanco, textShadow: "0 4px 24px rgba(0,0,0,0.6)" }}>a la sombra</span>
      </AbsoluteFill>
    </Escena>
  );
};

/** ¿Salir? Ni loco: tirado frente al ventilador. */
const NiLoco: React.FC = () => {
  const ni = V.at("salir", "ni");
  return (
    <Escena fondo="negro" dur={V.dur("salir")}>
      <Sfx name="whoosh" at={0} volume={0.4} />
      <Sfx name="thud" at={ni} volume={0.6} />
      <Calor id="calor-living">
        <Foto src="ia/ventilador.jpg" dur={V.dur("salir")} oscuro={0.75} zoom={[1.18, 1.06]} foco="35% center" />
      </Calor>
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, alignItems: "center" }}>
        <Titular texto="¿Salir a buscar *algo fresco*?" at={2} size={92} align="center" maxWidth={920} />
        <div style={{ height: 40 }} />
        <Palabrazo texto="NI LOCO." at={ni - 2} size={190} />
      </AbsoluteFill>
    </Escena>
  );
};

/** El rider en la puerta a pleno sol; vos, a la sombra. */
const Puerta: React.FC = () => {
  const ni = V.at("rider", "ni");
  return (
    <Escena fondo="negro" dur={V.dur("rider")}>
      <Sfx name="ding" at={6} volume={0.5} />
      <Sfx name="success2" at={ni} volume={0.5} />
      <Calor id="calor-puerta">
        <Foto src="ia/rider-verano.jpg" dur={V.dur("rider")} oscuro={0.8} zoom={[1.2, 1.08]} pan={[-40, 0]} foco="40% center" />
      </Calor>
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0` }}>
        <Pastilla texto="Llegó tu pedido" at={4} />
        <div style={{ height: 30 }} />
        <Titular texto="Vos, *ni te asomás* al sol." at={ni - 4} size={104} maxWidth={900} />
      </AbsoluteFill>
    </Escena>
  );
};

/** "helado" se escribe en el buscador real de la pantalla de inicio. */
const Busqueda: React.FC<{ at: number }> = ({ at }) => {
  const frame = useCurrentFrame();
  if (frame < at) return null;
  const texto = "helado";
  const n = Math.min(texto.length, Math.floor((frame - at) / 2));
  const pos = enPantalla(P.w, P.h, 58, 170);
  return (
    <div style={{ position: "absolute", left: pos.left, top: pos.top, width: 340 * k, height: 32 * k, background: "#fff", display: "flex", alignItems: "center", fontFamily: UI, fontSize: 16 * k, color: "#141414" }}>
      {texto.slice(0, n)}
      {frame % 16 < 8 ? <span style={{ width: 2 * k, height: 20 * k, background: K.amarillo, marginLeft: 2 }} /> : null}
    </div>
  );
};

/**
 * Los resultados de la búsqueda tapan el resto del inicio, con el mismo
 * estilo de la app (tarjetas blancas, botón amarillo).
 */
const Resultados: React.FC<{ at: number; helado: number; bebida: number }> = ({ at, helado, bebida }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  if (frame < at) return null;
  const t = pop(frame, fps, at, 14, 0.7);
  const pos = enPantalla(P.w, P.h, 0, 222);
  const fila = (i: number, emoji: string, nombre: string, detalle: string, agregado: number) => {
    const ti = pop(frame, fps, at + 3 + i * 4, 14, 0.6);
    const listo = frame >= agregado;
    return (
      <div key={nombre} style={{ display: "flex", alignItems: "center", gap: 12 * k, padding: `${12 * k}px ${14 * k}px`, borderRadius: 18 * k, border: "1px solid #ECECEC", background: "#fff", opacity: ti, translate: `0 ${(1 - ti) * 30 * k}px` }}>
        <div style={{ width: 56 * k, height: 56 * k, borderRadius: 14 * k, background: "#FFF4CC", display: "grid", placeItems: "center", fontSize: 30 * k }}>{emoji}</div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontWeight: 700, fontSize: 16 * k, color: "#141414" }}>{nombre}</div>
          <div style={{ fontSize: 13 * k, color: "#777", whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{detalle}</div>
        </div>
        <div style={{ width: 40 * k, height: 40 * k, borderRadius: 99, background: listo ? "#141414" : "#FFC800", color: listo ? "#FFC800" : "#141414", display: "grid", placeItems: "center", fontWeight: 800, fontSize: 20 * k, scale: listo ? String(1 + 0.15 * Math.max(0, 1 - (frame - agregado) / 6)) : "1" }}>
          {listo ? "✓" : "+"}
        </div>
      </div>
    );
  };
  return (
    <div style={{ position: "absolute", left: pos.left, top: pos.top, width: P.w, height: P.h - pos.top, background: "#fff", padding: `${10 * k}px ${20 * k}px`, display: "flex", flexDirection: "column", gap: 12 * k, fontFamily: UI, opacity: Math.min(1, t * 1.5) }}>
      <div style={{ fontWeight: 700, fontSize: 20 * k, color: "#141414" }}>Para el calor 🥵</div>
      {fila(0, "🍦", "Helado ¼ kg", "Dulce de leche y chocolate", helado)}
      {fila(1, "🥤", "Gaseosa bien fría", "Cola · 1,5 L", bebida)}
      {fila(2, "🍧", "Palito de agua", "Frutilla o limón", Infinity)}
    </div>
  );
};

/** La barra de abajo con el pedido confirmado. */
const Confirmado: React.FC<{ at: number }> = ({ at }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  if (frame < at) return null;
  const t = pop(frame, fps, at, 13, 0.7);
  return (
    <div style={{ position: "absolute", left: 14 * k, right: 14 * k, bottom: 22 * k, padding: `${14 * k}px ${16 * k}px`, borderRadius: 20 * k, background: "#141414", color: "#fff", display: "flex", gap: 12 * k, alignItems: "center", fontFamily: UI, translate: `0 ${(1 - t) * 200 * k}px`, boxShadow: "0 18px 40px rgba(0,0,0,0.4)" }}>
      <div style={{ width: 44 * k, height: 44 * k, borderRadius: 12 * k, background: "#FFC800", display: "grid", placeItems: "center", fontSize: 24 * k }}>🛵</div>
      <div>
        <div style={{ fontWeight: 700, fontSize: 17 * k }}>¡Pedido confirmado!</div>
        <div style={{ fontSize: 14 * k, color: "rgba(255,255,255,0.7)" }}>Un rider lo lleva · llega en 15 min</div>
      </div>
    </div>
  );
};
