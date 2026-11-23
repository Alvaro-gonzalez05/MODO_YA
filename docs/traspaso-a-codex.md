# Traspaso: cómo seguir con MODO YA

Este documento está escrito para que **otro agente** (Codex u otro) retome el
trabajo sin tener que reconstruir el contexto. Todo lo que dice acá está
**verificado contra la consola de Google Play y contra el repositorio**, no
escrito de memoria. Fecha del relevamiento: **23 de noviembre de 2026**.

Lo primero: leé el `CLAUDE.md` de la raíz. Tiene las convenciones del proyecto
y las trampas del entorno Windows. Lo que sigue no las repite.

---

## El objetivo, en una línea

Que **MODO YA** y **MODO YA Rider** queden publicadas en Google Play. Después,
en la App Store. La clienta (Carolina) ya tiene las apps instaladas por APK y
funcionando; lo que falta es la publicación en tiendas.

**El cuello de botella es el reloj**, no el trabajo: Google exige una prueba
cerrada con **12 testers durante 14 días corridos** antes de habilitar
producción (es cuenta personal creada después del 13/11/2023). Los 14 días no
arrancan hasta que las versiones estén **enviadas a revisión**. Por eso la
prioridad absoluta es cerrar lo que falta para enviarlas, aunque la ficha quede
mejorable.

---

## Dónde está todo

| | |
| --- | --- |
| Cuenta de Google | `modoya.codea@gmail.com` (en el navegador es el perfil `u/6`) |
| Cuenta de desarrollador | ID `8410469304454885859`, **personal**, a nombre de Cristina Carolina Gamallo |
| MODO YA | app ID `4973633228686593745`, paquete `com.modoya.app` |
| MODO YA Rider | app ID `4974474361366417184`, paquete `com.modoya.modo_ya_repartidor` |
| Canal Alpha de MODO YA | track ID `4700628089381846257` |
| Canal Alpha del Rider | track ID `4699085549469897826` |
| Instaladores y `.aab` | `C:\Users\ULTRABYTES\Desktop\MODO YA - para Carolina` |
| Textos de la ficha ya redactados | `docs/ficha-de-play.md` |
| Pasos de las dos tiendas | `docs/publicar-en-las-tiendas.md` |

Una URL de la consola se arma así:
`https://play.google.com/console/u/6/developers/8410469304454885859/app/<APP_ID>/...`

---

## Estado real, verificado hoy

### Lo que YA está hecho

**La cuenta de desarrollador está completa.** Identidad verificada, teléfonos
verificados, estado de operador declarado. No queda nada pendiente ahí.

**Las dos apps existen**, creadas como aplicación (no juego), **sin coste**
(irreversible una vez publicada) e idioma `es-419`.

**Los dos canales de prueba cerrada (Alpha) están configurados**, cada uno con:

- **Testers**: lista `Testers MODO YA`, **14 correos**, compartida entre las dos
  apps (una lista de la cuenta sirve para todas).
- **País**: Argentina.
- **Un `.aab` de la versión 1.19.0 subido y en estado "Versión en borrador"**
  (versionCode `11900`), con nombre de versión y notas en español ya cargados.

Las dos muestran **"Completadas: 3 de 4"**. Falta solo *Revisa y confirma* +
*Envía la versión a Google*.

**En MODO YA (solo en esa, NO en el Rider) ya están declarados:**

- Política de privacidad → `https://modoya.app/privacidad`
- Funciones financieras → **ninguna**
- Declaración de salud → **ninguna**

Esas dos declaraciones son correctas y están verificadas contra la lista
oficial de Google: una app de delivery que cobra comida y envíos con un
procesador externo **no** entra en los rubros que obligan a cuenta de
organización (financiero, salud, VPN, gobierno).

**El sitio público está terminado**: `modoya.app` con `/privacidad`,
`/terminos`, `/eliminar-cuenta` y `/descargar`, todas con los datos reales de
la titular, sin marcas de `[COMPLETAR]`. Se despliega solo al pushear a `main`
(Vercel, carpeta `landing/`).

### Lo que FALTA

Lo que bloquea el envío es el **contenido de la app** y la **ficha**. Son
formularios, salvo las imágenes.

**Para las dos apps:**

1. **Ficha de Play Store** — descripción breve, descripción completa, categoría.
   **Los textos ya están escritos y listos para pegar en `docs/ficha-de-play.md`.**
   Pero esa pantalla **no se guarda solo con texto**: exige también las
   imágenes del punto 2.
