import React from "react";
import { AbsoluteFill, Easing, interpolate, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/r14/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Celular3D, pantallaDeCelular } from "../kit/celular3d";
import { Escena } from "../kit/escena";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO, UI } from "../kit/tokens";
import { Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 14 — "Conectate". La app REAL del rider: tocás "Conectarme", te entra
 * un viaje y lo aceptás, y la documentación está al día. Para sumar riders.
 *
 * "Conectado" y la tarjeta del viaje van dibujados encima de la captura (la
 * de Play muestra al rider desconectado), con la letra y los colores de la app.
 */
const V = armarVoz(vo as VoData);
export const REEL14_FRAMES = V.total;

const ANCHO = 620;
const P = pantallaDeCelular(ANCHO);
const suave = { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.65, 0, 0.35, 1) } as const;

export const Reel14Conectate: React.FC = () => {
  const conectar = V.inicioDe("conectar");
  const viaje = V.inicioDe("viaje");
  const papeles = V.inicioDe("papeles");
  const cierre = V.inicioDe("cierre");
  const tapConectar = conectar + V.at("conectar", "Conectarme");
  const tapAceptar = viaje + V.at("viaje", "aceptás");

  const mov = (f: number) => ({
    ry: interpolate(f, [0, 26, conectar, conectar + 12, viaje, viaje + 14, papeles, papeles + 18, cierre - 14, cierre], [-110, -14, -14, 10, 10, -10, -10, 360 - 14, 346, 346 + 200], suave),
    rx: interpolate(f, [0, 26, viaje + 14], [20, 6, 10], suave),
    y: interpolate(f, [0, 26, cierre - 14, cierre], [500, 110, 110, -150], suave),
    s: interpolate(f, [0, 26, viaje, viaje + 14, cierre - 14, cierre], [0.6, 0.9, 0.9, 0.95, 0.95, 0.3], suave),
  });

  const conectado = tapConectar + 3;
  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Escena fondo="negro" dur={V.total} camara={false}>
          <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 60%, rgba(245,197,24,0.2), transparent 55%)" }} />
          <Lineas cantidad={12} opacidad={0.2} desde={tapConectar} velocidad={1.5} />
        </Escena>

        <Sfx name="whooshLong" at={0} volume={0.5} />
        <Sfx name="tap" at={tapConectar} volume={0.7} />
        <Sfx name="powerup" at={conectado + 2} volume={0.45} />
        <Sfx name="notify" at={viaje + 6} volume={0.6} />
        <Sfx name="tap" at={tapAceptar} volume={0.7} />
        <Sfx name="success2" at={tapAceptar + 4} volume={0.45} />
        <Sfx name="whip" at={papeles} volume={0.5} />
        <Sfx name="ding" at={papeles + 16} volume={0.5} />

        <Punch en={[tapConectar, tapAceptar, papeles + 18]} fuerza={0.6}>
          <Celular3D
            ancho={ANCHO}
            riders
            mov={mov}
            pasos={[
              {
                src: "app/rider-inicio.jpg",
                desde: 0,
                parches: [
                  { x: 36, y: 104, w: 300, h: 42, texto: "Conectado", size: 29, color: "#1E9E5A", desde: conectado },
                  { x: 36, y: 144, w: 330, h: 22, texto: "Te llegan los viajes cerca tuyo", size: 15, peso: 400, color: "#5B5B66", desde: conectado },
                  { x: 41, y: 179, w: 350, h: 46, texto: "Conectado ✓", size: 20, fondo: "#141414", color: "#FFFFFF", radio: 23, centrado: true, desde: conectado },
                ],
              },
              { src: "app/rider-documentos.jpg", desde: papeles + 4 },
            ]}
            toques={[
              { x: 216, y: 202, at: tapConectar },
              { x: 216, y: 740, at: tapAceptar },
            ]}
            capas={[
              { x: 41, y: 179, w: 350, h: 46, at: conectar, hasta: tapConectar - 2, z: 200 },
              { x: 20, y: 114, w: 392, h: 132, at: papeles + 18, z: 220 },
            ]}
          >
            <Viaje at={viaje + 6} acepta={tapAceptar} hasta={papeles + 4} />
          </Celular3D>
        </Punch>

        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Jornada">
            <Arriba texto="Así arranca tu *jornada*." pastilla="App MODO YA Rider" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("conectar")} name="Conectarme">
            <Arriba texto="Tocás *Conectarme*." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("viaje")} name="Viaje">
            <Arriba texto="Te entra un *viaje*." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("papeles")} name="Papeles">
            <Arriba texto="Papeles *al día*." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Repartí en Malargüe, en tus horarios." cta="Sumate como rider" at={4} riders />
            </Escena>
          </Series.Sequence>
        </Series>

        <PistaVoz src="vo/r14/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

const Arriba: React.FC<{ texto: string; pastilla?: string }> = ({ texto, pastilla }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 80}px ${SEGURO.costado}px 0`, gap: 14 }}>
    {pastilla ? <Pastilla texto={pastilla} at={2} size={30} /> : null}
    <Titular texto={texto} at={1} size={92} maxWidth={940} />
  </AbsoluteFill>
);

/** La tarjeta del viaje nuevo, que sube desde abajo de la pantalla, con la letra de la app. */
const Viaje: React.FC<{ at: number; acepta: number; hasta: number }> = ({ at, acepta, hasta }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  if (frame < at || frame >= hasta) return null;
  const t = pop(frame, fps, at, 14, 0.7);
  const k = P.w / 432;
  const ok = frame >= acepta;
  return (
    <div
      style={{
        position: "absolute",
        left: 10 * k,
        right: 10 * k,
        bottom: 10 * k,
        padding: 20 * k,
        borderRadius: 26 * k,
        background: "#FFFFFF",
        boxShadow: "0 -10px 40px rgba(0,0,0,0.25)",
        fontFamily: UI,
        color: "#141414",
        translate: `0 ${(1 - t) * 400 * k}px`,
        display: "flex",
        flexDirection: "column",
        gap: 10 * k,
      }}
    >
      <div style={{ display: "flex", alignItems: "center", gap: 8 * k, fontSize: 13 * k, fontWeight: 700, letterSpacing: 1, color: "#8A6D00" }}>
        <span style={{ width: 8 * k, height: 8 * k, borderRadius: 9, background: "#FFC800" }} />
        VIAJE NUEVO · 1,8 km
      </div>
      <div style={{ fontSize: 24 * k, fontWeight: 700 }}>Retirás en Pizzería</div>
      <div style={{ fontSize: 16 * k, color: "#5B5B66" }}>Entregás a 9 cuadras, en el centro</div>
      <div style={{ marginTop: 6 * k, height: 48 * k, borderRadius: 99, background: ok ? "#1E9E5A" : "#FFC800", color: ok ? "#FFFFFF" : "#141414", display: "grid", placeItems: "center", fontSize: 18 * k, fontWeight: 700 }}>
        {ok ? "¡Aceptado! Salí a retirarlo" : "Aceptar viaje"}
      </div>
    </div>
  );
};
