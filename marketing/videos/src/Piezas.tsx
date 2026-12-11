import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { Celular3D, Mano } from "./kit/celular3d";
import { Plato } from "./kit/foto";
import { MapaMalargue } from "./kit/mapa";
import { K, titulo, UI } from "./kit/tokens";
import { BarraApp, Celular, Renglon } from "./kit/ui";
import { Avatar, Destacada, DESTACADAS, Lanzamiento } from "./Instagram";
import { PARCHES_INICIO } from "./reels/Reel11PorDentro";

/*
 * Las piezas fijas del perfil: portadas de los reels, posts, carruseles y una
 * vista de cómo queda el perfil armado. Todo es imagen fija (<Still>).
 *
 * Instagram muestra la grilla del perfil en 4:5 (1080×1350), recortando el
 * centro de la portada de 1080×1920: por eso lo importante de cada portada va
 * entre y=300 y y=1620.
 */

// ── Fondos ───────────────────────────────────────────────────────────────

export type Fondo = { foto?: string; color?: "negro" | "amarillo"; foco?: string; visual?: React.ReactNode };

export const Fondo: React.FC<Fondo & { oscuro?: number }> = ({ foto, color = "negro", foco = "center", visual, oscuro = 0.7 }) => (
  <AbsoluteFill style={{ background: color === "amarillo" ? K.amarillo : K.negro }}>
    {foto ? <Img src={staticFile(foto)} style={{ width: "100%", height: "100%", objectFit: "cover", objectPosition: foco }} /> : null}
    {visual}
    {foto ? <AbsoluteFill style={{ background: `linear-gradient(180deg, rgba(10,10,10,${oscuro * 0.3}) 0%, rgba(10,10,10,0) 30%, rgba(10,10,10,${oscuro}) 62%, rgba(10,10,10,0.95) 100%)` }} /> : null}
  </AbsoluteFill>
);

/** El pin de la marca chiquito, arriba, para que en la grilla se reconozca de quién es. */
export const Marca: React.FC<{ y: number; oscuro?: boolean }> = ({ y, oscuro }) => (
  <div style={{ position: "absolute", top: y, left: 70, display: "flex", alignItems: "center", gap: 14 }}>
    <Img src={staticFile("marca/pin-moto.png")} style={{ width: 70 }} />
    <span style={{ ...titulo(34, 115), color: oscuro ? K.negro : K.blanco }}>MODO YA</span>
  </div>
);

/** Un título donde lo que va entre *asteriscos* sale en el color de acento. */
export const Texto: React.FC<{ t: string; size: number; color: string; acento: string }> = ({ t, size, color, acento }) => (
  <div style={{ ...titulo(size, 118), color, lineHeight: 0.98, textShadow: color === K.blanco ? "0 8px 30px rgba(0,0,0,0.5)" : undefined }}>
    {t.split(/(\*[^*]+\*)/).map((p, i) => (p.startsWith("*") ? <span key={i} style={{ color: acento }}>{p.slice(1, -1)}</span> : <span key={i}>{p}</span>))}
  </div>
);

// ── Portadas de los reels (1080×1920) ────────────────────────────────────

export type Portada = Fondo & { id: string; titulo: string; etiqueta: string; size?: number };

const sobreAmarillo = (f: Fondo) => f.color === "amarillo" && !f.foto;

export const PortadaReel: React.FC<Portada> = (p) => {
  const am = sobreAmarillo(p);
  return (
    <AbsoluteFill>
      <Fondo {...p} />
      <Marca y={330} oscuro={am} />
      <div style={{ position: "absolute", left: 70, right: 70, bottom: 330, display: "flex", flexDirection: "column", gap: 26 }}>
        <div style={{ alignSelf: "flex-start", padding: "10px 24px", borderRadius: 99, background: am ? K.negro : K.amarillo, color: am ? K.amarillo : K.negro, fontFamily: UI, fontWeight: 700, fontSize: 30 }}>
          {p.etiqueta}
        </div>
        <Texto t={p.titulo} size={p.size ?? 120} color={am ? K.negro : K.blanco} acento={am ? K.blanco : K.amarillo} />
      </div>
    </AbsoluteFill>
  );
};

