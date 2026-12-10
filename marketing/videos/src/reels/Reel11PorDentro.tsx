import React from "react";
import { AbsoluteFill, Easing, interpolate, Series } from "remotion";
import vo from "../../public/vo/r11/vo.json";
import { Cierre } from "../kit/cierre";
import { Celular3D, type Parche } from "../kit/celular3d";
import { Escena } from "../kit/escena";
import { Lineas, Punch } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Pastilla, Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";

/**
 * REEL 11 — "Por dentro". La pantalla de inicio REAL de la app en un celular
 * 3D: entra de espaldas (el dorso amarillo con el logo), gira, y las partes de
 * la pantalla se despegan hacia adelante mientras la voz las nombra.
 *
 * El celular es uno solo para todo el video (afuera de la <Series>): si se
 * cortara entre escenas, se perdería el giro continuo, que es la gracia.
 */
const V = armarVoz(vo as VoData);
export const REEL11_FRAMES = V.total;

/** La captura es de la cuenta de prueba de Play: se tapa el nombre. */
export const PARCHES_INICIO: Parche[] = [
  { x: 18, y: 84, w: 200, h: 36, texto: "Hola, Juli", size: 27 },
  { x: 376, y: 8, w: 37, h: 37, texto: "J", size: 16, fondo: "#FFC800", redondo: true },
];

const suave = { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.65, 0, 0.35, 1) } as const;

export const Reel11PorDentro: React.FC = () => {
  const buscas = V.inicioDe("buscas");
  const cats = V.inicioDe("categorias");
  const mand = V.inicioDe("mandado");
  const cierre = V.inicioDe("cierre");
  const toque = mand + V.at("mandado", "toque");

  // El recorrido del celular, fotograma a fotograma: entra de espaldas girando,
  // se inclina para cada parte y se va dando una vuelta entera.
  const mov = (f: number) => ({
    ry: interpolate(f, [0, 34, buscas, buscas + 14, cats, cats + 14, mand, mand + 14, cierre - 16, cierre], [200, 0, 0, -24, -24, 18, 18, -12, -12, -380], suave),
    rx: interpolate(f, [0, 34, buscas + 14, cats + 14, mand + 14], [18, 6, 10, 4, 8], suave),
    rz: interpolate(f, [0, 34], [-14, 0], suave),
    y: interpolate(f, [0, 34, cierre - 16, cierre], [700, 90, 90, -200], suave),
    s: interpolate(f, [0, 34, cats, cats + 14, mand, mand + 14, cierre - 16, cierre], [0.55, 0.92, 0.92, 0.86, 0.86, 0.94, 0.94, 0.3], suave),
  });

  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Escena fondo="negro" dur={V.total} camara={false}>
          <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 58%, rgba(245,197,24,0.2), transparent 55%)" }} />
          <Lineas cantidad={12} opacidad={0.2} />
        </Escena>

        <Sfx name="whooshLong" at={0} volume={0.5} />
        <Sfx name="impact" at={34} volume={0.45} />
        <Sfx name="swipe" at={buscas} volume={0.45} />
        <Sfx name="pop" at={buscas + 8} volume={0.5} />
        <Sfx name="swipe" at={cats} volume={0.45} />
        <Sfx name="pop" at={cats + 8} volume={0.5} />
        <Sfx name="pop2" at={cats + 14} volume={0.5} />
        <Sfx name="tap" at={toque} volume={0.6} />
        <Sfx name="whip" at={cierre - 16} volume={0.5} />

        {cierre > 0 ? (
          <Punch en={[buscas, cats, mand]} fuerza={0.6}>
            <Celular3D
              ancho={640}
              mov={mov}
              pasos={[{ src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO }]}
              toques={[{ x: 215, y: 392, at: toque }]}
              capas={[
                { x: 20, y: 162, w: 392, h: 50, at: buscas + 6, hasta: cats - 2, z: 220 },
                { x: 20, y: 226, w: 392, h: 118, at: cats + 6, hasta: mand - 2, z: 180 },
                { x: 8, y: 486, w: 424, h: 100, at: cats + 12, hasta: mand - 2, z: 260 },
                { x: 20, y: 358, w: 392, h: 70, at: mand + 6, hasta: cierre - 18, z: 240 },
              ]}
            />
          </Punch>
        ) : null}

        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Por dentro">
            <Arriba texto="Mirá *MODO YA* por dentro." pastilla="La app real" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("buscas")} name="Buscás">
            <Arriba texto="Buscás *tu antojo*." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("categorias")} name="Todo Malargüe">
            <Arriba texto="*Todo Malargüe*, ordenado." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("mandado")} name="Mandado">
            <Arriba texto="¿Un mandado? *Un toque.*" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Bajala y probala." cta="Descargá la app" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>

        <PistaVoz src="vo/r11/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-pulso" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

const Arriba: React.FC<{ texto: string; pastilla?: string }> = ({ texto, pastilla }) => (
  <AbsoluteFill style={{ padding: `${SEGURO.arriba - 60}px ${SEGURO.costado}px 0`, gap: 18 }}>
    {pastilla ? <Pastilla texto={pastilla} at={2} /> : null}
    <Titular texto={texto} at={1} size={86} maxWidth={940} />
  </AbsoluteFill>
);