2. **Imágenes** (es lo único que no existe todavía):
   - Ícono 512×512 PNG sin transparencia
   - Gráfico destacado 1024×500
   - Mínimo 2 capturas de teléfono (entre 320 y 3840 px de lado)
3. **Clasificación del contenido** (cuestionario; sale apta para todo público)
4. **Público objetivo**: **18 años o más** en las dos
5. **Seguridad de los datos** — **la tabla entera ya está redactada en
   `docs/ficha-de-play.md`** y alineada con `modoya.app/privacidad`. Google
   compara las dos cosas: si no coinciden, rechaza.
6. **Datos de inicio de sesión para el revisor**: hay que darle a Google una
   cuenta de prueba (cliente) y aclarar que MODO YA funciona solo en Malargüe.

**Solo en el Rider, además:**

7. Política de privacidad, funciones financieras y declaración de salud (las
   mismas respuestas que en MODO YA; en el Rider todavía no están cargadas).
8. **Declaración de ubicación en segundo plano**, con un **video de 30
   segundos**. Detalle completo en `docs/ficha-de-play.md`.

---

## Sobre el video del rider: no se puede generar

El video tiene que ser una **grabación de pantalla real** de la app mostrando,
en este orden: el aviso dentro de la app explicando para qué se usa la
ubicación, el diálogo de Android eligiendo **"Permitir todo el tiempo"**, y la
notificación fija **"MODO YA Rider: conectado"** con la app en segundo plano.

El revisor de Google compara ese video con la app instalada. **Una animación o
algo generado es motivo de rechazo y de sanción a la cuenta.** Lo tiene que
grabar una persona con el APK del rider en un celular Android, en una sola
toma, sin edición.

La buena noticia: **el aviso previo que Google exige ya está implementado**
(`_avisoDeUbicacion()` en `apps/repartidor/lib/features/inicio_page.dart`). No
hay que programar nada, solo grabar.

Tampoco sirve el servidor local para esto: `tools/dev.mjs` compila la versión
**web**, y la notificación vive en el servicio en primer plano de Android
(`ForegroundNotificationConfig` en
`apps/repartidor/lib/features/ubicacion.dart`). En el navegador no existe.

---

## Hay código sin publicar

Los `.aab` subidos son de la **1.19.0**. Después de ese tag entraron dos
commits que **no están en lo subido**:

- `cd61752` — los avisos del pedido llegan con la app cerrada, y en la compu la
  X minimiza para que sigan sonando.
- `6bdfeeb` — las instrucciones del proyecto cuentan las migraciones hasta la
  0080 (o sea: **hay una migración nueva**; verificar que esté aplicada en la
  base antes de publicar nada).

**Decisión sugerida, no obligatoria:** enviar primero la 1.19.0 tal como está
para que arranquen los 14 días, y sacar la 1.20.0 después. La prueba cerrada
admite versiones nuevas en cualquier momento **sin reiniciar el conteo**. Si en
cambio se corta una versión nueva antes de enviar, el reloj empieza más tarde.

Para sacar una versión: se etiqueta y se pushea el tag, GitHub Actions compila.
El mensaje del tag es el changelog que ve el usuario. `versionCode` =
`mayor*10000 + menor*100 + parche`.

---

## Trampas del entorno que ya costaron horas

Todas verificadas en esta máquina. Están también en el `CLAUDE.md`, pero estas
son las que más tiempo hicieron perder:

1. **Android no compila localmente.** Gradle muere con `Unable to establish
   loopback connection`. Java 17 en Windows usa sockets de dominio Unix para su
   pipe interno y acá `connect0` devuelve "Invalid argument". Además el `java`
   del PATH es un **JRE 1.8 de 32 bits roto**; el bueno está en `D:\dev\jdk17`,
   que es a donde apunta `JAVA_HOME`. **Todo lo de Android se verifica en
   GitHub Actions.**
2. **`tools/dev.mjs` se cuelga y deja `main.dart.js` en 0 bytes.** La app
   entonces no carga y no hay error claro. Si pasa: compilar a mano con
   `flutter build web --release --dart-define-from-file=../../env/dev.json`
   desde `apps/modo_ya`, y servir con
   `node tools/servir.mjs apps/modo_ya/build/web 5075`. **El puerto 5061 no
   sirve**: Chrome lo bloquea con `ERR_UNSAFE_PORT`.
3. **Flutter web dibuja en un canvas**: no hay árbol de accesibilidad, los
   selectores no encuentran nada. Se hace clic por coordenadas. Hay una
   herramienta para eso en `tools/capturas/capturar.mjs`.
