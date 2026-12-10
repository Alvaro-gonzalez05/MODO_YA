# MODO YA en Instagram: estrategia de contenido

Cómo vamos a presentar MODO YA en redes, qué publicamos, en qué orden y cómo se
hacen las piezas. Los videos se arman con código en [`videos/`](videos/README.md)
(Remotion): se previsualizan en el Studio antes de renderizar.

## Objetivo

1. **Que Malargüe sepa que existe** un delivery local de verdad, con app.
2. **Descargas y primeros pedidos.** Todo termina en "Descargá la app".
3. **Sumar locales y riders.** Sin locales no hay qué pedir, sin riders no llega.

## A quién le hablamos

| Público | Qué le duele hoy | Qué le decimos |
| --- | --- | --- |
| Vecinos de Malargüe (18–45) | Frío, distancias, "no sé qué pedir", llamar y que no atiendan, ir a buscarlo | Pedís desde la cama, pagás con tarjeta, lo seguís en vivo |
| Locales gastronómicos | Pedidos por WhatsApp y teléfono, reparto improvisado, cobrar en la puerta | Te entra cobrado, aceptás y cocinás; pedís un rider |
| Gente con moto | Ganar una plata extra con horario propio | Repartí en tus horarios por todo Malargüe |

## Voz de la marca

- **Castellano rioplatense con voseo**, como habla la gente de acá. "Pedí", "mirá", "sumate".
- **De Malargüe, no de Buenos Aires ni de una cadena.** Nombramos el frío, las cuadras, los lugares.
- Corto, directo, con humor liviano. Nunca gritado.
- **"Malargüe" se dice bien: ma-LAR-güe.** Las voces de IA lo pronuncian mal si no se las guía: el pipeline de voz se lo manda escrito "Malárgüe" (ver `videos/vo/_voz.json`) y los subtítulos lo muestran bien.

## Identidad visual

- **Negro y amarillo, nada más** (`#0A0A0A` y `#F5C518`). Blanco para texto.
- **Titulares en Archivo itálica ancha**, texto en Outfit. Las mismas de la app y la landing.
- **El mapa y la moto son la firma.** El mapa es el de Malargüe de verdad (OpenStreetMap) y el marcador es el pin del logo con el rider. Aparece en casi todo.
- **Siempre se termina con el logo** cayendo y rebotando, la frase de la pieza y "Descargá la app".
- **Celulares con la app** para mostrar cómo se usa.
- Comida sobre negro (fotos generadas para eso) y paisajes reales de Malargüe con licencia libre.

## Pilares de contenido

Cada pieza cae en uno. La mezcla semanal apunta a 40 / 25 / 20 / 15.

| Pilar | % | Para qué | Reels hechos |
| --- | --- | --- | --- |
| **Antojo y producto** | 40% | Frenar el pulgar y mostrar la app | 01 Qué pedir · 02 No salir · 06 Antojo · 09 Tres pasos · 11 Por dentro · 12 Agarrá el celu · 13 Dos apps · 15 De tu pantalla |
| **Historias de Malargüe** | 25% | Que se identifiquen: "me pasó" | 04 Ir a buscarlo · 07 Mandados |
| **Mapa y orgullo local** | 20% | Marca: somos de acá, lo ves en vivo | 05 El recorrido · 08 Postal |
| **Comercios y riders** | 15% | Sumar oferta y repartidores | 03 Tenés un local · 10 Riders · 14 Conectate |

## El perfil

- **Usuario:** `@modoya.malargue` (o `@modoya.app` si está libre; que coincida con la web).
- **Nombre:** `MODO YA · Delivery Malargüe` — el nombre se indexa en la búsqueda de Instagram.
- **Foto:** el pin con la moto sobre negro (`videos/public/marca/pin-moto.png`, centrado; el texto no se lee en 110 px).
- **Bio:**
  ```
  🛵 Delivery y mandados en Malargüe
  🍕 Los locales de acá, en una app
  📍 Seguí tu pedido en vivo
  👇 Descargá la app
  ```
- **Link:** la landing (`modoya.app`), que manda a la tienda.
- **Destacadas:** Cómo pedir (Reel 09) · Locales · Mandados · Riders · Comercios. Tapas negras con un ícono amarillo.

## La primera grilla

Instagram muestra el perfil en 3 columnas: las 9 primeras piezas tienen que
explicar la marca solas. Se publican en este orden (la primera queda abajo a la
derecha):

| # | Pieza | Por qué en ese lugar |
| --- | --- | --- |
| 1 | Reel 09 · Tres pasos | Cómo funciona. Se fija arriba del perfil. |
| 2 | Reel 05 · El recorrido | La firma visual: el mapa y la moto. |
| 3 | Reel 08 · Postal | "Somos de acá". |
| 4 | Reel 02 · No salir | El invierno: el argumento más fuerte en Malargüe. |
| 5 | Reel 03 · Tenés un local | Primero amarillo de la grilla: se distingue. |
| 6 | Reel 06 · Antojo | El más rápido, para compartir. |
| 7 | Reel 04 · Ir a buscarlo | La historia. |
| 8 | Reel 07 · Mandados | No es solo comida. |
| 9 | Reel 01 · Qué pedir | Cierre de la tanda, el más "meme". |

Después, Reel 10 (riders) cuando se abra la convocatoria.

### Las historias largas

