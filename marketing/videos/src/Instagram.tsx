import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { Plato } from "./kit/foto";
import { MapaMalargue } from "./kit/mapa";
import { K, titulo, UI } from "./kit/tokens";

/*
 * Las piezas fijas para abrir el perfil: foto de perfil, tapas de las
 * historias destacadas y el posteo de lanzamiento. Se exportan como imagen
 * desde el Studio (botón Render → PNG) o con `npx remotion still`.
 */

/** Foto de perfil: el pin con la moto, solo. Instagram la recorta en círculo. */
export const Avatar: React.FC = () => (
  <AbsoluteFill style={{ background: K.negro, justifyContent: "center", alignItems: "center" }}>
    <AbsoluteFill style={{ background: "radial-gradient(circle, rgba(245,197,24,0.18), transparent 60%)" }} />
    <Img src={staticFile("marca/pin-moto.png")} style={{ width: 760, translate: "0 30px" }} />
  </AbsoluteFill>
);

/** Tapa de destacada: un ícono grande sobre negro, con aro amarillo. */
export const Destacada: React.FC<{ icono: string; texto: string }> = ({ icono, texto }) => (
  <AbsoluteFill style={{ background: K.negro, justifyContent: "center", alignItems: "center" }}>
    <div
      style={{
        width: 760,
        height: 760,
        borderRadius: "50%",
        border: `22px solid ${K.amarillo}`,
        display: "flex",
        flexDirection: "column",
        justifyContent: "center",
        alignItems: "center",
        gap: 20,
      }}
    >
      {/* El emoji de Windows trae sus colores (la moto sale rosa): se tiñe de amarillo. */}
      <div style={{ fontSize: 300, lineHeight: 1, filter: "grayscale(1) sepia(1) saturate(6) hue-rotate(8deg) brightness(1.15)" }}>{icono}</div>
      <div style={{ ...titulo(84, 115), color: K.blanco }}>{texto}</div>
    </div>
  </AbsoluteFill>
);

export const DESTACADAS = [
  { id: "Destacada-Como-Pedir", icono: "📱", texto: "PEDIR" },
  { id: "Destacada-Locales", icono: "🍕", texto: "LOCALES" },
  { id: "Destacada-Mandados", icono: "📦", texto: "MANDADOS" },
  { id: "Destacada-Riders", icono: "🛵", texto: "RIDERS" },
  { id: "Destacada-Comercios", icono: "🏪", texto: "COMERCIOS" },
];

/** Primer posteo (4:5): "Llegó MODO YA a Malargüe", con el mapa de fondo. */
export const Lanzamiento: React.FC = () => (
  <AbsoluteFill style={{ background: K.negro }}>
    <div style={{ opacity: 0.85 }}>
      <MapaMalargue recorrido="largo" alReves at={-100} desde={-100} dur={1} zoom={0.95} ancho={1080} alto={1350} etiquetas={["", "Tu casa"]} />
    </div>
    <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(10,10,10,0.96) 0%, rgba(10,10,10,0.2) 45%, rgba(10,10,10,0.9) 100%)" }} />
    <Plato src="ia/pizza.png" at={-100} size={440} x={640} y={1000} giro={8} />
    <AbsoluteFill style={{ padding: 80, gap: 26 }}>
      <div style={{ ...titulo(64, 115), color: K.amarillo }}>LLEGÓ</div>
      <Img src={staticFile("marca/logo.png")} style={{ width: 420, marginTop: -10 }} />
      <div style={{ fontFamily: UI, fontWeight: 600, fontSize: 52, color: K.blanco, lineHeight: 1.2, maxWidth: 560 }}>
        El delivery de Malargüe, en una app.
      </div>
      <div style={{ marginTop: "auto", alignSelf: "flex-start", padding: "22px 44px", borderRadius: 999, background: K.amarillo, color: K.negro, ...titulo(40, 112, 800) }}>
        Descargá la app
      </div>
    </AbsoluteFill>
  </AbsoluteFill>
);
