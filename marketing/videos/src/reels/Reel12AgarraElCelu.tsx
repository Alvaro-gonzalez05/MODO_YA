import React from "react";
import { AbsoluteFill, Easing, interpolate, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/r12/vo.json";
import mano from "../mapa/mano.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Dedo, enPantalla, Mano, pantallaDeMano } from "../kit/celular3d";
import { Escena } from "../kit/escena";
import { Lineas, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, UI } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { PARCHES_INICIO } from "./Reel11PorDentro";

/**
 * REEL 12 — "Agarrá el celu". Una mano entra y agarra el celular con la app
 * REAL; un dedo toca "¿Necesitás un mandado?", se llenan los campos de la
 * pantalla real de "Pedir un rider" y sale el rider.
 */
const V = armarVoz(vo as VoData);
export const REEL12_FRAMES = V.total;

const BAJA = 90; // la mano va un poco abajo: arriba quedan los títulos
const P = pantallaDeMano();
/** Un punto de la captura, en px del cuadro (para que el dedo toque justo ahí). */
const alCuadro = (x: number, y: number) => {
  const q = enPantalla(P.w, P.h, x, y);
  return { x: mano.x * 1080 + q.left, y: mano.y * 1920 + BAJA + q.top };
};

export const Reel12AgarraElCelu: React.FC = () => {
  const toca = V.inicioDe("toca");
  const completa = V.inicioDe("completa");
  const rider = V.inicioDe("rider");
  const cierre = V.inicioDe("cierre");
  const tapMandado = toca + V.at("toca", "mandado");
  const tapPedir = rider + 6;
  const entra = toca - 14;

  const mov = (f: number) => {
    const t = pop(f, 30, entra, 13, 0.9);
    const sale = interpolate(f, [cierre - 10, cierre + 4], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.in(Easing.cubic) });
    return { y: BAJA + (1 - t) * 1500 + sale * 1700 + Math.sin(f / 20) * 6, rz: (1 - t) * 16 + Math.sin(f / 26) * 0.8 - sale * 10 };
  };

  const pedir = alCuadro(215, 392);
  const boton = alCuadro(216, 709);

  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Escena fondo="negro" dur={V.total} camara={false}>
          <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 62%, rgba(245,197,24,0.22), transparent 58%)" }} />
        </Escena>

        <Sfx name="whooshLong" at={entra - 4} volume={0.5} />
        <Sfx name="thud" at={entra + 8} volume={0.45} />
        <Sfx name="tap" at={tapMandado} volume={0.7} />
        <Sfx name="swipe" at={tapMandado + 6} volume={0.45} />
        <Sfx name="keyboard" at={completa + 2} volume={0.35} />
        <Sfx name="tap" at={tapPedir} volume={0.7} />
        <Sfx name="notify" at={tapPedir + 10} volume={0.55} />
        <Sfx name="whip" at={cierre - 10} volume={0.5} />

        <Punch en={[tapMandado, tapPedir]} fuerza={0.5}>
          <Mano
            mov={mov}
            pasos={[
              { src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO },
              { src: "app/mandado.jpg", desde: tapMandado + 6, parches: [{ x: 0, y: 682, w: 432, h: 86, desde: completa + 50 }] },
            ]}
            toques={[
              { x: 215, y: 392, at: tapMandado },
              { x: 216, y: 709, at: tapPedir },
            ]}
          >
            <Campos completa={completa} />
            <Aviso at={tapPedir + 10} />
          </Mano>
          <Dedo x={pedir.x} y={pedir.y} at={tapMandado} />
          <Dedo x={boton.x} y={boton.y} at={tapPedir} />
        </Punch>

        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="¿Algo?">
            <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 60, paddingBottom: 300 }}>
              <Lineas cantidad={14} opacidad={0.3} velocidad={1.4} />
              <Titular texto="¿Necesitás que te lleven *algo*?" at={1} size={112} align="center" maxWidth={960} />
            </AbsoluteFill>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("toca")} name="Tocás mandado">
            <Arriba texto="Tocás *mandado*." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("completa")} name="De dónde, a dónde">
            <Arriba texto="De dónde y *a dónde*." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("rider")} name="Sale el rider">
            <AbsoluteFill style={{ padding: `${SEGURO.arriba - 70}px ${SEGURO.costado}px 0`, alignItems: "center" }}>
              <Palabrazo texto="¡SALE UN RIDER!" at={8} size={76} />
            </AbsoluteFill>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Mandados en Malargüe." cta="Pedí un mandado" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>

        <PistaVoz src="vo/r12/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

