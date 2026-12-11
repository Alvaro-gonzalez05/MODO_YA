import React from "react";
import { AbsoluteFill, interpolate, useCurrentFrame } from "remotion";
import { EXPO } from "../anim";
import { K, titulo } from "../kit/tokens";

/*
 * Lo que comparten las piezas del lanzamiento. La app todavía no salió: nada
 * de esto dice una fecha, "ya disponible" ni que está en revisión (pedido de
 * la clienta): solo "próximamente" y "muy pronto".
 */

/** Muestra a los hijos solo entre dos fotogramas. */
export const Entre: React.FC<{ desde: number; hasta: number; children: React.ReactNode }> = ({ desde, hasta, children }) => {
  const f = useCurrentFrame();
  return f >= desde && f < hasta ? <>{children}</> : null;
};

/** Luz amarilla de fondo que late despacio: el "algo se viene". */
export const Resplandor: React.FC<{ y?: string; fuerza?: number }> = ({ y = "58%", fuerza = 0.22 }) => {
  const f = useCurrentFrame();
  const a = fuerza * (0.75 + 0.25 * Math.sin(f / 12));
  return <AbsoluteFill style={{ background: `radial-gradient(circle at 50% ${y}, rgba(245,197,24,${a}), transparent 58%)` }} />;
};

/**
 * El cartel de PRÓXIMAMENTE, con un punto que late como "en vivo". Reemplaza a
 * la tarjeta de "en revisión": hacia afuera solo se dice "muy pronto", sin
 * contar en qué etapa está la app. En las imágenes fijas va con `at` negativo.
 */
export const Proximamente: React.FC<{ at?: number; size?: number }> = ({ at = -100, size = 66 }) => {
  const f = useCurrentFrame();
  const entra = interpolate(f, [at, at + 12], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: EXPO });
  const late = 0.5 + 0.5 * Math.sin(f / 5);
  return (
    <div style={{ display: "flex", alignItems: "center", gap: size * 0.32, padding: `${size * 0.32}px ${size * 0.6}px`, borderRadius: 999, background: K.amarillo, color: K.negro, opacity: entra, scale: String(0.7 + 0.3 * entra), boxShadow: `0 0 ${60 + 40 * late}px rgba(245,197,24,${0.35 + 0.25 * late})` }}>
      <div style={{ width: size * 0.3, height: size * 0.3, borderRadius: 99, background: K.negro, opacity: 0.4 + 0.6 * late }} />
      <span style={{ ...titulo(size, 125), whiteSpace: "nowrap" }}>PRÓXIMAMENTE</span>
    </div>
  );
};
