import React from "react";
import { Composition, Folder, Still } from "remotion";
import { Avatar, DESTACADAS, Destacada } from "./Instagram";
import { CARRUSELES, LaminaPost, PERFIL_ALTO, Perfil, PORTADAS, PortadaReel, POSTS } from "./Piezas";
import { REEL01_FRAMES, Reel01QuePedir } from "./reels/Reel01QuePedir";
import { REEL02_FRAMES, Reel02NoSalir } from "./reels/Reel02NoSalir";
import { REEL03_FRAMES, Reel03TenesUnLocal } from "./reels/Reel03TenesUnLocal";
import { REEL04_FRAMES, Reel04IrABuscarlo } from "./reels/Reel04IrABuscarlo";
import { REEL05_FRAMES, Reel05ElRecorrido } from "./reels/Reel05ElRecorrido";
import { REEL06_FRAMES, Reel06Antojo } from "./reels/Reel06Antojo";
import { REEL07_FRAMES, Reel07Mandados } from "./reels/Reel07Mandados";
import { REEL08_FRAMES, Reel08Postal } from "./reels/Reel08Postal";
import { REEL09_FRAMES, Reel09TresPasos } from "./reels/Reel09TresPasos";
import { REEL10_FRAMES, Reel10Riders } from "./reels/Reel10Riders";
import { REEL11_FRAMES, Reel11PorDentro } from "./reels/Reel11PorDentro";
import { REEL12_FRAMES, Reel12AgarraElCelu } from "./reels/Reel12AgarraElCelu";
import { REEL13_FRAMES, Reel13DosApps } from "./reels/Reel13DosApps";
import { REEL14_FRAMES, Reel14Conectate } from "./reels/Reel14Conectate";
import { REEL15_FRAMES, Reel15DeTuPantalla } from "./reels/Reel15DeTuPantalla";
import { REEL16_FRAMES, Reel16LaPrevia } from "./reels/Reel16LaPrevia";
import { REEL17_FRAMES, Reel17UnDiaDeMati } from "./reels/Reel17UnDiaDeMati";
import { REEL18_FRAMES, Reel18ElLocalDeRosa } from "./reels/Reel18ElLocalDeRosa";
import { REEL19_FRAMES, Reel19Calor } from "./reels/Reel19Calor";
import { LANZ11_FRAMES, Lanz11SeViene } from "./lanzamiento/Lanz11SeViene";
import { LANZ11X_FRAMES, Lanz11SeVieneExtendido } from "./lanzamiento/Lanz11SeVieneExtendido";
import { LANZ12_FRAMES, Lanz12QueEs } from "./lanzamiento/Lanz12QueEs";
import { LANZ13_FRAMES, Lanz13QuePedisPrimero } from "./lanzamiento/Lanz13QuePedisPrimero";
import { LANZ_HISTORIA_FRAMES, LanzPorQueLaCreamos } from "./lanzamiento/LanzPorQueLaCreamos";
import { LANZ_CUATRO_FRAMES, LanzCuatroCosas } from "./lanzamiento/LanzCuatroCosas";
import { LANZ_SUMATE_FRAMES, LanzSumateAntes } from "./lanzamiento/LanzSumateAntes";
import { CARRUSEL_LANZ, HistoriaLanz, HISTORIAS_LANZ, POSTS_LANZ } from "./lanzamiento/piezas";

/**
 * Los reels de MODO YA. 1080×1920 a 30 fps, que es el formato de Reels,
 * TikTok y estados de WhatsApp — el mismo archivo sirve para los tres.
 *
 * La duración de cada uno la decide la voz en off: sale de `vo/<id>/vo.json`,
 * no de un número puesto a mano. Si se cambia el guion y se regenera la voz,
 * el video se reacomoda solo.
 *
 * Las carpetas son los pilares de la estrategia (marketing/estrategia.md).
 */
const reel = { fps: 30, width: 1080, height: 1920 } as const;

/** Las piezas del lanzamiento de un día (11, 12 o 13 de diciembre): el reel, historias, post o carrusel. */
const Dia: React.FC<{ n: "11" | "12" | "13"; reels: [string, React.FC, number][] }> = ({ n, reels }) => (
  <Folder name={`Dia-${n}`}>
    {reels.map(([id, componente, frames]) => (
      <Composition key={id} id={`Lanz${n}-${id}`} component={componente} durationInFrames={frames} {...reel} />
    ))}
    {HISTORIAS_LANZ.filter((h) => h.id.startsWith(`Lanz${n}-`)).map((h) => (
      <Still key={h.id} id={h.id} component={() => <HistoriaLanz {...h} />} width={1080} height={1920} />
    ))}
    {POSTS_LANZ.filter((p) => p.id.startsWith(`Lanz${n}-`)).map((p) => (
      <Still key={p.id} id={p.id} component={() => <LaminaPost {...p.lamina} />} width={1080} height={1350} />
    ))}
    {CARRUSEL_LANZ.id.startsWith(`Lanz${n}-`)
      ? CARRUSEL_LANZ.laminas.map((l, i) => (
          <Still key={i} id={`${CARRUSEL_LANZ.id}-${i + 1}`} component={() => <LaminaPost {...l} n={String(i + 1)} total={CARRUSEL_LANZ.laminas.length} />} width={1080} height={1350} />
        ))
      : null}
  </Folder>
);

