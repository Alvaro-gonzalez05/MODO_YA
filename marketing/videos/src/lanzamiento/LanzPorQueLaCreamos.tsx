import React from "react";
import { AbsoluteFill, Img, Series, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import vo from "../../public/vo/lh/vo.json";
import { pop } from "../anim";
import { Cierre } from "../kit/cierre";
import { Escena, Golpe } from "../kit/escena";
import { Foto } from "../kit/foto";
import { MapaMalargue } from "../kit/mapa";
import { Burbuja } from "../kit/mensajes";
import { Lineas } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Bajada, Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, Subtitulos, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { Entre, Proximamente, Resplandor } from "./comun";
import { Chip } from "./Lanz12QueEs";

/**
 * LANZAMIENTO — "Por qué la creamos". La historia de origen (~30 s), contada
 * en primera persona del plural: lo que nos pasaba a todos en Malargüe
 * (caminar a buscar el pedido, llamar y que no atiendan, esperar sin saber),
 * la idea, y que ya casi está: muy pronto. Ritmo de historia:
 * una escena por momento, golpes solo en los remates.
 */
const V = armarVoz(vo as VoData);
export const LANZ_HISTORIA_FRAMES = V.total;

export const LanzPorQueLaCreamos: React.FC = () => (
  <SfxGain.Provider value={GANANCIA_SFX}>
    <AbsoluteFill style={{ backgroundColor: K.negro }}>
      <Series>
        <Series.Sequence durationInFrames={V.dur("intro")} name="Somos de Malargüe">
          <Intro />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("caminar")} name="Veinte cuadras">
          <Caminar />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("esperar")} name="Sin saber nada">
          <Esperar />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("idea")} name="¿Y si lo hacemos nosotros?">
          <Idea />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("nacio")} name="Así nació">
          <Nacio />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("lista")} name="Ya casi">
          <Lista />
        </Series.Sequence>
        <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
          <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
            <Cierre frase="Por fin, de acá." cta="Muy pronto" at={4} />
          </Escena>
        </Series.Sequence>
      </Series>

      <Golpe at={V.inicioDe("idea")} color={K.blanco} dur={6} />
      <Golpe at={V.inicioDe("nacio")} />
      <Golpe at={V.inicioDe("cierre")} />
      {/* En la idea y en la app los títulos ya dicen lo mismo que la voz. */}
      <Subtitulos paginas={V.paginas} ocultarDesde={V.inicioDe("idea")} />
      <PistaVoz src="vo/lh/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-historia" />
    </AbsoluteFill>
  </SfxGain.Provider>
);

