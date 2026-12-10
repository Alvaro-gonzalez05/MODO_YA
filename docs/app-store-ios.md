# Publicación iOS — MODO YA y MODO YA Rider

Estado verificado en el repositorio el 27/11/2026. Complementa
`docs/publicar-en-las-tiendas.md`, cuyo estado de la web y de las carpetas iOS
quedó desactualizado. Las dos versiones 1.19.0 de Android ya fueron enviadas a
revisión para prueba cerrada el 25/11; eso es independiente de App Store.

## Preparación técnica

| | MODO YA | MODO YA Rider |
| --- | --- | --- |
| Proyecto Xcode | `apps/modo_ya/ios/` | `apps/repartidor/ios/` |
| Identificador iOS propuesto | `com.modoya.app` | `com.modoya.rider` |
| Nombre visible | MODO YA | MODO YA Rider |
| Versión para la primera subida | 1.19.0 (11900) | 1.19.0 (11900) |
| Dispositivos | iPhone | iPhone |
| iOS mínimo | 15.0 | 15.0 |
| Ícono | Generado desde `assets/icono/icono.png` | Generado desde `assets/icono/icono.png` |

Los identificadores son propuestas para registrar en Apple. **Confirmar que
estén libres en la cuenta antes de crear las fichas y firmar.** El identificador
del Rider es distinto del paquete Android (`com.modoya.modo_ya_repartidor`): las
tiendas no exigen que coincidan.

Los proyectos declaran el acceso a fotos en las dos apps; el Rider también
declara cámara, ubicación al usar y ubicación siempre. En Rider se habilita
`UIBackgroundModes/location`; las dos apps incluyen la preparación de push.
El código registra el token FCM como `ios` cuando corre en iPhone. Todavía
faltan las dos configuraciones de Firebase para iOS y una clave APNs de la
cuenta Apple. Hasta configurarlas, `MyPush` falla de forma controlada y las
notificaciones siguen visibles dentro de la app cuando se abre.

El workflow `.github/workflows/verificar-ios.yml` permite compilar ambas apps
en macOS **sin firma**. No genera un `.ipa` publicable. Tiene que ejecutarse en
GitHub Actions una vez que estos cambios estén en una rama remota; no se pudo
ejecutar desde Windows. Luego hay que probar ambas apps en un iPhone real,
especialmente el paso a segundo plano, la ubicación continua y la recepción de
ofertas del Rider con la app cerrada.

## Fichas para App Store Connect

