import React from "react";
import { AbsoluteFill, Easing, interpolate, Series, useCurrentFrame } from "remotion";
import vo from "../../public/vo/r15/vo.json";
import mano from "../mapa/mano.json";
import { Cierre } from "../kit/cierre";
import { Mano } from "../kit/celular3d";
import { Escena } from "../kit/escena";
import { Eta, MapaMalargue } from "../kit/mapa";
import { K, SEGURO } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { PARCHES_INICIO } from "./Reel11PorDentro";

/**
 * REEL 15 — "De tu pantalla a tu puerta". Un solo zoom hacia atrás, sin
 * cortes: arranca con la pantalla real de la app llenando el cuadro, se ve
 * que está en una mano, la mano se achica hasta ser la casa en el mapa de
 * Malargüe, y el mapa se abre hasta mostrar la ciudad con el recorrido.
 */
const V = armarVoz(vo as VoData);
export const REEL15_FRAMES = V.total;

const curva = Easing.bezier(0.7, 0, 0.3, 1);
const c = { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: curva } as const;

export const Reel15DeTuPantalla: React.FC = () => {
  const casa = V.inicioDe("casa");
  const ciudad = V.inicioDe("ciudad");
  // Escala para que la pantalla del celular llene el ancho del cuadro.
  const lleno = 1 / mano.w;

  const manoMov = (f: number) => ({
    s: interpolate(f, [0, 12, casa - 4, casa + 14], [lleno, lleno, 1, 0.07], c),
    // la pantalla está casi en el centro de la foto: se corrige lo poco que falta
    y: interpolate(f, [0, casa - 4], [(0.5 - (mano.y + mano.h / 2)) * 1920 * lleno, 0], c),
    rz: interpolate(f, [12, casa - 4], [0, -4], c),
  });
  const manoOpacidad = (f: number) => interpolate(f, [casa + 6, casa + 14], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const zoomMapa = (f: number) => interpolate(f, [casa, casa + 14, ciudad, ciudad + 30], [9, 4.5, 4.5, 1.05], c);

  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Sfx name="whooshLong" at={10} volume={0.5} />
        <Sfx name="swooshDown" at={casa - 2} volume={0.55} />
        <Sfx name="riser" at={ciudad - 8} volume={0.35} />
        <Sfx name="impact" at={ciudad + 28} volume={0.5} />

        {/* el mapa, atrás: la casa queda en el centro, la moto ya llegó */}
        <MapaAtras desde={casa} zoom={zoomMapa} />

        <ManoQueSeVa mov={manoMov} opacidad={manoOpacidad} />

        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Tu pantalla">
            <Arriba texto="Empieza en tu *pantalla*…" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("casa")} name="Tu casa">
            <Arriba texto="sigue hasta tu *casa*…" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("ciudad")} name="Malargüe">
            <Arriba texto="y recorre *todo Malargüe*." />
            <AbsoluteFill style={{ justifyContent: "flex-end", alignItems: "center", paddingBottom: SEGURO.abajo + 60 }}>
              <Eta at={6} desde={-100} dur={1} minutos={0} />
            </AbsoluteFill>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="De tu pantalla a tu puerta." cta="Descargá la app" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>

        <PistaVoz src="vo/r15/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

const MapaAtras: React.FC<{ desde: number; zoom: (f: number) => number }> = ({ desde, zoom }) => (
  <Desde f={desde - 2}>
    <MapaMalargue recorrido="centro" at={-60} desde={-60} dur={1} zoom={zoom} sigue={1} etiquetas={["Local", "Tu casa"]} nombres />
  </Desde>
);

/** No dibuja nada hasta el fotograma `f` (el mapa no hace falta mientras la pantalla tapa todo). */
const Desde: React.FC<{ f: number; children: React.ReactNode }> = ({ f, children }) => {
  const frame = useCurrentFrame();
  return frame >= f ? <>{children}</> : null;
};

const ManoQueSeVa: React.FC<{ mov: (f: number) => { s: number; y: number; rz: number }; opacidad: (f: number) => number }> = ({ mov, opacidad }) => {
  const frame = useCurrentFrame();
  const o = opacidad(frame);
  if (o <= 0) return null;
  return (
    <AbsoluteFill style={{ opacity: o }}>
      <Mano mov={mov} pasos={[{ src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO }]} />
    </AbsoluteFill>
  );
};

const Arriba: React.FC<{ texto: string }> = ({ texto }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 60}px ${SEGURO.costado}px 0` }}>
    {/* fondo para que el título se lea arriba de la pantalla blanca de la app */}
    <div style={{ position: "absolute", inset: "0 0 auto 0", height: 560, background: "linear-gradient(180deg, rgba(10,10,10,0.92), rgba(10,10,10,0))" }} />
    <Titular texto={texto} at={1} size={96} maxWidth={940} />
  </AbsoluteFill>
);