// Celular y mano van más chicos y algo abajo: arriba está la marca, y la grilla recorta el 4:5 del centro.
const celu = (src: string, riders = false, ry = -20) => (
  <AbsoluteFill style={{ top: -150 }}>
    <Celular3D ancho={440} riders={riders} mov={() => ({ ry, rx: 8, y: 0, s: 1 })} pasos={[{ src, desde: 0, parches: src === "app/inicio.jpg" ? PARCHES_INICIO : undefined }]} />
  </AbsoluteFill>
);
const mapa = (r: "largo" | "centro" | "mandado") => (
  <div style={{ opacity: 0.9 }}>
    <MapaMalargue recorrido={r} at={-100} desde={-100} dur={1} zoom={1.3} sigue={0.5} etiquetas={[]} />
  </div>
);
export const plato = (src: string, y = 820, size = 820) => <Plato src={src} at={-100} size={size} x={540} y={y} giro={-6} />;

export const PORTADAS: Portada[] = [
  { id: "Reel01-Que-Pedir", etiqueta: "¿Qué pedimos?", titulo: "Nueve de la noche y *no sabés qué pedir*", visual: plato("ia/pizza.png") },
  { id: "Reel02-No-Salir", etiqueta: "Invierno", titulo: "Afuera, *5°*. Vos, en la cama.", foto: "ia/cama-celular.jpg" },
  { id: "Reel03-Tenes-Un-Local", etiqueta: "Comercios", titulo: "¿Tenés un *local* en Malargüe?", color: "amarillo", size: 130 },
  { id: "Reel04-Ir-A-Buscarlo", etiqueta: "Historia", titulo: "*20 cuadras* por una pizza fría", foto: "ia/calle-invierno.jpg" },
  { id: "Reel05-El-Recorrido", etiqueta: "Mapa en vivo", titulo: "Malargüe, *calle por calle*", visual: mapa("largo") },
  { id: "Reel06-Antojo", etiqueta: "Antojo", titulo: "¿Qué *pinta* hoy?", color: "amarillo", size: 150, visual: plato("ia/burger.png", 900, 760) },
  { id: "Reel07-Mandados", etiqueta: "Cadetería", titulo: "También hace *mandados*", visual: mapa("mandado") },
  { id: "Reel08-Postal", etiqueta: "Malargüe", titulo: "Volcanes, castillos… y *delivery de verdad*", foto: "fotos/pincheira.jpg", size: 104 },
  { id: "Reel09-Tres-Pasos", etiqueta: "Cómo pedir", titulo: "Pedir es *1 · 2 · 3*", color: "amarillo", size: 140 },
  { id: "Reel10-Riders", etiqueta: "Riders", titulo: "¿Tenés *moto*?", foto: "ia/rider-noche.jpg", size: 150 },
  { id: "Reel11-Por-Dentro", etiqueta: "La app real", titulo: "MODO YA *por dentro*", visual: celu("app/inicio.jpg") },
  { id: "Reel12-Agarra-El-Celu", etiqueta: "Mandados", titulo: "Un mandado, *un toque*", visual: <AbsoluteFill style={{ top: -170, scale: "0.78" }}><Mano pasos={[{ src: "app/mandado.jpg", desde: 0 }]} /></AbsoluteFill> },
  { id: "Reel13-Dos-Apps", etiqueta: "La app real", titulo: "Pedís. Mandás. *Repartís.*", visual: celu("app/rider-inicio.jpg", true, 24) },
  { id: "Reel14-Conectate", etiqueta: "Riders", titulo: "Así arranca *tu jornada*", visual: celu("app/rider-inicio.jpg", true) },
  { id: "Reel15-De-Tu-Pantalla", etiqueta: "La app real", titulo: "De tu pantalla *a tu puerta*", visual: <AbsoluteFill style={{ top: -170, scale: "0.78" }}><Mano pasos={[{ src: "app/inicio.jpg", desde: 0, parches: PARCHES_INICIO }]} /></AbsoluteFill> },
  { id: "Reel16-La-Previa", etiqueta: "Historia", titulo: "Partido en media hora y la heladera *vacía*", foto: "ia/amigos-sillon.jpg", size: 104 },
  { id: "Reel17-Un-Dia-De-Mati", etiqueta: "Historia · Riders", titulo: "Un día de *Mati*, rider", foto: "ia/rider-casco.jpg" },
  { id: "Reel18-El-Local-De-Rosa", etiqueta: "Historia · Comercios", titulo: "El viernes de *Rosa*", foto: "ia/rosa-mostrador.jpg" },
  { id: "Reel19-Calor", etiqueta: "Verano", titulo: "Afuera, *34°*. ¿Salir? Ni loco.", foto: "ia/ventilador.jpg" },
];

// ── Láminas 4:5 (posts y carruseles, 1080×1350) ──────────────────────────

export type Lamina = Fondo & { titulo: string; bajada?: string; n?: string; total?: number; sigue?: boolean; cta?: string; riders?: boolean; size?: number };

