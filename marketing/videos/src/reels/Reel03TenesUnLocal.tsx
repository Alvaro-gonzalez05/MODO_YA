import React from "react";
import { AbsoluteFill, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/r03/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe, Ruta } from "../kit/escena";
import { Foto } from "../kit/foto";
import { MapaMalargue } from "../kit/mapa";
import { Aviso } from "../kit/mensajes";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO, UI } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { BarraApp, Celular, Paso } from "../kit/ui";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 03 — "¿Tenés un local en Malargüe?".
 *
 * El único de los tres que le habla al comercio. Cambia el fondo: arranca en
 * amarillo, que es lo que lo distingue en la grilla del perfil de los dos de
 * cliente, que son negros.
 *
 * El argumento no es "vendé más": es "te entra cobrado y no manejás el
 * reparto". Es lo que de verdad cambia del otro lado del mostrador.
 */
const V = armarVoz(vo as VoData);
export const REEL03_FRAMES = V.total;

export const Reel03TenesUnLocal: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["hoy", "app", "riders", "cierre"].map(V.inicioDe)}>
      <Series>
        <Series.Sequence durationInFrames={V.dur("gancho")} name="¿Tenés un local?">
          <Gancho />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("hoy")} name="Cómo es hoy">
          <Hoy />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("app")} name="Ya cobrados">
          <App />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("riders")} name="Pedí un rider">
          <Riders />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
          <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
            <Cierre frase="Sumá tu local. Anotarse es gratis." cta="Pre-inscribí tu local" at={2} />
          </Escena>
        </Series.Sequence>
      </Series>
      </Punch>

      <Golpe at={V.inicioDe("hoy")} color={K.negro} dur={8} />
      <Golpe at={V.inicioDe("app")} />
      <Golpe at={V.inicioDe("riders")} />
      <Golpe at={V.inicioDe("cierre")} />

      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("cierre")} />
      <PistaVoz src="vo/r03/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

/** Amarillo pleno: la pieza que le habla al comercio se ve distinta desde el cuadro 0. */
const Gancho: React.FC = () => (
  <Escena fondo="amarillo" dur={V.dur("gancho")} trama={false}>
    <Sfx name="impact" at={1} volume={0.6} />
    <Lineas cantidad={16} color={K.negro} opacidad={0.18} />

    <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, justifyContent: "center", paddingBottom: SEGURO.abajo }}>
      <Titular
        texto="¿Tenés un *local* en Malargüe?"
        at={1}
        size={136}
        color={K.negro}
        acento={K.blanco}
        maxWidth={900}
      />
      <div style={{ height: 40 }} />
      <Bajada texto="Esto es para vos." at={14} size={54} color="rgba(10,10,10,0.68)" />
    </AbsoluteFill>
  </Escena>
);

/** Cómo entra hoy un pedido: por todos lados menos por un sistema. */
const Hoy: React.FC = () => {
  const arreglas = V.at("hoy", "arreglás");
  return (
    <Escena fondo="negro" dur={V.dur("hoy")}>
      <Sfx name="notify" at={6} volume={0.45} />
      <Sfx name="notify" at={16} volume={0.45} rate={1.08} />
      <Sfx name="notify" at={26} volume={0.45} rate={0.94} />
      <Sfx name="notify" at={36} volume={0.45} rate={1.03} />
      <Sfx name="error" at={arreglas - 2} volume={0.4} />

      {/* La cocina a full de fondo, apagada para que se lean los avisos. */}
      <Foto src="ia/cocina-local.jpg" dur={V.dur("hoy")} oscuro={0.9} />
      <AbsoluteFill style={{ background: "rgba(10,10,10,0.55)" }} />

      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 24 }}>
        <Titular texto="Hoy te entran *por todos lados*." at={0} size={90} maxWidth={880} />
        <div style={{ height: 20 }} />
        <Aviso app="WhatsApp" texto="Hola, ¿hacen envíos?" at={6} />
        <Aviso app="Llamada perdida" texto="+54 9 260 …" at={16} x={30} canal="llamada" />
        <Aviso app="WhatsApp" texto="2 napolitanas, ¿cuánto sale?" at={26} />
        <Aviso app="Instagram" texto="¿Están abiertos?" at={36} x={30} canal="instagram" />

        {/* Dentro de la columna: pegado abajo lo taparían los subtítulos. */}
        <div style={{ height: 26 }} />
        <Titular texto="Y el reparto, *como puedas*." at={arreglas - 8} size={72} maxWidth={860} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Con MODO YA el pedido llega cobrado: aceptás, cocinás y listo. */
