# Avance de Google Play — 14 de diciembre de 2026

Estado verificado en Play Console de `modoya.codea@gmail.com` el 14/12/2026.

## MODO YA

- Google concedió el acceso a producción. Antes de este trabajo, el canal de producción figuraba **Inactivo**.
- Se añadió **Argentina** como único país para producción.
- Se creó la primera versión de producción con el app bundle **1.19.0, código 11900**, tomado de la biblioteca de Play. Es el mismo artefacto que estaba en la prueba cerrada, no un build nuevo del `HEAD` del repositorio.
- Nombre interno: `1.19.0 - Producción`. Notas públicas en `es-419`: «Primera versión de MODO YA en Google Play. Pedí comida de los locales de Malargüe, pagá con tarjeta y seguí tu pedido en el mapa.»
- La revisión de la versión mostró **Ya se puede publicar**. Se guardó y se enviaron **2 cambios a revisión**: iniciar lanzamiento completo y añadir Argentina. El resumen pasó a **Cambios en revisión**; las comprobaciones rápidas aún estaban corriendo al cerrar la sesión.
- **Publicación gestionada desactivada**. Si Google aprueba estos cambios, verificar en el canal de producción y en la ficha pública si el lanzamiento quedó activo; no asumirlo por el correo de aprobación.

## MODO YA Rider

- Play mostraba **12 testers durante 13 días sin interrupciones**. El botón **Solicitar acceso a producción** seguía deshabilitado. Volver a mirar cuando Play marque 14 días.

## Pendiente

1. Verificar que las comprobaciones rápidas de MODO YA finalicen sin errores y seguir la revisión hasta que producción figure activa. Abrir la ficha pública para comprobar disponibilidad en Argentina.
2. Cuando Rider llegue a 14 días, enviar su solicitud de acceso a producción con datos verificables, sin atribuir comentarios o actividad no documentada a los testers.
3. Tras la aprobación de Rider, preparar y enviar su versión de producción.

## Límite de la comprobación técnica

No se pudo confirmar el estado actual de las migraciones 0081 y 0082 en Supabase: la credencial local para la Management API devolvió `Invalid access token` y el navegador de este chat no tenía sesión iniciada en Supabase. El bundle seleccionado para producción es el 1.19.0 ya probado; los commits posteriores siguen fuera del instalador de Play.