export const LaminaPost: React.FC<Lamina> = (l) => {
  const am = sobreAmarillo(l);
  const fg = am ? K.negro : K.blanco;
  return (
    <AbsoluteFill>
      <Fondo {...l} oscuro={0.8} />
      <Marca y={60} oscuro={am} />
      {l.n ? (
        <div style={{ position: "absolute", top: 70, right: 70, fontFamily: UI, fontWeight: 700, fontSize: 30, color: am ? "rgba(10,10,10,0.6)" : "rgba(255,255,255,0.6)" }}>
          {l.n}/{l.total}
        </div>
      ) : null}
      <div style={{ position: "absolute", left: 70, right: 70, bottom: 80, display: "flex", flexDirection: "column", gap: 22 }}>
        {l.cta ? <Img src={staticFile(l.riders ? "marca/logo-riders.png" : "marca/logo.png")} style={{ width: 340, marginBottom: 10 }} /> : null}
        <Texto t={l.titulo} size={l.size ?? 96} color={fg} acento={am ? K.blanco : K.amarillo} />
        {l.bajada ? <div style={{ fontFamily: UI, fontWeight: 500, fontSize: 40, lineHeight: 1.3, color: am ? "rgba(10,10,10,0.75)" : "rgba(255,255,255,0.85)" }}>{l.bajada}</div> : null}
        {l.cta ? (
          <div style={{ alignSelf: "flex-start", marginTop: 10, padding: "22px 44px", borderRadius: 99, background: am ? K.negro : K.amarillo, color: am ? K.amarillo : K.negro, ...titulo(38, 112, 800) }}>{l.cta}</div>
        ) : null}
        {l.sigue ? <div style={{ fontFamily: UI, fontWeight: 700, fontSize: 32, color: am ? K.negro : K.amarillo }}>Deslizá →</div> : null}
      </div>
    </AbsoluteFill>
  );
};

export const celu45 = (src: string, riders = false, ry = -16) => (
  <AbsoluteFill style={{ top: -190 }}>
    <Celular3D ancho={360} riders={riders} mov={() => ({ ry, rx: 6, y: 0, s: 1 })} pasos={[{ src, desde: 0, parches: src === "app/inicio.jpg" ? PARCHES_INICIO : undefined }]} />
  </AbsoluteFill>
);
export const pago = (
  <AbsoluteFill style={{ alignItems: "center", top: 150 }}>
    <Celular at={-100} w={520} h={640} rot={-5} flota={false}>
      <BarraApp titulo="Tu pedido" />
      <div style={{ padding: 26, display: "flex", flexDirection: "column", gap: 18 }}>
        <Renglon k="1× Muzzarella grande" v="$9.800" at={-100} />
        <Renglon k="Envío" v="$1.350" at={-100} />
        <Renglon k="Total" v="$11.150" at={-100} fuerte />
        <div style={{ marginTop: 10, padding: "22px 0", borderRadius: 99, background: K.amarillo, color: K.negro, textAlign: "center", ...titulo(32, 112) }}>Pagar con tarjeta</div>
      </div>
    </Celular>
  </AbsoluteFill>
);
export const mapa45 = (
  <div style={{ opacity: 0.95 }}>
    <MapaMalargue recorrido="centro" at={-100} desde={-100} dur={1} zoom={1.9} sigue={0.6} etiquetas={["Local", "Tu casa"]} alto={1350} />
  </div>
);