const Arriba: React.FC<{ texto: string }> = ({ texto }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 80}px ${SEGURO.costado}px 0` }}>
    <Titular texto={texto} at={1} size={96} maxWidth={940} />
  </AbsoluteFill>
);

/**
 * Los campos de la pantalla real de "Pedir un rider" se llenan como si se
 * tipeara. Van en la posición exacta de cada campo de la captura.
 */
const Campos: React.FC<{ completa: number }> = ({ completa }) => {
  const k = P.w / 432;
  return (
    <>
      <Tipeo x={68} y={224} w={330} texto="Farmacia, Av. San Martín" at={completa + 2} k={k} />
      <Tipeo x={68} y={378} w={330} texto="Un remedio a nombre de Juli" at={completa + 18} k={k} />
      <Tipeo x={68} y={582} w={330} texto="Mi casa, a 8 cuadras" at={completa + 34} k={k} />
      {/* con todo completo, el botón se habilita: amarillo como en la app */}
      <Habilitado at={completa + 50} k={k} />
    </>
  );
};

const Tipeo: React.FC<{ x: number; y: number; w: number; texto: string; at: number; k: number }> = ({ x, y, w, texto, at, k }) => {
  const frame = useCurrentFrame();
  if (frame < at) return null;
  const n = Math.min(texto.length, Math.floor((frame - at) * 1.6));
  const pos = enPantalla(P.w, P.h, x, y);
  return (
    <div style={{ position: "absolute", left: pos.left, top: pos.top, width: w * k, height: 36 * k, background: "#F4F5F7", display: "flex", alignItems: "center", fontFamily: UI, fontSize: 16 * k, color: "#141414", whiteSpace: "nowrap", overflow: "hidden" }}>
      {texto.slice(0, n)}
      {n < texto.length || frame % 16 < 8 ? <span style={{ width: 2 * k, height: 20 * k, background: K.amarillo, marginLeft: 2 }} /> : null}
    </div>
  );
};

const Habilitado: React.FC<{ at: number; k: number }> = ({ at, k }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  if (frame < at) return null;
  const t = pop(frame, fps, at, 12, 0.6);
  const pos = enPantalla(P.w, P.h, 20, 686);
  return (
    <div style={{ position: "absolute", left: pos.left, top: pos.top, width: 392 * k, height: 46 * k, borderRadius: 99, background: "#FFC800", display: "flex", alignItems: "center", justifyContent: "center", fontFamily: UI, fontWeight: 700, fontSize: 18 * k, color: "#141414", scale: String(0.9 + 0.1 * t) }}>
      Pedir el rider
    </div>
  );
};

/** La notificación de que salió el rider, bajando desde arriba de la pantalla. */
const Aviso: React.FC<{ at: number }> = ({ at }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  if (frame < at) return null;
  const t = pop(frame, fps, at, 13, 0.7);
  const k = P.w / 432;
  return (
    <div
      style={{
        position: "absolute",
        left: 14 * k,
        right: 14 * k,
        top: 40 * k,
        padding: `${14 * k}px ${16 * k}px`,
        borderRadius: 20 * k,
        background: "#141414",
        color: "#fff",
        display: "flex",
        gap: 12 * k,
        alignItems: "center",
        fontFamily: UI,
        translate: `0 ${(1 - t) * -180 * k}px`,
        boxShadow: "0 18px 40px rgba(0,0,0,0.4)",
      }}
    >
      <div style={{ width: 44 * k, height: 44 * k, borderRadius: 12 * k, background: "#FFC800", display: "grid", placeItems: "center", fontSize: 24 * k }}>🛵</div>
      <div>
        <div style={{ fontWeight: 700, fontSize: 17 * k }}>Un rider va en camino</div>
        <div style={{ fontSize: 14 * k, color: "rgba(255,255,255,0.7)" }}>Retira en la farmacia · llega en 12 min</div>
      </div>
    </div>
  );
};