Los reels 16 a 18 duran 45–50 s y cuentan una historia con personajes (la
previa del partido, un rider, una rotisería). Retienen menos al principio que
los cortos, pero se guardan y se comparten más: probarlos uno por semana y
comparar las reproducciones completas contra los de 15–20 s antes de hacer más.

### La segunda tanda: la app real

Los reels 11 a 15 muestran **pantallas reales de la app** (las capturas de la
ficha de Play) en un celular 3D que gira, en una mano que lo agarra y con un
dedo que toca. Son los que responden "¿y cómo es la app?": conviene
intercalarlos con los de la primera tanda, uno por semana, y fijar el **11 (Por
dentro)** junto al 09 en el perfil. El **14 (Conectate)** va con el 10 cuando
se busquen riders.

Para tener más pantallas (catálogo de un local, carrito, seguimiento con el
mapa), hace falta capturarlas con la app abierta y una cuenta de demostración:
se ponen en `videos/public/app/` y se usan igual. En las capturas de la cuenta
de prueba, el nombre "Revisor" se tapa con "Hola, Juli" (`PARCHES_INICIO`).

## Frecuencia

- **3 reels por semana** (martes, jueves, sábado) a las **20:30**, que es cuando se decide qué cenar.
- **Historias todos los días:** encuestas ("¿pizza o empanadas?"), locales nuevos, el rider del día, el clima ("hoy hace 2°: pedí").
- **Viernes y sábado** se repite el reel de antojo en historias a las 21.
- Los mismos videos van a **TikTok** y a **estados de WhatsApp** (1080×1920, mismo archivo).

## Cómo se escribe cada posteo

- **Primera línea = gancho** (se corta a los 125 caracteres).
- Un emoji por línea como mucho. Cierre con llamada a la acción.
- Hashtags: pocos y locales. `#Malargüe #MalargüeMendoza #DeliveryMalargüe #Mendoza #ComidaMalargüe`
- Si el reel usa una foto con licencia CC BY / BY-SA, **su crédito va en la descripción** (`videos/public/fotos/CREDITOS.md`). Los reels con mapa llevan "Mapa © OpenStreetMap" en pantalla.

Textos listos para los primeros:

> **Reel 02 · No salir** — Afuera hace 5°. Vos, en la cama. 🛏️
> Pedí, pagá con tarjeta y seguí la moto en vivo hasta tu puerta.
> Descargá MODO YA 👉 link en la bio
> #Malargüe #DeliveryMalargüe

> **Reel 04 · Ir a buscarlo** — 20 cuadras de ida, 20 de vuelta, y la pizza fría. 🥶
> La próxima, que el viaje lo haga la moto.
> MODO YA, delivery de Malargüe 👉 link en la bio

> **Reel 06 · Antojo** — ¿Pizza, empanadas, lomo o helado? Mandáselo a quien te tiene que invitar hoy. 👀
> Todo Malargüe en una app 👉 link en la bio

> **Reel 03 · Tenés un local** — ¿Tenés un local en Malargüe? Los pedidos te entran ya cobrados y el reparto lo hace MODO YA. Anotarte es gratis 👉 link en la bio

## Qué medimos

| Métrica | Qué dice | Meta del primer mes |
| --- | --- | --- |
| Retención a 3 s | Si el gancho funciona | > 60% |
| Reproducciones completas | Si el ritmo engancha | > 25% |
| Compartidos y guardados | Si vale la pena | lo que más pesa para el algoritmo |
| Clicks al link | Si convierte | — |
| Descargas desde Instagram | El objetivo | medir con un link con `?utm_source=instagram` |

Cada dos semanas: los dos reels que mejor retuvieron se rehacen con otro gancho
(misma estructura, otra primera frase). Los que no llegan a 40% de retención a
los 3 s no se repiten.

## Reglas de producción

- **Gancho en el cuadro 0.** El título entra sin esperar.
- **Rápido:** 15 a 22 segundos, un corte cada 2–3 segundos, golpe de cámara en cada corte, rayas de velocidad.
- **Se entiende sin sonido.** Todo el mensaje está en pantalla y hay subtítulos.
- **Zona segura de Reels:** nada importante en los 230 px de arriba ni en los 430 de abajo.
- **Una sola voz para toda la marca** (Puck, Gemini TTS, un solo modelo fijo, una sola toma por video). Si cambia el modelo, cambia la voz: por eso el pipeline no tiene plan B.
- **Música propia** (generada con Lyria y sintetizada): nada con derechos.
- **Fotos:** nunca de Google ni de Pinterest (tienen dueño y no se pueden usar para publicidad). Solo bancos con licencia libre, generadas con IA, o propias. Las mejores van a ser **fotos reales de los locales y riders de Malargüe**: conviene pedírselas a Carolina y a los comercios.

## Ideas para la próxima tanda

- **"El rider del mes"**: presentación de un rider real (con su permiso), su moto, su recorrido favorito.
- **"Local nuevo en MODO YA"**: plantilla fija para cada local que se suma (foto, plato estrella, mapa con su ubicación).
- **"Malargüe en números"**: cuántos pedidos, cuántas cuadras recorridas, cuántos locales. Cuando haya datos.
- **Clima en vivo**: versión del Reel 02 para los días de nevada.
- **Encuesta de antojos** del fin de semana, en historias.
- **Fechas**: Día del Amigo, mundial/partidos, fiestas de Malargüe (Fiesta Nacional del Chivo en enero).