const Arriba: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 40}px ${SEGURO.costado}px 0`, gap: 24, background: "linear-gradient(180deg, rgba(10,10,10,0.85) 0%, rgba(10,10,10,0) 38%)" }}>{children}</AbsoluteFill>
);

/** La ciudad desde arriba, el mapa real: "somos de acá". */
const Intro: React.FC = () => {
  const mil = V.at("intro", "mil");
  return (
    <Escena fondo="negro" dur={V.dur("intro")} camara={false}>
      <Sfx name="whooshLong" at={0} volume={0.4} />
      <div style={{ opacity: 0.8 }}>
        <MapaMalargue recorrido="largo" at={-60} desde={9999} dur={1} zoom={(f) => 1.05 + f / 400} sigue={0} etiquetas={[]} />
      </div>
      <Arriba>
        <Pastilla texto="Nuestra historia" at={2} />
        <Titular texto="Somos de *Malargüe*." at={4} size={112} maxWidth={940} />
        <Bajada texto="Y como vos, lo vivimos mil veces." at={mil - 10} size={46} />
      </Arriba>
    </Escena>
  );
};

/** Caminar a buscar el pedido, con el clima que toque. */
const Caminar: React.FC = () => {
  const frame = useCurrentFrame();
  const calor = V.at("caminar", "calor");
  return (
    <Escena fondo="negro" dur={V.dur("caminar")}>
      <Sfx name="whoosh" at={0} volume={0.35} />
      {frame < calor - 4 ? (
        <Foto src="ia/caminando-pizza.jpg" dur={calor} oscuro={0.8} zoom={[1.06, 1.16]} />
      ) : (
        <Foto src="ia/calle-calor.jpg" dur={V.dur("caminar") - calor} oscuro={0.8} zoom={[1.1, 1.18]} />
      )}
      <Arriba>
        <Titular texto="*20 cuadras* para buscar un pedido." at={3} size={100} maxWidth={940} />
        <div style={{ display: "flex", flexWrap: "wrap", gap: 18, marginTop: 10 }}>
          <Chip icono="🥶" texto="Con frío" at={V.at("caminar", "frío") - 2} />
          <Chip icono="💨" texto="Con viento" at={V.at("caminar", "viento") - 2} />
          <Chip icono="🥵" texto="Con calor" at={calor - 2} />
        </div>
      </Arriba>
    </Escena>
  );
};

/** Llamar, escribir, y esperar mirando el celu. */
const Esperar: React.FC = () => {
  const mensaje = V.at("esperar", "mandar");
  const sin = V.at("esperar", "sin");
  return (
    <Escena fondo="negro" dur={V.dur("esperar")}>
      <Sfx name="error" at={V.at("esperar", "atiendan") - 2} volume={0.4} />
      <Sfx name="blip" at={mensaje} volume={0.4} />
      <Sfx name="tick" at={sin} volume={0.4} />
      <Foto src="ia/esperando-celu.jpg" dur={V.dur("esperar")} oscuro={0.85} zoom={[1.05, 1.15]} foco="60% center" />
      <Arriba>
        <div style={{ display: "flex", flexDirection: "column", gap: 22 }}>
          <Burbuja texto="📞 Llamando al local… no atienden" at={4} />
          <Burbuja texto="¿Ya sale mi pedido?" mia hora="Enviado · 21:40" at={mensaje} />
        </div>
        <div style={{ height: 20 }} />
        <Titular texto="Y vos, *sin saber nada*." at={sin - 4} size={96} maxWidth={940} />
      </Arriba>
    </Escena>
  );
};

/** El remate: la idea, sola sobre negro. */
const Idea: React.FC = () => {
  const nos = V.at("idea", "nosotros");
  return (
    <Escena fondo="negro" dur={V.dur("idea")}>
      <Resplandor fuerza={0.3} />
      <Lineas cantidad={12} opacidad={0.22} />
      <Sfx name="riser" at={0} volume={0.35} />
      <Sfx name="impact" at={nos} volume={0.55} />
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 70, paddingBottom: 200, gap: 30 }}>
        <Bajada texto="Hasta que un día dijimos:" at={2} size={48} align="center" />
        <Titular texto="¿Y si lo hacemos *nosotros*?" at={10} size={130} align="center" maxWidth={940} />
      </AbsoluteFill>
    </Escena>
  );
};

/** Así nació: el logo cae, y lo que la hace de acá. */
const Nacio: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const logo = pop(frame, fps, V.at("nacio", "modo") - 4, 10, 0.8);
  return (
    <Escena fondo="negro" dur={V.dur("nacio")}>
      <Resplandor y="40%" fuerza={0.3} />
      <Sfx name="impact" at={V.at("nacio", "modo")} volume={0.5} />
      <AbsoluteFill style={{ alignItems: "center", paddingTop: SEGURO.arriba, gap: 40 }}>
        <Bajada texto="Así nació" at={2} size={52} align="center" />
        <Img src={staticFile("marca/logo.png")} style={{ width: 560, scale: String(0.5 + 0.5 * logo), opacity: Math.min(1, logo * 2) }} />
        <Titular texto="Una app hecha *acá*." at={V.at("nacio", "hecha") - 4} size={92} align="center" maxWidth={940} />
        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 20 }}>
          <Chip icono="🏪" texto="Locales de acá" at={V.at("nacio", "locales") - 2} />
          <Chip icono="🛵" texto="Riders de acá" at={V.at("nacio", "riders") - 2} />
        </div>
      </AbsoluteFill>
    </Escena>
  );
};

/** Ya casi: el cartel de PRÓXIMAMENTE. */
const Lista: React.FC = () => (
  <Escena fondo="negro" dur={V.dur("lista")}>
    <Resplandor fuerza={0.25} />
    <Sfx name="success2" at={V.at("lista", "casi")} volume={0.45} />
    <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", gap: 50, paddingBottom: 220 }}>
      <Titular texto="Ya *casi* está." at={V.at("lista", "casi") - 6} size={130} align="center" maxWidth={940} />
      <Proximamente at={V.at("lista", "casi") + 6} />
      <Entre desde={V.at("lista", "celular") - 8} hasta={9999}>
        <Titular texto="Muy pronto, *en tu celular*." at={V.at("lista", "celular") - 8} size={76} align="center" maxWidth={940} />
      </Entre>
    </AbsoluteFill>
  </Escena>
);