export const RemotionRoot: React.FC = () => (
  <>
    {/* Arriba de todo: es lo que se publica primero (la app todavía no salió). */}
    <Folder name="Lanzamiento">
      <Dia n="11" reels={[["Reel-Se-Viene", Lanz11SeViene, LANZ11_FRAMES], ["Reel-Se-Viene-Extendido", Lanz11SeVieneExtendido, LANZ11X_FRAMES]]} />
      <Dia n="12" reels={[["Reel-Que-Es", Lanz12QueEs, LANZ12_FRAMES]]} />
      <Dia n="13" reels={[["Reel-Que-Pedis-Primero", Lanz13QuePedisPrimero, LANZ13_FRAMES]]} />
      {/* Más reels de lanzamiento, sin día fijo: se programan aparte. */}
      <Folder name="Mas-reels">
        <Composition id="LanzMas-Reel-Por-Que-La-Creamos" component={LanzPorQueLaCreamos} durationInFrames={LANZ_HISTORIA_FRAMES} {...reel} />
        <Composition id="LanzMas-Reel-Cuatro-Cosas" component={LanzCuatroCosas} durationInFrames={LANZ_CUATRO_FRAMES} {...reel} />
        <Composition id="LanzMas-Reel-Sumate-Antes" component={LanzSumateAntes} durationInFrames={LANZ_SUMATE_FRAMES} {...reel} />
      </Folder>
    </Folder>
    <Folder name="Clientes">
      <Composition id="Reel01-Que-Pedir" component={Reel01QuePedir} durationInFrames={REEL01_FRAMES} {...reel} />
      <Composition id="Reel02-No-Salir" component={Reel02NoSalir} durationInFrames={REEL02_FRAMES} {...reel} />
      <Composition id="Reel06-Antojo" component={Reel06Antojo} durationInFrames={REEL06_FRAMES} {...reel} />
      <Composition id="Reel09-Tres-Pasos" component={Reel09TresPasos} durationInFrames={REEL09_FRAMES} {...reel} />
    </Folder>
    <Folder name="Verano">
      <Composition id="Reel19-Calor" component={Reel19Calor} durationInFrames={REEL19_FRAMES} {...reel} />
    </Folder>
    <Folder name="Historias">
      <Composition id="Reel04-Ir-A-Buscarlo" component={Reel04IrABuscarlo} durationInFrames={REEL04_FRAMES} {...reel} />
      <Composition id="Reel07-Mandados" component={Reel07Mandados} durationInFrames={REEL07_FRAMES} {...reel} />
    </Folder>
    <Folder name="Mapa-y-Malargue">
      <Composition id="Reel05-El-Recorrido" component={Reel05ElRecorrido} durationInFrames={REEL05_FRAMES} {...reel} />
      <Composition id="Reel08-Postal" component={Reel08Postal} durationInFrames={REEL08_FRAMES} {...reel} />
    </Folder>
    <Folder name="App-real">
      <Composition id="Reel11-Por-Dentro" component={Reel11PorDentro} durationInFrames={REEL11_FRAMES} {...reel} />
      <Composition id="Reel12-Agarra-El-Celu" component={Reel12AgarraElCelu} durationInFrames={REEL12_FRAMES} {...reel} />
      <Composition id="Reel13-Dos-Apps" component={Reel13DosApps} durationInFrames={REEL13_FRAMES} {...reel} />
      <Composition id="Reel14-Conectate" component={Reel14Conectate} durationInFrames={REEL14_FRAMES} {...reel} />
      <Composition id="Reel15-De-Tu-Pantalla" component={Reel15DeTuPantalla} durationInFrames={REEL15_FRAMES} {...reel} />
    </Folder>
    <Folder name="Historias-largas">
      <Composition id="Reel16-La-Previa" component={Reel16LaPrevia} durationInFrames={REEL16_FRAMES} {...reel} />
      <Composition id="Reel17-Un-Dia-De-Mati" component={Reel17UnDiaDeMati} durationInFrames={REEL17_FRAMES} {...reel} />
      <Composition id="Reel18-El-Local-De-Rosa" component={Reel18ElLocalDeRosa} durationInFrames={REEL18_FRAMES} {...reel} />
    </Folder>
    <Folder name="Instagram">
      <Still id="Perfil-Foto" component={Avatar} width={1080} height={1080} />
      {DESTACADAS.map((d) => (
        <Still key={d.id} id={d.id} component={() => <Destacada icono={d.icono} texto={d.texto} />} width={1080} height={1080} />
      ))}
    </Folder>
    <Folder name="Perfil-Preview">
      <Still id="Perfil-Preview" component={Perfil} width={1080} height={PERFIL_ALTO} />
    </Folder>
    <Folder name="Portadas">
      {PORTADAS.map((p) => (
        <Still key={p.id} id={`Portada-${p.id}`} component={() => <PortadaReel {...p} />} width={1080} height={1920} />
      ))}
    </Folder>
    <Folder name="Posts">
      {POSTS.map((p) => (
        <Still key={p.id} id={p.id} component={p.componente ?? (() => <LaminaPost {...p.lamina!} />)} width={1080} height={1350} />
      ))}
    </Folder>
    <Folder name="Carruseles">
      {CARRUSELES.flatMap((c) =>
        c.laminas.map((l, i) => (
          <Still key={`${c.id}-${i + 1}`} id={`${c.id}-${i + 1}`} component={() => <LaminaPost {...l} n={String(i + 1)} total={c.laminas.length} />} width={1080} height={1350} />
        )),
      )}
    </Folder>
    <Folder name="Comercios-y-Riders">
      <Composition id="Reel03-Tenes-Un-Local" component={Reel03TenesUnLocal} durationInFrames={REEL03_FRAMES} {...reel} />
      <Composition id="Reel10-Riders" component={Reel10Riders} durationInFrames={REEL10_FRAMES} {...reel} />
    </Folder>
  </>
);
