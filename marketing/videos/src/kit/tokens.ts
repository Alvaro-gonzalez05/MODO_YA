import "../brand"; // carga las tipografías locales

/**
 * Identidad de MODO YA: **negro y amarillo**, nada más.
 *
 * Los valores salen de la landing (`landing/index.html` del repo MODO_YA) y
 * del sistema de diseño de la app (`packages/my_ui/lib/src/tokens.dart`). El
 * amarillo de la marca es el mismo en los dos lados; la app lo usa sobre
 * blanco y la comunicación sobre negro, que es el look de estos reels.
 */
export const K = {
  negro: "#0A0A0A",
  negro2: "#121212",
  negro3: "#1E1E1E",
  amarillo: "#F5C518",
  amarillo2: "#FFD84A",
  amarilloPalido: "#FFF3C4",
  blanco: "#FFFFFF",
  gris: "#F4F4F6",
  grisTexto: "#5B5B66",
  ok: "#1E9E5A",
  error: "#D93A2B",
} as const;

export type Fondo = "negro" | "amarillo" | "blanco";

/** Qué color lleva cada cosa según el fondo de la escena. */
export const FONDOS: Record<
  Fondo,
  { bg: string; fg: string; acento: string; sobreAcento: string; tarjeta: string; sobreTarjeta: string; apagado: string; linea: string }
> = {
  negro: {
    bg: K.negro,
    fg: K.blanco,
    acento: K.amarillo,
    sobreAcento: K.negro,
    tarjeta: K.negro3,
    sobreTarjeta: K.blanco,
    apagado: "rgba(255,255,255,0.6)",
    linea: "rgba(255,255,255,0.14)",
  },
  amarillo: {
    bg: K.amarillo,
    fg: K.negro,
    acento: K.negro,
    sobreAcento: K.amarillo,
    tarjeta: K.blanco,
    sobreTarjeta: K.negro,
    apagado: "rgba(10,10,10,0.62)",
    linea: "rgba(10,10,10,0.2)",
  },
  blanco: {
    bg: K.gris,
    fg: K.negro,
    acento: K.amarillo,
    sobreAcento: K.negro,
    tarjeta: K.blanco,
    sobreTarjeta: K.negro,
    apagado: K.grisTexto,
    linea: "rgba(10,10,10,0.12)",
  },
};

/** Titulares: Archivo itálica, pesada y ANCHA. Es la firma visual de la marca. */
export const TITULO = "Archivo, 'Arial Black', Impact, sans-serif";
/** Texto corrido e interfaz. */
export const UI = "Outfit, 'Segoe UI', system-ui, sans-serif";

/**
 * El estiramiento de la Archivo variable. La landing usa 125 en los <h1> y
 * 112 en los botones; se replica para que el reel y la web se vean iguales.
 */
export const ancho = (wdth = 125) => ({ fontVariationSettings: `"wdth" ${wdth}` });

/** Estilo completo de un titular de marca. */
export const titulo = (size: number, wdth = 125, weight = 900) =>
  ({
    fontFamily: TITULO,
    fontStyle: "italic" as const,
    fontWeight: weight,
    fontSize: size,
    lineHeight: 0.94,
    letterSpacing: "-0.015em",
    ...ancho(wdth),
  });

// La música va a 120 BPM: un tiempo = 15 fotogramas, un compás = 60.
export const TIEMPO = 15;
export const COMPAS = 60;

/** Brillo amarillo del elemento activo, igual que en la app. */
export const BRILLO = `0 10px 28px rgba(245,197,24,0.35)`;

/**
 * Zona segura de Reels: Instagram tapa arriba y abajo. Nada importante va
 * fuera de estos márgenes.
 */
export const SEGURO = { arriba: 230, abajo: 430, costado: 70 } as const;