export const CARRUSELES: { id: string; laminas: Lamina[] }[] = [
  {
    id: "Carrusel-Como-Pedir",
    laminas: [
      { color: "amarillo", titulo: "Cómo pedir en *MODO YA*", bajada: "Tres pasos, desde el sillón.", sigue: true, size: 120, visual: plato("ia/pizza.png", 420, 620) },
      { titulo: "*1.* Elegís", bajada: "Todos los locales de Malargüe abiertos ahora, con fotos y precios.", visual: celu45("app/inicio.jpg") },
      { titulo: "*2.* Pagás con tarjeta", bajada: "Adentro de la app. Sin juntar plata, sin llamar a nadie.", visual: pago },
      { titulo: "*3.* Lo seguís en vivo", bajada: "Ves la moto en el mapa hasta tu puerta.", visual: mapa45 },
      { titulo: "Bajala *y probala*", cta: "Descargá la app", bajada: "Link en la bio." },
    ],
  },
  {
    id: "Carrusel-Tenes-Un-Local",
    laminas: [
      { foto: "ia/rosa-mostrador.jpg", titulo: "¿Tenés un *local* en Malargüe?", bajada: "Esto es para vos.", sigue: true, size: 108 },
      { titulo: "Pedidos *ya cobrados*", bajada: "Te entran por la app, con lo que pidieron y la dirección. Sin efectivo en el mostrador.", foto: "ia/cocina-local.jpg" },
      { titulo: "El reparto, *resuelto*", bajada: "Cuando está listo, pasa un rider a buscarlo. Y si te pidieron por afuera, igual pedís uno.", foto: "ia/rosa-feliz.jpg", foco: "70% center" },
      { titulo: "El cliente lo sigue *en vivo*", bajada: "Menos llamadas preguntando “¿ya sale?”.", visual: mapa45 },
      { color: "amarillo", titulo: "Anotarse es *gratis*", cta: "Pre-inscribí tu local", bajada: "Link en la bio." },
    ],
  },
  {
    id: "Carrusel-Riders",
    laminas: [
      { foto: "ia/rider-casco.jpg", titulo: "¿Tenés *moto*? Sumate a repartir", sigue: true, size: 110 },
      { titulo: "Te conectás *cuando querés*", bajada: "Tocás “Conectarme” y te llegan los viajes que tenés cerca.", visual: celu45("app/rider-inicio.jpg", true) },
      { titulo: "Tus papeles, *al día*", bajada: "Licencia, seguro y DNI: los subís y la administración los revisa.", visual: celu45("app/rider-documentos.jpg", true, 16) },
      { titulo: "Sumate a *MODO YA Riders*", cta: "Sumate como rider", riders: true, bajada: "Link en la bio." },
    ],
  },
];

export const POSTS: { id: string; lamina?: Lamina; componente?: React.FC }[] = [
  { id: "Post-Lanzamiento", componente: Lanzamiento },
  { id: "Post-Mandados", lamina: { color: "amarillo", titulo: "¿Necesitás un *mandado*?", bajada: "Un rider retira y lleva. No compra ni pone plata: solo lleva y trae. Se paga en efectivo.", size: 104, visual: celu45("app/mandado.jpg", false, 14) } },
  { id: "Post-Hecho-En-Malargue", lamina: { foto: "fotos/payun.jpg", titulo: "Hecho en Malargüe, *para Malargüe*", bajada: "Locales de acá, riders de acá. Foto: rodoluca · CC BY-SA 3.0", size: 100 } },
];

// ── La vista del perfil armado ───────────────────────────────────────────

/** Una celda de la grilla: el componente real a 1080 de ancho, achicado y recortado a 4:5. */
const Celda: React.FC<{ alto: number; children: React.ReactNode; tipo?: "reel" | "carrusel"; fijado?: boolean }> = ({ alto, children, tipo, fijado }) => {
  const ancho = 358;
  const k = ancho / 1080;
  return (
    <div style={{ position: "relative", width: ancho, height: ancho * 1.25, overflow: "hidden", background: K.negro }}>
      <div style={{ position: "absolute", left: 0, top: ((ancho * 1.25) / k - alto) / 2 * k, width: 1080, height: alto, transform: `scale(${k})`, transformOrigin: "top left" }}>{children}</div>
      <div style={{ position: "absolute", top: 10, right: 12, display: "flex", gap: 8, fontSize: 24, color: "#fff", filter: "drop-shadow(0 1px 3px rgba(0,0,0,0.8))" }}>
        {fijado ? <span>📌</span> : null}
        {tipo === "reel" ? <span>▶</span> : tipo === "carrusel" ? <span>❐</span> : null}
      </div>
    </div>
  );
};

const porId = Object.fromEntries(PORTADAS.map((p) => [p.id, p]));
const reel = (id: string, fijado = false) => (
  <Celda key={id} alto={1920} tipo="reel" fijado={fijado}>
    <PortadaReel {...porId[id]} />
  </Celda>
);
const carrusel = (id: string) => (
  <Celda key={id} alto={1350} tipo="carrusel">
    <LaminaPost {...CARRUSELES.find((c) => c.id === id)!.laminas[0]} />
  </Celda>
);
const post = (id: string, fijado = false) => {
  const p = POSTS.find((x) => x.id === id)!;
  const C = p.componente;
  return (
    <Celda key={id} alto={1350} fijado={fijado}>
      {C ? <C /> : <LaminaPost {...p.lamina!} />}
    </Celda>
  );
};