const App: React.FC = () => {
  const cobrados = V.at("app", "cobrados");
  return (
    <Escena fondo="negro" dur={V.dur("app")} trama={false}>
      <Sfx name="swipe" at={1} volume={0.55} />
      <Sfx name="cash" at={cobrados} volume={0.55} />

      <Ruta x={40} desde={0} dur={V.dur("app")} paradas={[640, 1180]} />

      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", paddingBottom: 300 }}>
        <Celular at={0} w={620} h={1100} rot={-7}>
          <BarraApp titulo="Pedidos que entran" />
          <div style={{ padding: "30px 28px", display: "flex", flexDirection: "column", gap: 22 }}>
            <PedidoEntra codigo="MY-8641" detalle="2 napolitanas · $19.600" at={8} />
            <PedidoEntra codigo="MY-8642" detalle="1 docena empanadas · $9.400" at={16} />
            <PedidoEntra codigo="MY-8643" detalle="3 hamburguesas · $24.300" at={24} />
            <div style={{ height: 14 }} />
            <Paso texto="Lo aceptás" at={32} hecho={36} />
            <Paso texto="Lo cocinás" at={38} hecho={44} />
            <Paso texto="Pasa el rider" at={44} hecho={50} />
          </div>
        </Celular>
      </AbsoluteFill>

      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba - 80 }}>
        <Titular texto="Te entran *ya cobrados*." at={cobrados - 6} size={82} align="center" />
      </AbsoluteFill>
    </Escena>
  );
};

/**
 * Cada pedido que entra, con su sello de "pagado". El sello llega un par de
 * fotogramas después que la tarjeta: primero se lee el pedido, después el
 * golpe de que ya está cobrado.
 */
const PedidoEntra: React.FC<{ codigo: string; detalle: string; at: number }> = ({ codigo, detalle, at }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 15, 0.6);
  const sello = pop(frame, fps, at + 5, 11, 0.5);
  return (
    <div
      style={{
        padding: "20px 24px",
        borderRadius: 24,
        background: "rgba(30,158,90,0.1)",
        border: "2px solid rgba(30,158,90,0.42)",
        display: "flex",
        justifyContent: "space-between",
        alignItems: "center",
        gap: 18,
        opacity: t,
        translate: `${(1 - t) * 44}px 0`,
      }}
    >
      <div>
        <div style={{ fontFamily: UI, fontWeight: 600, fontSize: 30, color: K.blanco }}>{codigo}</div>
        <div style={{ fontFamily: UI, fontSize: 25, color: "rgba(255,255,255,0.55)", marginTop: 3 }}>{detalle}</div>
      </div>
      <div
        style={{
          flex: "0 0 auto",
          background: K.ok,
          color: K.blanco,
          fontFamily: "Archivo, sans-serif",
          fontStyle: "italic",
          fontWeight: 900,
          fontVariationSettings: '"wdth" 110',
          fontSize: 24,
          padding: "8px 16px",
          borderRadius: 11,
          opacity: sello,
          scale: String(0.6 + 0.4 * sello),
        }}
      >
        PAGADO
      </div>
    </div>
  );
};

/** Y si el pedido entró por afuera, igual pedís el rider. */
const Riders: React.FC = () => {
  const rider = V.at("riders", "rider");
  const dur = V.dur("riders");
  return (
    <Escena fondo="negro" dur={dur} trama={false}>
      <Sfx name="whoosh" at={1} volume={0.5} />
      <Sfx name="ding" at={rider} volume={0.5} />
      <Sfx name="riser" at={14} volume={0.25} />

      {/* El mapa va primero (abajo) y el texto encima, con un degradé para que se lea. */}
      <AbsoluteFill style={{ top: 420 }}>
        <MapaMalargue recorrido="corto" at={6} desde={14} dur={dur - 34} zoom={3} sigue={0.5} etiquetas={["Tu local", "El cliente"]} alto={900} />
      </AbsoluteFill>
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 24, background: "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0.85) 24%, rgba(10,10,10,0) 40%)" }}>
        <Pastilla texto="Cadetería" at={2} />
        <Titular texto="¿Te entró *por afuera*?" at={5} size={96} maxWidth={880} />
        <Titular texto="Igual *pedís un rider*." at={rider - 6} size={72} maxWidth={880} />
      </AbsoluteFill>


    </Escena>
  );
};