4. **Los campos de un formulario Flutter conservan el texto anterior.** Si se
   reescribe sin seleccionar todo primero, el texto se concatena y la clave
   queda mal sin que se note.
5. **El MCP de Supabase se cae seguido.** Alternativa que siempre funciona:
   `powershell -NoProfile -Command "& './supabase/scripts/sql.ps1' -Archivo 'x.sql'"`.
   Corre como `postgres` y **saltea el RLS**.
6. **Crear un usuario insertando en `auth.users` rompe el login** con
   `"Database error querying schema"`. GoTrue espera **cadena vacía, no NULL**,
   en `confirmation_token`, `recovery_token`, `email_change_token_new`,
   `email_change_token_current`, `email_change`, `phone_change`,
   `phone_change_token` y `reauthentication_token`.
7. **Un alta con un email no entregable devuelve 500 y Supabase borra el
   usuario**, así que no queda rastro. Para probar el registro hay que usar una
   dirección que reciba correo de verdad.
8. **El `grep` común no encuentra textos dentro de un APK**: el manifiesto es
   binario y guarda los textos en UTF-16. Hay que buscar también en
   `utf-16-le`, y **hacer siempre una prueba de control** con un permiso que se
   sepa que está. Un falso negativo acá hace reportar un problema inexistente.

---

## La base de datos

Es **producción, con datos reales de la clienta**: hoy hay **2 comercios y 4
productos que cargó Carolina**, y 4 usuarios. **No borrar ni modificar nada que
no se haya creado uno mismo.** Si se crean datos de prueba, conviene usar
identificadores reconocibles (se venía usando el prefijo `0de0de00-…` y correos
`zz-prueba-…`) y borrarlos al terminar.

**El cobro con tarjeta real está activo.** Las credenciales de Mercado Pago
viven en secretos de Supabase y **no se pueden leer**. Nunca pedir ni aceptar
una credencial pegada en el chat.

---

## Lo que queda abierto del producto (no bloquea la tienda)

De una auditoría previa, sin resolver:

- Un cobro puede quedar invisible si se pierde la respuesta de Mercado Pago.
- Una devolución puede salir de la cola en silencio después de 24 h.
- No hay pantalla para ver ninguna de las dos cosas.
- El local puede evitar la penalidad aceptando y cancelando después.
- Hay una condición de carrera en `cancelar_envio`.
- El aviso de error flotante de la app aparece arriba de todo y se va a los
  3,6 segundos: en la versión de escritorio es fácil perdérselo, y hace que una
  pantalla parezca que "no hace nada". Ya se arregló en el registro; en el
  resto de la app sigue igual.

---

## Orden sugerido para seguir

1. **Cargar en el Rider** la política de privacidad, funciones financieras y
   declaración de salud (mismas respuestas que MODO YA).
2. **Sacar las capturas** de las dos apps con la app corriendo y datos reales,
   y **diseñar** el ícono 512×512 y el gráfico destacado 1024×500.
3. **Completar las dos fichas** pegando los textos de `docs/ficha-de-play.md`.
4. **Completar** clasificación de contenido, público objetivo (18+), seguridad
   de los datos y datos de acceso para el revisor.
5. **Grabar el video** del rider (lo tiene que hacer una persona).
6. **Revisar, confirmar y enviar las dos versiones a Google.** Ahí arrancan los
   14 días.
7. Pasarle a Álvaro **los dos links de invitación** para repartir entre los 12
   testers. Importante: **los 12 tienen que aceptar cuanto antes**, porque el
   conteo exige que estén dentro durante toda la ventana; si uno entra tarde,
   el reloj se corre.
8. Recién después, iOS. No existe la carpeta `ios/` en ninguna de las dos apps;
   se crea con `flutter create --platforms=ios .`. **Ninguna dependencia
   bloquea iOS** (están las 19 verificadas) y el cobro no usa SDK de Mercado
   Pago, así que no hay que migrar nada. Hace falta la cuenta de Apple
   (USD 99/año) y compilar en macOS: se puede con GitHub Actions
   (`macos-latest`), que es gratis para repositorios públicos y este lo es.

---

## Nota sobre el control del navegador

Buena parte de lo anterior son clics en la consola de Google Play. Conviene
confirmar si el agente que retome puede manejar el navegador; si no puede, esos
pasos los tiene que hacer una persona y el agente acompañar indicando qué tocar
en cada pantalla.

Dos cosas que **no** se pueden automatizar en ningún caso:

- **Subir los `.aab`**: pesan 74 MB y 69 MB. (Ya están subidos los de la
  1.19.0; esto aplica a versiones futuras.)
- **El video del rider**, por lo explicado más arriba.
