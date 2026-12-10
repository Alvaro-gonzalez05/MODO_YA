import { loadFont } from "@remotion/fonts";
import { staticFile } from "remotion";

// Las tipografías de MODO YA son las mismas de la landing: Archivo para los
// titulares (itálica, pesada y ancha) y Outfit para el texto.
//
// Se cargan LOCALES, no de Google Fonts: el Chrome que renderiza no siempre
// tiene salida a internet, y así el render no depende de eso.

const archivo = (file: string, weight: string, style: "italic" | "normal") =>
  loadFont({ family: "Archivo", url: staticFile(`fonts/${file}`), weight, style, format: "woff2" });

const outfit = (file: string, weight: string) =>
  loadFont({ family: "Outfit", url: staticFile(`fonts/${file}`), weight, format: "woff2" });

Promise.all([
  // La variable itálica cubre todo el rango de peso y de ancho: los titulares
  // usan `font-variation-settings` para estirarla a 125 de ancho, que es el
  // look de la landing.
  archivo("archivo-var-italic.woff2", "400 900", "italic"),
  archivo("archivo-700.woff2", "700", "normal"),
  outfit("outfit-400.woff2", "400"),
  outfit("outfit-600.woff2", "600"),
  outfit("outfit-800.woff2", "800"),
]);
