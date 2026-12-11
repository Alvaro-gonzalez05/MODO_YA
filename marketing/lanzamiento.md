# Lanzamiento — "se viene" (antes de que la app salga)

La app todavía no salió. Hacia afuera **solo se dice "próximamente" o "muy
pronto"**: nada de fechas, "ya disponible" ni que está en revisión en las
tiendas (pedido de Carolina). El post
`Post-Lanzamiento` ("LLEGÓ · Descargá la app") es para el día que salga, **no**
para esta etapa.

Todo está en el Remotion Studio, carpeta **Lanzamiento** (`npm run dev` en
`marketing/videos`). Se renderiza con:

```
node scripts/render.mjs <ids…>
```

Cada pieza va a `D:\modoya-videos\lanzamiento\dia-11`, `dia-12`, `dia-13` o
`mas-reels`.

## Los reels

| Id | Duración | De qué va | Cuándo |
| --- | --- | --- | --- |
| `Lanz11-Reel-Se-Viene` | 14 s | Arranca con una notificación de MODO YA y "no digas que no te avisamos"; después "algo se viene" y tres pistas (moto, locales de acá, el celu de espaldas) | Día 11 |
| `Lanz11-Reel-Se-Viene-Extendido` | 22 s | El mismo teaser, más largo y con la música entera: "tres, dos, uno" en el silencio y la explosión justo en el golpe, después un corte por golpe (PEDÍ, MANDÁ, SEGUILO…) | Día 11 o cuando quieras |
| `Lanz12-Reel-Que-Es` | 14 s | Qué es, con la app real; "ya casi está" y el cartel de PRÓXIMAMENTE | Día 12 |
| `Lanz13-Reel-Que-Pedis-Primero` | 14 s | "¿Qué es lo primero que pedís?": para que comenten y activen notificaciones | Día 13 |
| `LanzMas-Reel-Por-Que-La-Creamos` | 29 s | La historia: cansados de caminar 20 cuadras y esperar sin saber, "¿y si lo hacemos nosotros?" | Cuando quieras |
| `LanzMas-Reel-Cuatro-Cosas` | 18 s | Cuenta regresiva 4→1: sin llamar, con tarjeta, moto en vivo, mandados | Cuando quieras |
| `LanzMas-Reel-Sumate-Antes` | 13 s | A locales y riders: anotate ahora y arrancás desde el primer día | Cuando quieras |

## Historias, posts y carrusel

| Día | Historias | Post |
| --- | --- | --- |
| 11 | `Lanz11-Historia-1` algo se viene · `-2` pista (sticker de **preguntas**) · `-3` muy pronto (sticker de **cuenta regresiva**) | `Lanz11-Post` |
| 12 | `Lanz12-Historia-1` qué es · `-2` ya casi (PRÓXIMAMENTE) · `-3` ¿qué pedirías primero? (sticker de **encuesta**) | `Lanz12-Carrusel` (5 láminas) |
| 13 | `Lanz13-Historia-1` locales · `-2` riders · `-3` ya casi (sticker de **link** o recordatorio) | `Lanz13-Post` |

Las historias con sticker dejan vacío el espacio de abajo para ponerlo desde
Instagram. La cuenta regresiva de Instagram tiene un botón de "recordarme":
cuando la app salga, le avisa sola a todos los que lo tocaron.

## Textos para publicar

Sugeridos, en el tono de la marca:

- **Se viene**: "Malargüe, algo se viene 👀🛵 Activá las notificaciones para enterarte primero. #Malargüe #MODOYA"
- **Se viene (corto)**: "No digas que no te avisamos 👀 Algo se viene para Malargüe. Muy pronto."
- **Se viene (extendido)**: "3… 2… 1… 💥 Algo se viene para Malargüe. Muy pronto. 🔔 Activá las notificaciones."
- **Qué es**: "El delivery de Malargüe, en una app. Ya casi está: muy pronto en tu celular. ¿Qué es lo primero que vas a pedir? 👇"
- **Qué pedís primero**: "Cuando salga MODO YA, ¿qué pedís primero? 🍕🥟🍦 Contanos acá abajo."
- **Por qué la creamos**: "Somos de acá y nos pasó mil veces: caminar 20 cuadras, llamar y que no atiendan. Por eso hicimos MODO YA. Muy pronto en tu celular 💛"
- **Cuatro cosas**: "Cuatro cosas que vas a poder hacer con MODO YA. ¿Cuál te sirve más? 👇"
- **Sumate antes**: "¿Tenés un local o una moto? Anotate ahora y arrancá desde el primer día. Es gratis: link en la bio."
