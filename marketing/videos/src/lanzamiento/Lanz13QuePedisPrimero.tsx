import React from "react";
import { AbsoluteFill, interpolate, Series, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/l13/vo.json";
import { EXPO, pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Plato } from "../kit/foto";
import { Lineas, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO, titulo, UI } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { Entre, Resplandor } from "./comun";

/**
 * LANZAMIENTO · DÍA 13 — "¿Qué es lo primero que pedís?". Para que la gente
 * comente y active las notificaciones antes de que salga: la pregunta, los
 * platos de a uno, comentarios que aparecen, y el botón de seguir con la
 * campanita.
 */
const V = armarVoz(vo as VoData);
export const LANZ13_FRAMES = V.total;

export const Lanz13QuePedisPrimero: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Punch en={["ruleta", "comenta", "avisa"].map(V.inicioDe)} fuerza={0.6}>
        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="La pregunta">
            <Gancho />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("ruleta")} name="Los platos">
            <Platos />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("comenta")} name="Comentarios">
            <Comentarios />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("avisa")} name="Seguinos">
            <Seguinos />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Ya casi">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Ya casi." cta="Muy pronto" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>
      </Punch>

      <Golpe at={V.inicioDe("ruleta")} />
      <Golpe at={V.inicioDe("comenta")} color={K.blanco} dur={6} />
      <Golpe at={V.inicioDe("cierre")} />
      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("ruleta")} />
      <PistaVoz src="vo/l13/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-verano" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Gancho: React.FC = () => {
  const primero = V.at("gancho", "primero");
  return (
    <Escena fondo="negro" dur={V.dur("gancho")}>
      <Resplandor fuerza={0.25} />
      <Lineas cantidad={12} opacidad={0.2} />
      <Sfx name="whooshLong" at={0} volume={0.45} />
      <Sfx name="thud" at={primero} volume={0.55} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba}px ${SEGURO.costado}px 0`, gap: 40 }}>
        <Titular texto="Cuando salga *MODO YA*…" at={2} size={84} maxWidth={940} />
        <Titular texto="¿Qué es lo *primero* que pedís?" at={primero - 8} size={124} maxWidth={940} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Un plato por palabra, cada uno con su nombre enorme. */
const Platos: React.FC = () => {
  const dur = V.dur("ruleta");
  const lista: [string, string, number][] = [
    ["ia/pizza.png", "¿PIZZA?", V.at("ruleta", "pizza")],
    ["ia/empanadas.png", "¿EMPANADAS?", V.at("ruleta", "empanadas")],
    ["ia/lomo.png", "¿UN LOMO?", V.at("ruleta", "lomo")],
    ["ia/helado.png", "¿HELADO?", V.at("ruleta", "helado")],
  ];
  return (
    <Escena fondo="negro" dur={dur}>
      <Resplandor fuerza={0.3} />
      {lista.map(([src, nombre, at], i) => {
        const desde = i === 0 ? 0 : at - 3;
        const hasta = i + 1 < lista.length ? lista[i + 1][2] - 3 : dur;
        return (
          <Entre key={src} desde={desde} hasta={hasta}>
            <Sfx name={i % 2 ? "pop2" : "pop"} at={desde + 1} volume={0.55} />
            <Plato src={src} at={desde + 1} size={760} y={1000} giro={i % 2 ? 6 : -6} />
            <AbsoluteFill style={{ paddingTop: SEGURO.arriba - 20 }}>
              <Palabrazo texto={nombre} at={desde + 1} size={170} />
            </AbsoluteFill>
          </Entre>
        );
      })}
    </Escena>
  );
};

/** Comentarios que van entrando, como en el posteo. Nombres de pila, sin usuarios reales. */
const Comentarios: React.FC = () => {
  const items: [string, string][] = [
    ["Juli", "Pizza, obvio 🍕"],
    ["Fede", "Una docena de empanadas 🥟"],
    ["Ro", "Un heladito con este calor 🍦"],
    ["Nacho", "Lomo completo, sin dudar"],
  ];
  return (
    <Escena fondo="negro" dur={V.dur("comenta")}>
      <Lineas cantidad={12} opacidad={0.2} />
      <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 50 }}>
        <Titular texto="Dejalo en los *comentarios*." at={1} size={96} maxWidth={940} />
        <div style={{ display: "flex", flexDirection: "column", gap: 26 }}>
          {items.map(([nombre, texto], i) => (
            <Comentario key={nombre} nombre={nombre} texto={texto} at={6 + i * 6} />
          ))}
        </div>
      </AbsoluteFill>
    </Escena>
  );
};

const Comentario: React.FC<{ nombre: string; texto: string; at: number }> = ({ nombre, texto, at }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = pop(frame, fps, at, 14, 0.6);
  if (frame < at) return null;
  return (
    <div style={{ display: "flex", gap: 22, alignItems: "center", padding: "22px 28px", borderRadius: 28, background: "rgba(255,255,255,0.08)", opacity: t, translate: `${(1 - t) * -60}px 0`, fontFamily: UI }}>
      <Sfx name="blip" at={at} volume={0.4} />
      <div style={{ width: 76, height: 76, borderRadius: 99, background: K.amarillo, color: K.negro, display: "grid", placeItems: "center", ...titulo(34, 112, 800), flexShrink: 0 }}>{nombre[0]}</div>
      <div style={{ minWidth: 0 }}>
        <div style={{ fontWeight: 700, fontSize: 30, color: "rgba(255,255,255,0.6)" }}>{nombre}</div>
        <div style={{ fontWeight: 600, fontSize: 42, color: K.blanco }}>{texto}</div>
      </div>
    </div>
  );
};

/** El botón "Seguir" que pasa a "Siguiendo", y la campanita que se activa. */
const Seguinos: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const sigue = V.at("avisa", "seguinos") + 8;
  const campana = V.at("avisa", "notificaciones");
  const dia = V.at("avisa", "día");
  const on = interpolate(frame, [campana, campana + 8], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  const golpe = (at: number) => (frame >= at && frame < at + 6 ? 0.93 : 1);
  const entra = pop(frame, fps, 0, 14, 0.7);
  return (
    <Escena fondo="negro" dur={V.dur("avisa")}>
      <Resplandor fuerza={0.22} />
      <Sfx name="tap" at={sigue} volume={0.6} />
      <Sfx name="toggle" at={campana} volume={0.6} />
      <Sfx name="ding" at={campana + 6} volume={0.5} />
      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", gap: 44, paddingBottom: 200 }}>
        <div style={{ display: "flex", flexDirection: "column", gap: 30, width: 860, opacity: entra, scale: String(0.9 + 0.1 * entra) }}>
          <div style={{ padding: "34px 0", borderRadius: 30, textAlign: "center", ...titulo(56, 112, 800), background: frame >= sigue ? "rgba(255,255,255,0.12)" : K.amarillo, color: frame >= sigue ? K.blanco : K.negro, scale: String(golpe(sigue)) }}>
            {frame >= sigue ? "Siguiendo ✓" : "Seguir"}
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 26, padding: "28px 34px", borderRadius: 30, background: "rgba(255,255,255,0.08)", fontFamily: UI, color: K.blanco, scale: String(golpe(campana)) }}>
            <span style={{ fontSize: 60, rotate: `${on > 0 && on < 1 ? Math.sin(frame) * 18 : 0}deg` }}>🔔</span>
            <span style={{ flex: 1, fontWeight: 700, fontSize: 44 }}>Notificaciones</span>
            <div style={{ width: 130, height: 72, borderRadius: 99, background: on > 0.5 ? K.amarillo : "rgba(255,255,255,0.25)", position: "relative" }}>
              <div style={{ position: "absolute", top: 8, left: 8 + on * 58, width: 56, height: 56, borderRadius: 99, background: K.blanco }} />
            </div>
          </div>
        </div>
        <Titular texto="Te avisamos *el día que sale*." at={dia - 10} size={92} align="center" maxWidth={920} />
      </AbsoluteFill>
    </Escena>
  );
};