Idioma principal propuesto: español de Argentina o español de Latinoamérica,
según las opciones que ofrezca la cuenta. País inicial: Argentina. Las dos apps
son gratuitas; las compras de comida y envíos son servicios físicos procesados
por Mercado Pago. MODO YA Plus cubre envíos físicos de locales adheridos. No se
vende contenido digital. La [guía de revisión de Apple](https://developer.apple.com/app-store/review/guidelines/)
permite medios de pago ajenos a In-App Purchase para bienes y servicios físicos.

### MODO YA

- **Nombre:** MODO YA
- **Subtítulo:** Pedidos y envíos en Malargüe
- **Categoría principal propuesta:** Comida y bebida
- **Palabras clave propuestas:** delivery,comida,restaurantes,mandados,envíos,Malargüe
- **URL de soporte:** `https://modoya.app`
- **URL de privacidad:** `https://modoya.app/privacidad`
- **URL de opciones de privacidad:** `https://modoya.app/eliminar-cuenta`

**Descripción**

> Pedí comida y mandados en Malargüe, Mendoza, desde una sola app.
>
> Explorá los locales, elegí tus productos, pagá con tarjeta y seguí tu pedido
> hasta la entrega. También podés pedir un mandado dentro de la ciudad y
> guardar tus direcciones para la próxima.
>
> Si tenés un local, con la misma app administrás tu carta, horarios, pedidos
> y liquidaciones.
>
> Con MODO YA Plus, los envíos de los locales adheridos te salen sin cargo
> mientras tu suscripción esté activa. Podés darte de baja desde la app.
>
> MODO YA funciona en Malargüe, Mendoza, Argentina.

### MODO YA Rider

- **Nombre:** MODO YA Rider
- **Subtítulo:** Repartí en Malargüe
- **Categoría principal propuesta:** Negocios
- **Palabras clave propuestas:** repartidor,entregas,delivery,cadetería,Malargüe
- **URL de soporte:** `https://modoya.app`
- **URL de privacidad:** `https://modoya.app/privacidad`
- **URL de opciones de privacidad:** `https://modoya.app/eliminar-cuenta`

**Descripción**

> La app para repartidores registrados y aprobados de MODO YA en Malargüe.
>
> Conectate cuando quieras trabajar, recibí ofertas cercanas y decidí cuáles
> aceptar. Consultá el recorrido, confirmá la entrega con el código del
> cliente y revisá tus ganancias y liquidaciones.
>
> Mientras estás conectado, la app comparte tu ubicación aunque esté en
> segundo plano para ofrecerte envíos cercanos y mostrarle al cliente por
> dónde va su pedido. Deja de compartirla cuando te desconectás.
>
> También podés subir tu documentación desde la app. Necesitás una cuenta de
> repartidor aprobada para usarla.

## Revisión y privacidad

Las dos apps requieren cuentas de demostración. Ya existen un cliente con Plus
activo y un Rider con documentación aprobada en producción; los datos de acceso
están solo en `env/revisor.json`, ignorado por Git. **No copiar contraseñas a
este documento, commits ni chats.** Antes de enviar a Apple, crear accesos
acotados para local y administración, porque esos paneles también están en el
binario de MODO YA, y renovar Plus si venció. No entregar un administrador
global de producción.

Texto propuesto para las notas de revisión de MODO YA:

> La app opera solo en Malargüe, Mendoza. La cuenta de demostración permite
> recorrer el catálogo, crear un pedido y ver MODO YA Plus. El pago con tarjeta
> se usa para comida y envíos físicos; Mercado Pago procesa el cobro. MODO YA
> Plus cubre el costo de entrega de pedidos físicos de locales adheridos. Los
> paneles de local y administración tienen accesos de prueba separados.

Texto propuesto para Rider:

> La app es para repartidores aprobados de MODO YA en Malargüe. Al tocar
> «Conectarme», muestra una explicación y pide ubicación «Siempre». Mientras
> el repartidor está conectado, la ubicación se usa para ofrecerle los envíos
> cercanos y mostrar su posición al cliente de un pedido en curso. Al tocar
> «Desconectarme», cesa el envío. La cuenta de demostración ya tiene la
> documentación aprobada para recorrer el flujo.

La privacidad de Apple **no se copia mecánicamente de Google Play**. La
[definición de recopilación de Apple](https://developer.apple.com/app-store/app-privacy-details/)
incluye datos que un proveedor externo conserva más allá de la solicitud en
tiempo real. La declaración inicial debe revisar al menos:

| App | Datos a declarar o verificar en App Store Connect |
| --- | --- |
| MODO YA | Nombre, correo, teléfono, dirección, coordenadas de direcciones, ID de usuario, historial de pedidos, fotos cargadas por locales, reclamos, token de notificaciones, datos de pago que recibe Mercado Pago. |
| Rider | Nombre, correo, teléfono, ubicación precisa durante la conexión, documentación fotografiada, ID de usuario, token de notificaciones y datos de ganancias. |

Revisar con la versión iOS final qué diagnósticos y datos técnicos conservan
Supabase, Firebase y demás dependencias. No marcar «ningún dato recopilado».
La clasificación por edad se obtiene contestando el cuestionario de Apple; no
se debe trasladar automáticamente el público 18+ declarado en Google Play.
Responder también el cuestionario de cifrado/exportación según el binario final.

Las [capturas obligatorias actuales](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
incluyen una de iPhone con Dynamic Island mediano (por ejemplo 1179×2556 o
1206×2622). Los JPEG de 432×768 de Google Play son de la versión web y no
cumplen el tamaño de Apple. Tomar capturas reales del simulador o de un iPhone
con cada app funcionando; no agrandar las capturas web.

## Pasos externos pendientes

1. La cuenta Apple `modoya.codea@gmail.com` se creó y abrió sesión en Apple
   Developer con el nombre Cristina Carolina Gamallo el 27/11. **Todavía no
   tiene membresía del Apple Developer Program.** Apple rechazó el alta por web
   para esta cuenta (`UserIneligibleForWebEnrollment`). Carolina debe abrir la
   app Apple Developer en un iPhone, iPad o Mac, entrar con esa cuenta, elegir
   **Persona física**, verificar su identidad, aceptar el acuerdo y pagar la
   membresía anual. La guía oficial está en
   <https://developer.apple.com/la/help/account/membership/enrolling-in-the-app/>.
   En una cuenta personal, las personas invitadas a App Store Connect no
   reciben acceso al equipo de desarrollo para generar certificados y perfiles;
   la titular deberá resolver esa parte.
2. Registrar los dos Bundle ID y crear dos fichas de iOS en App Store Connect.
   Confirmar allí los nombres y las categorías disponibles.
3. Registrar ambos Bundle ID en el proyecto Firebase existente, incorporar un
   `GoogleService-Info.plist` de cada app en su target y cargar una clave APNs
   en Firebase. Guardar la clave privada por un medio seguro, nunca en el repo
   ni en el chat.
4. Ejecutar el workflow de compilación sin firma. Después configurar equipo,
   certificados y perfiles de firma en Xcode o CI, generar los dos `.ipa` y
   subirlos a App Store Connect/TestFlight.
5. Probar en un iPhone real los permisos, fotos, pagos de prueba, ubicación en
   segundo plano y notificaciones. Sacar las capturas iPhone de las dos apps.
6. Completar fichas, privacidad, clasificación por edad, cumplimiento de
   exportación, cuentas de revisión y disponibilidad. Enviar a revisión recién
   después de esas pruebas.

Para crear las fichas [Apple exige un registro previo antes de subir el build](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app).
La titular también tiene que aceptar el último acuerdo si está pendiente.
