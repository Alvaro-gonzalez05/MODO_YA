import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { Celular3D } from "../kit/celular3d";
import { K, UI } from "../kit/tokens";
import { celu45, Fondo, type Lamina, mapa45, Marca, plato, Texto } from "../Piezas";
import { PARCHES_INICIO } from "../reels/Reel11PorDentro";
import { Proximamente, Resplandor } from "./comun";

/*
 * Historias (1080×1920) y posts (4:5) de los tres días del lanzamiento.
 *
 * En las historias, Instagram tapa unos 250 px arriba (la barra con la foto
 * de perfil) y unos 340 abajo (responder): todo va entre esas dos franjas.
 * Las que piden una encuesta o una cuenta regresiva dejan el lugar vacío
 * (`sticker`) para poner el sticker de Instagram al subirla.
 */

type Historia = Fondo & { id: string; titulo: string; bajada?: string; etiqueta?: string; size?: number; logo?: boolean; sticker?: boolean };

export const HistoriaLanz: React.FC<Historia> = (h) => {
  const am = h.color === "amarillo" && !h.foto;
  const fg = am ? K.negro : K.blanco;
  return (
    <AbsoluteFill>
      <Fondo {...h} oscuro={0.8} />
      <Marca y={270} oscuro={am} />
      <div style={{ position: "absolute", left: 70, right: 70, bottom: h.sticker ? 760 : 400, display: "flex", flexDirection: "column", gap: 26 }}>
        {h.logo ? <Img src={staticFile("marca/logo.png")} style={{ width: 380, marginBottom: 10 }} /> : null}
        {h.etiqueta ? (
          <div style={{ alignSelf: "flex-start", padding: "10px 24px", borderRadius: 99, background: am ? K.negro : K.amarillo, color: am ? K.amarillo : K.negro, fontFamily: UI, fontWeight: 700, fontSize: 32 }}>{h.etiqueta}</div>
        ) : null}
        <Texto t={h.titulo} size={h.size ?? 118} color={fg} acento={am ? K.blanco : K.amarillo} />
        {h.bajada ? <div style={{ fontFamily: UI, fontWeight: 500, fontSize: 44, lineHeight: 1.3, color: am ? "rgba(10,10,10,0.75)" : "rgba(255,255,255,0.88)" }}>{h.bajada}</div> : null}
      </div>
    </AbsoluteFill>
  );
};

/** El celular de espaldas: se ve el dorso amarillo con el logo, no la app. Para los avances. */
const dorso = (top = -200, ancho = 520) => (
  <AbsoluteFill style={{ top }}>
    <Resplandor y="50%" fuerza={0.3} />
    <Celular3D ancho={ancho} pasos={[{ src: "app/inicio.jpg", desde: 0 }]} mov={() => ({ ry: 200, rx: 8, rz: -6, y: 0, s: 1 })} />
  </AbsoluteFill>
);
const celuHistoria = (src: string) => (
  <AbsoluteFill style={{ top: -230 }}>
    <Celular3D ancho={400} mov={() => ({ ry: -18, rx: 8, y: 0, s: 1 })} pasos={[{ src, desde: 0, parches: src === "app/inicio.jpg" ? PARCHES_INICIO : undefined }]} />
  </AbsoluteFill>
);
const proximamente = (
  <AbsoluteFill style={{ alignItems: "center", top: 1020 }}>
    <Proximamente />
  </AbsoluteFill>
);

export const HISTORIAS_LANZ: Historia[] = [
  // Día 11: intriga
  { id: "Lanz11-Historia-1", titulo: "Algo se viene para *Malargüe*.", bajada: "Quedate cerca 👀", visual: dorso(-330, 420), size: 124 },
  { id: "Lanz11-Historia-2", color: "amarillo", etiqueta: "Pista", titulo: "Tiene *moto*. Y es *de acá*.", bajada: "¿Adivinás qué es? Respondé acá abajo.", size: 130, sticker: true },
  { id: "Lanz11-Historia-3", logo: true, titulo: "Muy *pronto*.", bajada: "Tocá el recordatorio y te avisamos.", visual: <Resplandor y="35%" fuerza={0.3} />, size: 150, sticker: true },
  // Día 12: qué es y en qué está
  { id: "Lanz12-Historia-1", etiqueta: "Se viene", titulo: "El delivery de *Malargüe*, en una app.", visual: celuHistoria("app/inicio.jpg"), size: 104 },
  { id: "Lanz12-Historia-2", titulo: "Ya *casi*.", bajada: "Muy pronto, en tu celular. Activá las notificaciones 🔔", visual: proximamente, size: 150 },
  { id: "Lanz12-Historia-3", color: "amarillo", titulo: "¿Qué pedirías *primero*?", bajada: "Votá acá abajo 👇", size: 130, sticker: true },
  // Día 13: sumarse antes de que salga
  { id: "Lanz13-Historia-1", foto: "ia/rosa-feliz.jpg", etiqueta: "Comercios", titulo: "¿Tenés un *local*? Sumalo antes de que salga.", bajada: "Anotarse es gratis. Link en la bio.", size: 100 },
  { id: "Lanz13-Historia-2", foto: "ia/rider-casco.jpg", etiqueta: "Riders", titulo: "¿Tenés *moto*? Sumate como rider.", bajada: "Repartí en tus horarios. Link en la bio.", size: 104 },
  { id: "Lanz13-Historia-3", logo: true, titulo: "*Ya casi.*", bajada: "Activá las notificaciones 🔔 y te avisamos el día que sale.", visual: <Resplandor y="40%" fuerza={0.3} />, size: 170 },
];

export const POSTS_LANZ: { id: string; lamina: Lamina }[] = [
  { id: "Lanz11-Post", lamina: { titulo: "Algo se viene para *Malargüe*.", bajada: "Muy pronto. Activá las notificaciones.", visual: dorso(-170, 340), size: 104 } },
  { id: "Lanz13-Post", lamina: { color: "amarillo", titulo: "¿Qué es lo *primero* que vas a pedir?", bajada: "Contanos en los comentarios 👇", visual: plato("ia/pizza.png", 520, 560), size: 100 } },
];

/** El carrusel del día 12: qué es MODO YA, en cinco láminas. */
export const CARRUSEL_LANZ: { id: string; laminas: Lamina[] } = {
  id: "Lanz12-Carrusel",
  laminas: [
    { titulo: "Se viene *MODO YA*", bajada: "El delivery de Malargüe, en una app.", sigue: true, visual: dorso(-170, 340), size: 116 },
    { titulo: "Pedís de los *locales de acá*", bajada: "Todos los que estén abiertos, con fotos y precios.", visual: celu45("app/inicio.jpg") },
    { titulo: "Pagás con *tarjeta* y lo seguís *en vivo*", bajada: "Ves la moto en el mapa hasta tu puerta.", visual: mapa45, size: 90 },
    { titulo: "¿Un *mandado*? También", bajada: "Un rider retira lo que necesites y te lo lleva.", visual: celu45("app/mandado.jpg", false, 14) },
    { color: "amarillo", titulo: "Muy pronto, *en tu celular*", cta: "Activá las notificaciones", bajada: "Seguinos para enterarte el día que sale." },
  ],
};
