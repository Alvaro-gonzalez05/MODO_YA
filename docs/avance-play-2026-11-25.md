# Avance de Google Play — 25 de noviembre de 2026

Este documento continúa `docs/traspaso-a-codex.md`. El estado de Play Console se verificó en la cuenta `modoya.codea@gmail.com` el 25/11/2026. **Las dos apps tienen la versión 1.19.0 enviada a revisión en la prueba cerrada Alpha. Todavía no están aprobadas ni hay testers incorporados.**

## Estado verificado de ambas apps

| App | ID en Play Console | Contenido de la app | Configuración inicial | Prueba cerrada |
| --- | --- | --- | --- | --- |
| MODO YA | `4973633228686593745` | Sin declaraciones pendientes | Ficha lista | 1.19.0, código 11900, enviada a revisión con 14 cambios |
| MODO YA Rider | `4974474361366417184` | Declaraciones de ubicación en segundo plano y servicio en primer plano guardadas | Ficha lista | 1.19.0, código 11900, enviada a revisión con 14 cambios |

Las fichas ya tienen nombre, descripciones, ícono de 512×512, gráfico destacado de 1024×500, contacto y dos capturas de teléfono cada una. Las cuatro capturas están en `docs/imagenes-play/`, son JPEG de 432×768 px y muestran las interfaces Flutter web con cuentas de revisión. El usuario autorizó expresamente cargarlas el 25/11. Después se conectó un Samsung SM-G990E con Android 14 mediante depuración inalámbrica y se instalaron los dos APK 1.19.0; el inicio real de Rider se vio consistente en lo esencial, pero **no se verificó toda la paridad de las cuatro capturas web con Android**. Evitar cambiar las fichas mientras ambas versiones están en revisión salvo que Google lo pida.

La cuenta de Play tiene una lista seleccionada de **14 direcciones de testers** para cada app, pero los enlaces para incorporarse siguen deshabilitados y no hay aceptaciones verificadas. Google exige al menos **12 testers incorporados continuamente durante los 14 días previos** a pedir acceso a producción. Enviar la versión a revisión **no inicia esos 14 días**: hay que esperar la publicación de cada prueba, entregar los enlaces a Álvaro y verificar las aceptaciones.

En ambas apps el canal Alpha figura `Activo` y la versión 1.19.0 figura `En revisión`. En las pestañas `Testers`, Play dice que el enlace se mostrará al publicar la app. Los botones para copiar `https://play.google.com/apps/testing/com.modoya.app` y `https://play.google.com/apps/testing/com.modoya.modo_ya_repartidor` siguen **deshabilitados**. No repartirlos todavía como invitaciones funcionales.

## Trabajo completado en Play Console

- **MODO YA enviada a revisión el 25/11:** la versión de prueba cerrada 1.19.0 (código 11900, target SDK 36) pasó la revisión del lanzamiento con `Ya se puede publicar`. Se guardó y se pulsó `Enviar 14 cambios a revisión`; Play confirmó `14 cambios enviados a revisión` y movió los cambios a `Cambios en revisión`. En una comprobación posterior terminó la validación rápida y Play mostró `Tus cambios están en proceso de revisión`. Google todavía no los aprobó. La publicación gestionada está desactivada.
- **MODO YA Rider enviada a revisión el 25/11:** se completaron las dos declaraciones de permisos con el video real de Android indicado abajo. La declaración de ubicación describe una sola función: ofrecer envíos cercanos mientras el rider está conectado aunque la app quede en segundo plano. En servicios en primer plano se eligió `Compartir ubicación (acción iniciada por el usuario)`. Play confirmó `Cambio guardado` en ambas. Al volver a `Revisar y confirmar`, los 2 errores desaparecieron y se mostró `Ya se puede publicar`. Se guardó la versión 1.19.0 (código 11900, target SDK 36) y se pulsó `Enviar 14 cambios a revisión`. El resumen pasó a `Cambios en revisión` y el canal Alpha mostró `Versión 1.19.0 en revisión`. La publicación gestionada está desactivada. En una comprobación posterior terminaron las verificaciones rápidas y Play mostró `Tus cambios están en proceso de revisión`. Google todavía no la aprobó.

- **MODO YA:** clasificación IARC enviada y mostrada como `Completado` (25/11, 00:39, hora que presenta Play); público objetivo `A partir de 18 años`; datos de acceso de una cuenta cliente guardados; seguridad de los datos guardada. Play muestra `Ya estás al día` en Contenido de la aplicación.
- **MODO YA Rider:** datos de acceso de una cuenta repartidor guardados; público objetivo `A partir de 18 años`; seguridad de los datos guardada; clasificación IARC enviada y mostrada como `Completado` (25/11, 00:45). Play muestra `Ya estás al día` en Contenido de la aplicación.
- Para los datos de acceso se desactivó en ambas la opción adicional de usar las credenciales en dispositivos de Google y de partners de confianza. Los accesos se guardaron con instrucciones en inglés para revisión normal.
- En IARC, ambas quedaron en la categoría `Todos los demás tipos de aplicaciones`, con contenido en línea y ubicación precisa compartida. La clasificación resultante fue `Para todos` / PEGI 3, con descriptor `Ubicación compartida`.
- La seguridad de datos de MODO YA declara nombre, correo, ID de usuario, domicilio, teléfono, historial de compras, ubicación aproximada y precisa, fallos, diagnósticos e ID de dispositivo; comparte nombre, domicilio, teléfono y ubicación precisa. La de Rider declara nombre, correo, ID, teléfono, ubicación, fotos, fallos, diagnósticos e ID de dispositivo; comparte nombre, teléfono y ubicación precisa. Ambas enlazan `https://modoya.app/eliminar-cuenta` y `https://modoya.app/privacidad`.

