# MODO YA · reels (Remotion)

Los videos verticales de marketing de **MODO YA**, hechos con código en
[Remotion](https://www.remotion.dev). Qué se publica, en qué orden y por qué:
[`../estrategia.md`](../estrategia.md). Qué ideas ya se usaron y cuáles
quedan, para no repetir: [`../contenido-hecho.md`](../contenido-hecho.md).

| Reel | Pilar | Idea |
|---|---|---|
| `Reel01-Que-Pedir` | Antojo | "No sabés qué pedir": los platos cambian solos, el grupo de WhatsApp, la app. |
| `Reel02-No-Salir` | Antojo | Cinco grados afuera, vos en la cama, la moto en el mapa real. |
| `Reel03-Tenes-Un-Local` | Comercios | Los pedidos te entran cobrados y pedís rider. Arranca amarillo. |
| `Reel04-Ir-A-Buscarlo` | Historia | Veinte cuadras a pie con frío, la pizza fría, "rebobiná", y la moto. |
| `Reel05-El-Recorrido` | Mapa | Motion puro: la ciudad entera y la cámara que sigue a la moto. |
| `Reel06-Antojo` | Antojo | El más rápido: un plato por golpe. |
| `Reel07-Mandados` | Historia | Cadetería: la moto con varias paradas. |
| `Reel08-Postal` | Malargüe | Payún, Pincheira, Llancanelo, gauchos… y le faltaba delivery. |
| `Reel09-Tres-Pasos` | Producto | Tutorial: elegís, pagás, lo seguís. |
| `Reel10-Riders` | Riders | ¿Tenés moto? Termina con el logo de MODO YA Riders. |
| `Reel11-Por-Dentro` | App real | Celular 3D: entra de espaldas, gira, y las partes de la pantalla real salen flotando. |
| `Reel12-Agarra-El-Celu` | App real | Una mano agarra el celular, un dedo toca "mandado", los campos se llenan, sale el rider. |
| `Reel13-Dos-Apps` | App real | Carrusel 3D de tres celulares: pedir, mandar, la app del rider. |
| `Reel14-Conectate` | Riders | La app del rider: conectarse, aceptar un viaje, papeles al día. |
| `Reel16-La-Previa` | Historia larga | ~50 s. Seis amigos, partido en media hora, heladera vacía: piden, siguen la moto, llega justo. |
| `Reel17-Un-Dia-De-Mati` | Historia larga | ~45 s. La jornada de un rider: se conecta, un pedido, un mandado, papeles al día. |
| `Reel18-El-Local-De-Rosa` | Historia larga | ~45 s. Una rotisería: el viernes de antes (WhatsApp, papelitos) y el de ahora. |
| `Reel15-De-Tu-Pantalla` | App real | Un solo zoom hacia atrás: pantalla → mano → casa en el mapa → Malargüe. |
| `Reel19-Calor` | Verano | 34° al mediodía, "¿salir? ni loco", busca "helado" en la app real y el rider lo deja en la puerta. |

Todos terminan igual: el logo oficial cae y rebota, la frase y "Descargá la app".

## Uso

```console
npm run dev       # Remotion Studio en el navegador: ver y retocar antes de renderizar
npm run render    # todo (reels, portadas, posts, carruseles, perfil) → D:\modoya-videos
node scripts/render.mjs Reel02-No-Salir   # uno solo
```

`node_modules` está enlazado (junction) a la instalación de
`Documents/UcoBot/motion-graphics/modo-ya`: el C: de esta máquina no tiene lugar
para otra copia. En otra compu, `npm install` y listo.

Todo sale a `D:\modoya-videos` (o a `MODOYA_VIDEOS_OUT`), no al repo: pesa, y
se sube a Instagram desde ahí. Queda ordenado en `reels/`, `portadas/` (la
portada de cada reel, para elegirla al subirlo), `posts/`, `carruseles/` y
`perfil/` (foto, destacadas y `Perfil-Preview.png`, la maqueta del perfil
armado). `render.log` dice qué salió bien y qué no. El render normaliza el audio
a **-14 LUFS**, que es lo que piden Instagram y TikTok.

```
src/
  kit/
    tokens.ts     paleta, tipografías, zona segura de Reels
    escena.tsx    <Escena>, <Ruta>, <Velocidad>, <Golpe>
    tipo.tsx      <Titular> cinético, <Pastilla>, <Bajada>, <Boton>
    ui.tsx        <Celular>, <Local>, <Paso>, <Codigo>, <Renglon>
    mapa.tsx      <MapaMalargue> (calles reales + la moto), <Eta>
    celular3d.tsx <Celular3D> que gira, <Mano>, <Dedo>, <Pantalla> con toques y parches
    foto.tsx      <Foto> con movimiento, <Plato>, <Ruleta>
    ritmo.tsx     <Punch>, <Lineas>, <Palabrazo>, <Contador>, <Barrido>, <Nieve>
    mensajes.tsx  <Burbuja> de chat, <Aviso>, <Reloj>
    cierre.tsx    el cierre de marca con el logo
    voz.tsx       tiempos de la voz y subtítulos
  mapa/malargue.json   calles y recorridos (scripts/mapa_osm.mjs)
  reels/               Reel01…Reel10
public/
  marca/   logo, logo de riders, pin con la moto
  app/     capturas reales de la app (ficha de Play, 432×768)
  ia/      comida, escenas de Malargüe y la mano con el celular, generadas con IA
  fotos/   paisajes con licencia libre (CREDITOS.md)
  music/   pistas propias (Lyria y sintetizadas)
  sfx/     efectos (Kenney CC0 + sintetizados)
  vo/      voz en off y tiempos por palabra
vo/        guiones (uno por reel) y _voz.json, la voz común
scripts/   voz, render, mapa, fotos, imágenes y música
```

## La voz en off

Gemini TTS, castellano rioplatense con voseo. **Una sola voz para todos los
reels**: `vo/_voz.json` fija la voz (`Puck`), el modelo y la dirección de
actuación, y cada guion solo trae sus frases. Todo el guion sale en **una sola
toma** y después se corta por escena: generar frase por frase hacía que la voz
cambiara de una oración a otra.

```console
D:\cache\venv-whisper\Scripts\python.exe scripts\vo_build.py vo\r02-no-salir.json
```

Eso escribe `public/vo/r02/vo.wav` y `vo.json` (tiempos de cada palabra). **La
duración de cada reel la decide la voz**: `V.at("seguis", "seguís")` devuelve el
fotograma exacto en que se dice esa palabra. Si se cambia el guion, el video se
reacomoda solo.

- Una palabra entre asteriscos se resalta en amarillo en los subtítulos.
- `"pronunciar"` en `_voz.json` cambia cómo se le escribe una palabra al TTS sin
  cambiar los subtítulos. Así "Malargüe" se dice ma-LAR-güe.
- La clave de Gemini va en `marketing/videos/.env` (`GEMINI_DEMO_API_KEY`,
  ignorado por git). Cuando el plan gratis se agota (429), se pide **el mismo
  modelo con la misma voz** por OpenRouter (`OPENROUTER_API_KEY`): no cambia
  cómo suena.

## Imágenes, música y mapa

```console
node scripts/imagenes_ia.mjs [nombre]   # comida y escenas (OpenRouter → Gemini)
node scripts/musica_ia.mjs [nombre]     # música instrumental (OpenRouter → Lyria)
node scripts/fotos.mjs                  # paisajes con licencia libre (Openverse)
node scripts/mapa_osm.mjs <osm.xml>     # calles de Malargüe (OpenStreetMap)
```

Las dos primeras usan `OPENROUTER_API_KEY` del mismo `.env`. La mano con el
celular sale con la pantalla en verde: `scripts/mano.py` la recorta y anota
dónde quedó la pantalla (`src/mapa/mano.json`), y ahí adentro va la captura real. Los prompts de las
escenas describen Malargüe (calles anchas, acequias, álamos, casas bajas): sin
eso la IA dibuja Cusco o un suburbio de Estados Unidos.

## Criterios

- **Gancho en el cuadro 0**, y **rápido**: 15–22 s, un corte cada 2–3 s, golpe de cámara en cada corte.
- **Se entiende sin sonido.** El mensaje está en pantalla, además de los subtítulos.
- **Zona segura de Reels.** Nada importante en los 230 px de arriba ni en los 430 de abajo (`SEGURO`).
- **Cada movimiento suena.** La música va baja, debajo de la voz.
- **Todos terminan igual**, con el logo.
- Animaciones solo con `useCurrentFrame()` / `spring()` / `interpolate()`: las de CSS el render no las ve.

---

Remotion es gratis para equipos de hasta 3 personas; con más hace falta la
licencia de empresa.
