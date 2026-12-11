import React from "react";
import { AbsoluteFill, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/lc/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Celular3D } from "../kit/celular3d";
import { Escena, Golpe } from "../kit/escena";
import { Eta, MapaMalargue } from "../kit/mapa";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { pago } from "../Piezas";
import { PARCHES_INICIO } from "../reels/Reel11PorDentro";
import { Resplandor } from "./comun";

/**
 * LANZAMIENTO — "Cuatro cosas que vas a poder hacer". Cuenta regresiva del 4
 * al 1, una función de la app por número, con la pantalla real o el mapa. Es
 * el "qué trae" para el que todavía no la conoce. Solo lo que la app ya hace.
 */
const V = armarVoz(vo as VoData);
export const LANZ_CUATRO_FRAMES = V.total;

export const LanzCuatroCosas: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["cuatro", "tres", "dos", "uno", "cierre"].map(V.inicioDe)} fuerza={0.6}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Cuatro cosas">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cuatro")} name="4 · Sin llamar">
            <Numero n="4" escena="cuatro" texto="Pedís *sin llamar* a nadie.">
              <Celular3D ancho={520} pasos={[{ src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO }]} mov={(f) => ({ ry: -16 + f * 0.15, rx: 8, y: 200, s: 1 })} />
            </Numero>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("tres")} name="3 · Con tarjeta">
            <Numero n="3" escena="tres" texto="Pagás con *tarjeta*, ahí mismo.">
              <AbsoluteFill style={{ top: 420 }}>{pago}</AbsoluteFill>
            </Numero>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("dos")} name="2 · En vivo">
            <Numero n="2" escena="dos" texto="Ves la *moto en vivo*." mapa />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("uno")} name="1 · Mandados">
            <Numero n="1" escena="uno" texto="Pedís un *mandado*.">
              <Celular3D ancho={520} pasos={[{ src: "app/mandado.jpg", desde: 0 }]} mov={(f) => ({ ry: 16 - f * 0.15, rx: 8, y: 200, s: 1 })} />
            </Numero>
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Todo eso, muy pronto." cta="Activá las notificaciones" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>
      {["cuatro", "tres", "dos", "uno", "cierre"].map((id) => (
        <Golpe key={id} at={V.inicioDe(id)} />
      ))}
      <PistaVoz src="vo/lc/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Gancho: React.FC = () => (
  <Escena fondo="negro" dur={V.dur("gancho")}>
    <Resplandor fuerza={0.28} />
    <Lineas cantidad={14} opacidad={0.25} velocidad={1.3} />
    <Sfx name="whooshLong" at={0} volume={0.45} />
    <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 70, paddingBottom: 260, gap: 10 }}>
      <span style={{ ...titulo(420, 125), color: K.amarillo, lineHeight: 0.9 }}>4</span>
      <Titular texto="cosas que vas a poder hacer con *MODO YA*." at={6} size={96} align="center" maxWidth={940} />
    </AbsoluteFill>
  </Escena>
);

/** Un número grande arriba a la izquierda, la frase al lado, y abajo lo que muestra. */
const Numero: React.FC<{ n: string; escena: string; texto: string; mapa?: boolean; children?: React.ReactNode }> = ({ n, escena, texto, mapa, children }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const dur = V.dur(escena);
  const t = pop(frame, fps, 0, 10, 0.7);
  return (
    <Escena fondo="negro" dur={dur} camara={false}>
      <Sfx name="whoosh" at={0} volume={0.4} />
      <Sfx name="pop" at={6} volume={0.5} />
      {mapa ? (
        <>
          <MapaMalargue recorrido="centro" at={-40} desde={4} dur={dur - 8} zoom={2.3} sigue={0.8} etiquetas={["Local", "Tu casa"]} />
          <AbsoluteFill style={{ alignItems: "center", justifyContent: "flex-end", paddingBottom: SEGURO.abajo + 20 }}>
            <Eta desde={4} dur={dur - 8} minutos={8} at={6} />
          </AbsoluteFill>
        </>
      ) : (
        <Resplandor y="65%" fuerza={0.22} />
      )}
      {children}
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 90}px ${SEGURO.costado}px 0`, background: mapa ? "linear-gradient(180deg, rgba(10,10,10,0.95) 0%, rgba(10,10,10,0) 34%)" : undefined }}>
        <div style={{ display: "flex", alignItems: "center", gap: 34 }}>
          <span style={{ ...titulo(260, 125), color: K.amarillo, lineHeight: 0.85, scale: String(1.5 - 0.5 * t), opacity: Math.min(1, t * 2), flexShrink: 0 }}>{n}</span>
          <div style={{ flex: 1, minWidth: 0 }}>
            <Titular texto={texto} at={4} size={76} maxWidth={620} />
          </div>
        </div>
      </AbsoluteFill>
    </Escena>
  );
};