## Cuentas de revisión y comprobación en producción

Las contraseñas están **solo en `env/revisor.json`** (ignorado por Git). No copiarlas a documentos, commits ni chats. Las cuentas son:

- Cliente: `zz-revisor-cliente-20261123212109@modoya.test`.
- Rider: `zz-revisor-repartidor-20261123212109@modoya.test`.

El 25/11 se consultó Supabase de producción en modo de solo lectura: la cuenta Rider tiene **4 filas de documentación aprobada y 4 archivos** en el bucket privado; la cuenta cliente tiene **1 suscripción Plus activa**, precio 0 y `renovar=false`. El script autorizado que preparó estos datos es `supabase/scripts/completar_cuentas_revisor.ps1`. Plus vence a los 30 días desde su creación; antes de futuras revisiones habrá que renovar esa preparación si se exige acceso premium. `supabase/scripts/preparar_cuentas_revisor.ps1` creó las cuentas inicialmente.

**Riesgo a revisar:** el binario de MODO YA incluye los roles cliente, local y administración. A Play se le facilitó la cuenta cliente prevista por el traspaso, que cubre el recorrido público y Plus, pero no los paneles de local o administración. Si Google solicita revisar esos roles, habrá que preparar accesos de prueba específicos; no entregar un administrador global de producción sin acotar su alcance.

## Video real de ubicación de Rider

- El usuario autorizó controlar su Samsung SM-G990E mediante ADB inalámbrico, conceder `Permitir todo el tiempo`, conectar Rider mientras se grababa y desconectarlo al terminar. La segunda toma continua muestra el aviso destacado dentro de Rider, el permiso inicial de Android, el cambio a `Permitir todo el tiempo` en Ajustes, la pantalla `CONECTADO` con `Ubicación enviada` y la notificación fija `MODO YA Rider: conectado` con la app en segundo plano. No hay mensajes personales visibles; sí aparecen avisos del sistema y la pantalla de inicio del teléfono.
- El archivo original subido está en `env/rider-ubicacion-play-2026-11-25.mp4` (ignorado por Git, 97 segundos). Las otras tomas no se usaron. Al finalizar la toma utilizada se pulsó `Desconectarme` y la app mostró `Desconectado`. Una tentativa posterior de grabar una toma más breve no completó el recorrido; dejó los permisos de ubicación revocados en este teléfono y la app desconectada. La revisión automática rechazó restaurar después el permiso persistente de ubicación en segundo plano porque la autorización del usuario cubría la grabación, no mantener ese acceso. La restauración **no se ejecutó**. Para volver a usar Rider en este celular, hay que conceder el permiso desde la app y Android. Esto **no modifica** los permisos solicitados por el AAB de Play ni las declaraciones guardadas.
- Con autorización específica se creó el canal de YouTube `modo ya` (`@modoya-z9g`) en la cuenta `modoya.codea@gmail.com` y se aceptaron los términos que exige su creación. Se subió la toma real como **Oculto**, marcada como no creada para niños, con el título `MODO YA Rider | Demostración de ubicación en segundo plano`. YouTube Studio mostró `Oculto` y 1:37; el enlace abrió el reproductor con el título correcto: <https://youtube.com/shorts/p-2ZjKk3BF0>. Ese mismo enlace se guardó en ambas declaraciones de Play. No cambiar la visibilidad ni borrar el video mientras esté en revisión.
- Google **recomienda**, pero no exige, 30 segundos o menos para la demostración de ubicación. El video enviado dura 97 segundos para conservar sin cortes todo el recorrido real. Si Google objeta la duración o el formato Shorts, grabar y subir una toma más breve que siga mostrando todos los pasos; luego actualizar ambas declaraciones antes de reenviar.

## Pendiente en orden de ejecución

1. Esperar la aprobación/publicación de **ambas** pruebas cerradas y mirar las pestañas `Testers`. Los botones de invitación estaban deshabilitados el 25/11 incluso después del envío y de las verificaciones rápidas. Google advierte que el enlace puede tardar varias horas en estar disponible tras publicar una prueba.
2. En cuanto ambos enlaces funcionen, pasárselos a Álvaro para los 14 correos de la lista. Verificar que al menos 12 testers acepten **cada** prueba y permanezcan incorporados durante 14 días continuos. El reloj de cada persona empieza al aceptar, no al enviar el AAB a revisión. No se enviaron mensajes a Álvaro ni a Carolina desde esta sesión.
3. Atender posibles observaciones de Google sobre ubicación en segundo plano, video, capturas o acceso a roles de local/administración. Pedir acceso a producción solo cuando ambas pruebas cumplan la condición de testers.

## Estado local

No se hicieron commits. `git status --short` muestra cambios locales preexistentes en dos archivos generados de Flutter Windows y archivos sin seguimiento en este documento, `docs/imagenes-play/`, `docs/play-seguridad-rider-borrador.csv`, `supabase/scripts/preparar_cuentas_revisor.ps1`, `supabase/scripts/completar_cuentas_revisor.ps1` y `tools/imagenes_play.ps1`. El video en `env/` está ignorado por Git. No revertir esos archivos por rutina.