/** Orden de la grilla: arriba lo fijado, después de lo más nuevo a lo más viejo (marketing/estrategia.md). */
const GRILLA = () => [
  post("Post-Lanzamiento", true),
  reel("Reel09-Tres-Pasos", true),
  reel("Reel11-Por-Dentro", true),
  reel("Reel19-Calor"),
  reel("Reel16-La-Previa"),
  carrusel("Carrusel-Tenes-Un-Local"),
  reel("Reel12-Agarra-El-Celu"),
  reel("Reel17-Un-Dia-De-Mati"),
  post("Post-Mandados"),
  reel("Reel13-Dos-Apps"),
  reel("Reel18-El-Local-De-Rosa"),
  carrusel("Carrusel-Riders"),
  reel("Reel14-Conectate"),
  reel("Reel15-De-Tu-Pantalla"),
  reel("Reel10-Riders"),
  carrusel("Carrusel-Como-Pedir"),
  reel("Reel01-Que-Pedir"),
  reel("Reel07-Mandados"),
  reel("Reel04-Ir-A-Buscarlo"),
  reel("Reel06-Antojo"),
  reel("Reel03-Tenes-Un-Local"),
  reel("Reel02-No-Salir"),
  post("Post-Hecho-En-Malargue"),
  reel("Reel08-Postal"),
  reel("Reel05-El-Recorrido"),
];

export const PERFIL_ALTO = Math.ceil(960 + Math.ceil(GRILLA().length / 3) * (358 * 1.25 + 3));

/** Cómo se vería el perfil con todo publicado (maqueta, no captura de Instagram). */
export const Perfil: React.FC = () => (
  <AbsoluteFill style={{ background: "#000", color: "#fff", fontFamily: UI }}>
    <div style={{ padding: "40px 40px 0", display: "flex", flexDirection: "column", gap: 26 }}>
      <div style={{ fontWeight: 700, fontSize: 40 }}>modoya.malargue</div>
      <div style={{ display: "flex", alignItems: "center", gap: 60 }}>
        <div style={{ width: 200, height: 200, borderRadius: "50%", overflow: "hidden", border: "4px solid #333", flexShrink: 0 }}>
          <div style={{ width: 1080, height: 1080, transform: `scale(${200 / 1080})`, transformOrigin: "top left" }}>
            <Avatar />
          </div>
        </div>
        <div style={{ display: "flex", gap: 70, textAlign: "center", fontSize: 30 }}>
          {[
            [String(GRILLA().length), "publicaciones"],
            ["—", "seguidores"],
            ["—", "seguidos"],
          ].map(([n, t]) => (
            <div key={t}>
              <div style={{ fontWeight: 700, fontSize: 40 }}>{n}</div>
              {t}
            </div>
          ))}
        </div>
      </div>
      <div style={{ fontSize: 30, lineHeight: 1.4 }}>
        <div style={{ fontWeight: 700 }}>MODO YA · Delivery Malargüe</div>
        <div>🛵 Delivery y mandados en Malargüe</div>
        <div>🍕 Los locales de acá, en una app</div>
        <div>📍 Seguí tu pedido en vivo</div>
        <div>👇 Descargá la app</div>
        <div style={{ color: "#E0F1FF", fontWeight: 600 }}>modoya.app</div>
      </div>
      <div style={{ display: "flex", gap: 14 }}>
        {["Seguir", "Mensaje"].map((b, i) => (
          <div key={b} style={{ flex: 1, padding: "18px 0", borderRadius: 14, background: i === 0 ? "#0095F6" : "#262626", textAlign: "center", fontWeight: 700, fontSize: 28 }}>
            {b}
          </div>
        ))}
      </div>
      <div style={{ display: "flex", gap: 34 }}>
        {DESTACADAS.map((d) => (
          <div key={d.id} style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 10, fontSize: 24 }}>
            <div style={{ width: 130, height: 130, borderRadius: "50%", overflow: "hidden", border: "3px solid #333" }}>
              <div style={{ width: 1080, height: 1080, transform: `scale(${130 / 1080})`, transformOrigin: "top left" }}>
                <Destacada icono={d.icono} texto={d.texto} />
              </div>
            </div>
            {d.texto.charAt(0) + d.texto.slice(1).toLowerCase()}
          </div>
        ))}
      </div>
      <div style={{ display: "flex", justifyContent: "space-around", borderTop: "1px solid #262626", paddingTop: 20, fontSize: 34 }}>
        <span>▦</span>
        <span style={{ opacity: 0.5 }}>▶</span>
        <span style={{ opacity: 0.5 }}>☺</span>
      </div>
    </div>
    <div style={{ position: "absolute", top: 960, left: 0, right: 0, display: "grid", gridTemplateColumns: "repeat(3, 358px)", gap: 3 }}>{GRILLA()}</div>
  </AbsoluteFill>
);
