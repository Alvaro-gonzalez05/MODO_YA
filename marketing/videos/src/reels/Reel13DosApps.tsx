import React from "react";
import { AbsoluteFill, Easing, interpolate, Series, useCurrentFrame } from "remotion";
import vo from "../../public/vo/r13/vo.json";
import { Cierre } from "../kit/cierre";
import { Celular3D, type Paso } from "../kit/celular3d";
import { Escena } from "../kit/escena";
import { Lineas, Palabrazo, Punch } from "../kit/ritmo";
import { K, SEGURO } from "../kit/tokens";
import { Titular } from "../kit/tipo";
import { armarVoz, GANANCIA_SFX, PistaVoz, type VoData } from "../kit/voz";
import { Sfx, SfxGain } from "../sound";
import { PARCHES_INICIO } from "./Reel11PorDentro";

/**
 * REEL 13 — "Dos apps". Tres celulares en un carrusel 3D que gira, cada uno
 * con una pantalla real: pedir, mandar y la app del rider. Al final se
 * acomodan uno al lado del otro: todo conectado.
 */
const V = armarVoz(vo as VoData);
export const REEL13_FRAMES = V.total;

const TELEFONOS: { pasos: Paso[]; riders?: boolean }[] = [
  { pasos: [{ src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO }] },
  { pasos: [{ src: "app/mandado.jpg", desde: 0 }] },
  { pasos: [{ src: "app/rider-inicio.jpg", desde: 0 }], riders: true },
];

const suave = { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.7, 0, 0.25, 1) } as const;

export const Reel13DosApps: React.FC = () => {
  const mandar = V.inicioDe("mandar");
  const repartir = V.inicioDe("repartir");
  const todo = V.inicioDe("todo");
  const cierre = V.inicioDe("cierre");

  // cuánto giró el carrusel (grados) y cuánto se abrió en fila (0..1)
  const giro = (f: number) => interpolate(f, [0, 20, mandar, mandar + 12, repartir, repartir + 12], [-160, 0, 0, 120, 120, 240], suave);
  const fila = (f: number) => interpolate(f, [todo, todo + 16], [0, 1], suave);
  const sale = (f: number) => interpolate(f, [cierre - 12, cierre + 2], [0, 1], suave);

  // Cada celular: en el carrusel su ángulo es i·120 − giro. El más cercano se dibuja último.
  const orden = (f: number) =>
    [0, 1, 2].map((i) => ({ i, c: Math.cos(((i * 120 - giro(f)) * Math.PI) / 180) })).sort((a, b) => a.c - b.c);

  return (
    <SfxGain.Provider value={GANANCIA_SFX}>
      <AbsoluteFill style={{ backgroundColor: K.negro }}>
        <Escena fondo="negro" dur={V.total} camara={false}>
          <AbsoluteFill style={{ background: "radial-gradient(circle at 50% 60%, rgba(245,197,24,0.22), transparent 55%)" }} />
          <Lineas cantidad={14} opacidad={0.22} velocidad={1.3} />
        </Escena>

        <Sfx name="whooshLong" at={0} volume={0.5} />
        <Sfx name="whip" at={mandar} volume={0.5} />
        <Sfx name="whip" at={repartir} volume={0.5} />
        <Sfx name="powerup" at={todo + 2} volume={0.4} />
        <Sfx name="whooshLong" at={cierre - 12} volume={0.45} />

        <Punch en={[mandar + 12, repartir + 12, todo + 16]} fuerza={0.5}>
          <Carrusel giro={giro} fila={fila} sale={sale} orden={orden} />
        </Punch>

        <Series>
          <Series.Sequence durationInFrames={V.dur("gancho")} name="Pedir">
            <Arriba texto="Una app para *pedir*…" etiqueta="PEDÍS" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("mandar")} name="Mandar">
            <Arriba texto="para *mandar* lo que sea…" etiqueta="MANDÁS" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("repartir")} name="Repartir">
            <Arriba texto="y la del *rider*." etiqueta="REPARTÍS" />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("todo")} name="Todo conectado">
            <Arriba texto="Todo conectado, *en vivo*." />
          </Series.Sequence>
          <Series.Sequence durationInFrames={V.dur("cierre")} name="Cierre">
            <Escena fondo="negro" dur={V.dur("cierre")} camara={false}>
              <Cierre frase="Bajá la tuya." cta="Descargá la app" at={4} />
            </Escena>
          </Series.Sequence>
        </Series>

        <PistaVoz src="vo/r13/vo.wav" finDeVoz={V.finDeVoz} musica="modo-ya-ruta-ia" />
      </AbsoluteFill>
    </SfxGain.Provider>
  );
};

type Curvas = { giro: (f: number) => number; fila: (f: number) => number; sale: (f: number) => number };

/** Los tres celulares, dibujados del más lejano al más cercano en cada fotograma. */
const Carrusel: React.FC<Curvas & { orden: (f: number) => { i: number; c: number }[] }> = ({ orden, ...curvas }) => {
  const f = useCurrentFrame();
  return (
    <>
      {orden(f).map(({ i }) => (
        <Telefono key={i} i={i} {...curvas} />
      ))}
    </>
  );
};

const Telefono: React.FC<Curvas & { i: number }> = ({ i, giro, fila, sale }) => (
  <Celular3D
    ancho={520}
    riders={TELEFONOS[i].riders}
    pasos={TELEFONOS[i].pasos}
    mov={(f) => {
      const a = i * 120 - giro(f);
      const r = (a * Math.PI) / 180;
      const c = Math.cos(r);
      const t = fila(f);
      return {
        ry: (1 - t) * a + t * (i - 1) * -14,
        rx: 6,
        x: (1 - t) * 420 * Math.sin(r) + t * (i - 1) * 330,
        y: 120 + (1 - t) * (1 - c) * -40 - sale(f) * 300,
        s: ((1 - t) * (0.62 + 0.3 * c) + t * 0.58) * (1 - sale(f) * 0.7),
      };
    }}
  />
);

const Arriba: React.FC<{ texto: string; etiqueta?: string }> = ({ texto, etiqueta }) => (
  <>
    <AbsoluteFill style={{ padding: `${SEGURO.arriba - 80}px ${SEGURO.costado}px 0` }}>
      <Titular texto={texto} at={1} size={96} maxWidth={940} />
    </AbsoluteFill>
    {etiqueta ? (
      <AbsoluteFill style={{ justifyContent: "flex-end", alignItems: "center", paddingBottom: SEGURO.abajo - 70 }}>
        <Palabrazo texto={etiqueta} at={4} size={120} color={K.amarillo} />
      </AbsoluteFill>
    ) : null}
  </>
);
