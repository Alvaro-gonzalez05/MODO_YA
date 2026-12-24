# Base de datos

Proyecto Supabase: `wqahdncdqnzrusrmdyui` · región `sa-east-1` (São Paulo) · PostgreSQL 17.6 + PostGIS 3.3.7.

## Migraciones

Se aplican en orden numérico. Ninguna se edita después de aplicada: los cambios
van en una migración nueva.

| Archivo | Qué hace |
|---|---|
| `0001_extensiones_enums_y_base.sql` | PostGIS, enums, ciudades, zonas, perfiles |
| `0002_actores.sql` | comercios, repartidores, documentación |
| `0003_tarifas_y_envios.sql` | tarifario versionado, envíos, auditoría, ofertas |
| `0004_dinero_y_reclamos.sql` | pagos, suscripciones, liquidaciones, reclamos |
| `0005_funciones.sql` | cotización, máquina de estados, motor de asignación |
| `0006_rls.sql` | Row Level Security por rol |
| `0007_semilla.sql` | Malargüe, tarifario inicial, documentación exigida |
| `0008_hardening.sql` | correcciones del advisor de seguridad |
| `0009_codigos_de_error.sql` | SQLSTATE propios (ver abajo) |
| `0010_fk_de_atribucion.sql` | la auditoría no bloquea borrar una cuenta |
| `0011_politicas_sin_solapamiento.sql` | una sola política permisiva por acción |
| `0012_catalogo.sql` | clientes, rubros, menús, productos, opciones, horarios |
| `0013_pedidos.sql` | pedidos, renglones, máquina de estados, sincronía con el envío |
| `0014_rls_marketplace.sql` | RLS del catálogo y de los pedidos |
| `0015_politicas_catalogo.sql` | mismo arreglo que 0011, sobre el catálogo |
| `0016_permisos_por_columna.sql` | **crítico**: nadie puede cambiarse el rol ni autoaprobarse |
| `0017_cuentas_storage_realtime.sql` | alta automática de clientes, sesión, vistas, fotos, tiempo real |
| `0018_rol_por_update_de_auth.sql` | el rol también se toma cuando Auth lo escribe en un UPDATE |
| `0019_huecos_de_flujo.sql` | código de entrega para el cliente, horarios nocturnos, pg_cron |
| `0020_horario_testeable.sql` | la lógica de horarios recibe el momento a evaluar |
| `0021_validar_opciones_del_pedido.sql` | opciones obligatorias, únicas y máximos, validados en el servidor |
| `0022_usuario_de_la_cuenta.sql` | `admin_usuario_de`: la administración ve con qué usuario entra cada local o rider |
| `0023_rubros_con_acentos.sql` | nombres de rubros con acentos (y la copia en `comercios.rubro`) |
| `0024_carteles_del_inicio.sql` | carteles del inicio del cliente, editables desde el panel de administración |
| `0025_portada_del_local.sql` | portada del local aparte del logo |
| `0026_pago_con_tarjeta.sql` | medio de pago "tarjeta" |
| `0027_pedido_directo_al_local.sql` | el pedido llega directo al local con el medio de pago elegido; sin horarios = cerrado; la búsqueda de rider no se rinde |
| `0028_cobros_en_pedidos.sql` | estado del cobro en `v_pedidos` para la administración |
| `0029_tope_de_busqueda.sql` | la búsqueda de rider corta a las 3 horas |
| `0030_todo_en_vivo.sql` | locales, horarios, menús, rubros, direcciones y tarifas en Realtime |
| `0031_cobro_al_entregar.sql` | el envío dice cuánto tiene que cobrar el rider en la puerta y con qué |
| `0032_pago_con_tarjeta_en_la_app.sql` | cobro con Mercado Pago (Checkout API), tarjetas guardadas |
| `0033_evento_del_pago_con_perfil.sql` | arreglo: el evento del pago guarda el perfil, no el cliente |
| `0034_reintentar_el_pago.sql` | una tarjeta rechazada no cancela el pedido; los abandonados los cierra un cron |
| `0035_liquidaciones.sql` | qué le queda a cada local y a cada rider, y el cierre que evita pagar dos veces |
| `0036_campanias_y_plus.sql` | campañas del local (publicidad y Plus) y suscripciones de MODO YA Plus |
| `0037_envio_gratis_con_plus.sql` | el local con campaña Plus paga el envío; al cliente le figura gratis |
| `0038_publicidad_una_vez_por_dia.sql` | arreglo: la publicidad se cobra un solo día por día |
| `0039_vista_de_campanias_y_alta_de_plus.sql` | `v_campanias` con lo gastado y lo disponible; alta de Plus |
| `0040_promociones.sql` | descuentos del local sobre su menú: todo, secciones o productos sueltos |
| `0041_renovacion_de_plus.sql` | Plus se renueva solo con la tarjeta guardada, y el cliente lo corta cuando quiere |
| `0042_promociones_con_el_local.sql` | `v_promociones` dice de qué local es cada una (pantalla de la administración) |
| `0043_plus_se_renueva_el_mismo_dia.sql` | Plus se cobra el mismo día de cada mes, no cada 30 días |
| `0044_avisos_de_mercado_pago.sql` | buzón de webhooks de Mercado Pago (`mp_notificaciones`) |
| `0045_orden_de_mercado_pago.sql` | el pago guarda también el id de la orden (API de Orders) |
| `0046_el_dia_es_el_de_malargue.sql` | **arreglo**: el día lo deciden `hoy()` y `dia()` (hora de Malargüe), no el UTC del servidor |
| `0047_notificaciones.sql` | mensajes de la administración a un segmento de gente, con la bandeja de cada uno |
| `0048_notificaciones_automaticas.sql` | carrito abandonado y clientes dormidos, y `{nombre}` en el texto |
| `0049_el_precio_de_plus_no_se_pierde.sql` | **arreglo**: guardar tarifas devolvía el precio de Plus a $2.500 |
| `0050_varios_recordatorios.sql` | el carrito abandonado puede insistir en varios momentos |
| `0051_rider_propio_del_local.sql` | al local se le ofrecen sus envíos primero a sus riders de confianza |
| `0052_mandados_del_cliente.sql` | el cliente puede pedir un rider para que le retire algo y se lo lleve |
| `0053_push_al_celular.sql` | tokens de celular y el cron que empuja lo que quedó sin mandar |
| `0054_recordatorio_viejo_no_sale_tarde.sql` | **arreglo**: un recordatorio salteado del carrito abandonado ya no sale después, fuera de orden |
| `0055_solicitud_de_rider_del_local.sql` | el local pide el alta de un rider nuevo con su documentación |
| `0056_doble_pedido_del_mismo_local.sql` | un rider lleva dos pedidos del mismo local en el mismo viaje |
| `0057_preinscripciones_de_la_landing.sql` | la landing guarda quién quiere sumar su local o ser rider |
| `0058_solo_tarjeta.sql` | en la app solo se paga con tarjeta: fuera efectivo y transferencia |
| `0059_un_solo_evento_pagado.sql` | **arreglo**: la auditoría del pedido mostraba "pagado" dos veces |
| `0060_reembolso_del_pedido_rechazado.sql` | el local rechaza un pedido cobrado: se devuelve todo y se le cobra la penalidad |
| `0061_el_rider_se_baja_sin_matar_el_pedido.sql` | el rider se baja y el envío vuelve a buscar; cancelar un pedido cobrado devuelve la plata |
| `0062_cargos_del_rider.sql` | lo que se le descuenta a un rider, que lo carga la administración |
| `0063_detalle_de_la_liquidacion.sql` | el renglón por renglón de lo que se le va a pagar a un rider y a un local |
| `0065_cada_uno_ve_su_liquidacion.sql` | el rider y el local leen su propia liquidación, no la de otro |
| `0066_reclamos_y_documentacion_con_pantalla.sql` | el reclamo se ata al pedido y solo al propio; el documento resubido vuelve a revisión |
| `0067_el_envio_no_queda_trabado_en_cotizado.sql` | **arreglo**: un envío de cadetería podía quedar en `cotizado` sin salida |
| `0068_el_pago_en_revision_se_resuelve.sql` | **arreglo**: un pago en revisión se resuelve con el aviso de Mercado Pago, no se cobra dos veces y, si el pedido ya murió, se devuelve; la renovación de Plus cobrada y no activada no se vuelve a cobrar |
| `0069_el_envio_regalado_se_cobra_si_ocurrio.sql` | **arreglo**: al local se le cobraba el envío que regaló con Plus en pedidos que se cancelaron, y el carrito prometía un envío gratis que el pedido cobraba entero |
| `0070_borrar_cargo_del_local_y_entrega_repetida.sql` | **arreglo**: un cargo ya liquidado de un local no se puede borrar, y confirmar dos veces una entrega no suma dos viajes |
| `0071_solo_se_reparte_en_la_ciudad.sql` | **arreglo**: no se puede guardar una dirección, ubicar un local ni cotizar un envío fuera de la zona de reparto |
| `0072_lo_que_quedo_abierto_de_los_pagos.sql` | **arreglo**: el alta de Plus no se cobra dos veces, un pago en revisión se consulta aunque no llegue el aviso, y una devolución parcial no anula el pago |
| `0073_eliminar_la_cuenta.sql` | el cliente elimina su cuenta: se borran el usuario y sus datos, y los pedidos quedan anónimos para las liquidaciones |
| `0074_cuentas_de_locales_en_modoya_app.sql` | **arreglo**: los usuarios de locales y riders pasan de `@modoya.com` (de otra empresa, con correo real) a `@modoya.app` |
| `0075_comision_por_pedido.sql` | comisión de MODO YA y costo de Mercado Pago como porcentaje de cada pedido, descontados al local en la liquidación. **Arreglo**: cambiar las tarifas ya no borraba la penalidad por rechazo |
| `0076_pedido_que_el_local_no_acepta.sql` | **arreglo**: un pedido pagado que el local no acepta ni rechaza en 15 minutos se rechaza solo, con devolución y la misma penalidad (cron `vencer-pedidos-sin-aceptar`). Antes quedaba trabado para siempre |
| `0078_el_rider_que_cerro_la_app.sql` | **arreglo**: el rider que cerró la app sin desconectarse dejaba de figurar conectado nunca. Las ofertas van solo a quien mandó su posición en los últimos 10 minutos, y a los 30 sin señales (sin envío en curso) se lo desconecta (cron `desconectar-riders-sin-senal`) |
| `0077_el_rider_encadena_y_la_busqueda_no_se_rinde.sql` | el rider que lleva un envío recibe ofertas de otros locales (después de los libres); la búsqueda de rider de un pedido o un mandado ya no se corta a las 3 horas |

## Decisiones de diseño

**El precio lo calcula el servidor, siempre.** `crear_envio()` recibe
direcciones, nunca importes. No hay política de `insert` ni de `update` directo
sobre `envios` para comercio ni cadete: la única vía son las funciones RPC. Una
app comprometida o vieja no puede fijarse su propia tarifa.

**El tarifario es versionado, no editable.** Cambiar una tarifa cierra la fila
vigente (`vigente_hasta`) y crea una nueva. Así un envío de hace tres meses
sigue mostrando lo que realmente se cobró y las liquidaciones cerradas no se
mueven solas.

**Los importes son `integer` en pesos enteros.** No hay centavos en el producto
y evitamos por completo los errores de punto flotante.

**El día es el de Malargüe, no el del servidor.** La base corre en UTC, tres
horas adelante: de 21:00 a medianoche, `current_date` ya devuelve el día
siguiente y `timestamptz::date` castea con esa misma zona. Cualquier fecha que
signifique "qué día es para el negocio" sale de `hoy()`, y el día de un momento
dado de `dia(timestamptz)` (0046). Antes, una promo creada de noche no regía
hasta el otro día y la cena del último día de un período se liquidaba en el
siguiente.

**La ciudad es una fila, no una constante.** Abrir una ciudad nueva es un
`insert`. Lo mismo con `tipo_servicio`: hoy solo se usa `delivery`, pero taxi y
cadetería ya tienen lugar, como pide el documento de la clienta.

**Una sola posición por cadete, no un histórico.** `repartidores.ultima_ubicacion`
se sobrescribe. Guardar cada ping de GPS infla la base sin dar nada: el
seguimiento en vivo va por Realtime Broadcast.

**El origen del envío se copia, no se referencia.** Si un comercio se muda, los
envíos viejos tienen que seguir diciendo desde dónde salieron.

## Cuentas

| Tipo | Cómo se crea |
|---|---|
| Cliente | Se registra solo desde la app |
| Local | Lo da de alta la administración (Edge Function `admin-crear-usuario`) |
| Rider | Lo da de alta la administración (misma función) |
| Administración | Una cuenta creada a mano |

### Usuarios de locales y riders

La administración carga el **email real** del local o del rider: entra con ese
y, si se olvida la contraseña, la recupera solo por mail. La contraseña siempre
la genera `admin-crear-usuario` al azar y se muestra una sola vez.

Si no tiene email, o ya lo usa como cliente (una cuenta no puede ser cliente y
local a la vez), se deja vacío y la función genera el usuario con el nombre:

- Local "Pizzería Don Luis" → `pizzeria.don.luis@modoya.app`
- Rider "Juan Pérez" → `rider.juan.perez@modoya.app`
- Si ya existe, se agrega un número: `pizzeria.don.luis.2@modoya.app`

El dominio (`MODOYA_DOMINIO_CUENTAS`, por defecto `modoya.app`) tiene
que ser **nuestro**: desde que Supabase manda mails, un "recuperar contraseña"
para uno de estos usuarios sale de verdad. Hasta 0074 era `modoya.com`, que es
de otra empresa con correo real. Hoy esas casillas no existen (el reenvío de
Namecheap no tiene ninguna), así que el mail no le llega a nadie: por eso la
misma función tiene la acción `restablecer_password` (el panel la muestra como
"Nueva contraseña" en la ficha del local o del rider). Si un local quiere
recuperarla solo, se le arma un reenvío en Namecheap de su usuario a su mail
real.

Al crearse cualquier usuario, el trigger `alta_usuario` le arma el perfil. **El
rol sale únicamente de `raw_app_meta_data`**, que solo puede escribir el
servidor. `raw_user_meta_data` lo manda el propio usuario al registrarse: si el
rol saliera de ahí, cualquiera haría `signUp(data: {rol: 'admin'})` y se quedaría
con el panel. Un registro común no trae rol en app_metadata y cae en `cliente`.

La app pide todo lo que necesita saber de la sesión en una sola llamada:
`rpc('mi_sesion')` devuelve rol, ids de comercio/rider/cliente y estado de
aprobación.

### Permisos por columna

RLS decide **qué filas** puede tocar cada uno, no **qué columnas**. Con solo RLS,
la política "cada uno edita su perfil" dejaba hacer
`update perfiles set rol = 'admin'`, y un local pendiente podía aprobarse solo.
Estaba explotable y se verificó con una sonda antes de corregirlo (0016).

Ahora `authenticated` solo tiene `UPDATE` sobre las columnas que de verdad son
suyas (nombre, teléfono, foto, datos de la vidriera). Todo lo que cambia estado,
aprobación o privilegios va por funciones `admin_*` que verifican el rol por
dentro. `tests/permisos.sql` prueba los dos lados: lo que no se tiene que poder
y lo que sí (cerrar de más también es un bug).

## Pagos con tarjeta

El cliente paga dentro de la app y la plata entra a la cuenta de MODO YA.

**Los datos de la tarjeta nunca pasan por la base ni por nuestro servidor.** La
app se los manda directo a Mercado Pago (Checkout API) con la clave pública
(`MY_MP_PUBLIC_KEY`), que devuelve un token de un solo uso. Con ese token cobra
la Edge Function `pagar-pedido`, la única que tiene el secreto
`MP_ACCESS_TOKEN`. De la tarjeta guardada solo queda la referencia de Mercado
Pago y "Visa ••••4218" (`tarjetas_guardadas`).

**Se cobra con la API de Orders** (`POST /v1/orders`), no con la vieja de
Payments: Mercado Pago dejó Payments en mantenimiento y Orders es la que
sostiene de ahora en más. Dos diferencias que importan al leer el código:

- Los importes viajan **como texto con dos decimales** (`"13550.00"`), no como
  número. Adentro seguimos con enteros en pesos y se formatea al salir.
- Un cobro genera **dos ids**: la orden (`ORD01…`) y adentro el pago (`PAY01…`).
  Se guardan los dos (`pagos.mp_order_id` y `pagos.mp_payment_id`) porque los
  webhooks avisan con el de la orden y los reclamos se hacen con el del pago.

El estado sale del pago, no de la orden: `processed` es aprobado, `processing` y
`action_required` es que todavía no se sabe (revisión manual, 3DS), y cualquier
otra cosa es que no entró. Los motivos de rechazo cambiaron de nombre
(`insufficient_amount` en vez de `cc_rejected_insufficient_amount`); `motivo()`
traduce los nuevos y deja los viejos por las dudas.

**Es el único medio de pago.** Efectivo y transferencia se cortaron (0058): se
valida en `crear_pedido` y no solo en la pantalla, porque una app vieja ya
instalada sigue ofreciéndolos. Los mandados se cobran por acá también, desde
0088 (ver "Mandados del cliente").

El pedido nace en `pendiente_pago` y **no le llega al local hasta que el pago
se aprueba**: si la tarjeta rebota, la cocina no llegó a empezar. Un rechazo no
cancela el pedido (se puede reintentar con otra tarjeta); los abandonados los
cierra `cerrar_pagos_vencidos()` a la media hora.

**Se simula cuando no hay credenciales, y también cuando el token viene
simulado**: aprueba sin cobrar nada (o rechaza si el titular es "RECHAZADA").

Lo segundo importa más de lo que parece. Una versión de la app compilada sin
clave pública arma un token `token-simulado-…`; si el servidor ya tiene
credenciales e intentara cobrar eso contra Mercado Pago, fallaría y el cliente
se quedaría sin poder pagar por una actualización que no hizo. Por eso el modo
simulado se decide **por llamada**, no solo por la configuración del servidor.

## Avisos de Mercado Pago (webhooks)

El cobro con tarjeta responde en el momento, así que para el caso feliz no hace
falta nada más. Los webhooks tapan lo que pasa **después**:

- un pago que quedó `in_process` y se aprueba diez minutos más tarde (hoy el
  pedido lo cierra `cerrar_pagos_vencidos()` sin enterarse);
- una devolución o un contracargo hechos desde el panel de Mercado Pago, que
  dejarían la liquidación de ese local mal;
- renovaciones de Plus que Mercado Pago resuelva en diferido.

La Edge Function **`mp-webhook`** recibe el aviso y lo guarda tal cual en
`mp_notificaciones`, y nada más. El que actúa es el cron **`procesar-avisos-mp`**
(0068, cada minuto): si hay avisos sin resolver llama a **`mp-procesar-avisos`**,
que le pregunta a Mercado Pago cómo terminó la orden —con el access token, sin
creerle al cuerpo del aviso, que la firma no cubre— y le pasa el resultado a
`resolver_pago_de_mp()`. Esa función decide: si el pedido sigue esperando el
pago lo acredita y lo manda al local, y si ya se canceló marca la devolución.
Lo que se hizo con cada aviso queda en su `nota`, que la administración ve en la
pantalla de avisos.

Mientras el cobro está en revisión, `tomar_el_cobro()` no deja cobrar el mismo
pedido otra vez, y `cerrar_pagos_vencidos()` le da un día en vez de media hora.

Y para no depender de que el aviso llegue (0072), el mismo cron despierta a
`mp-procesar-avisos` cuando hay pagos en revisión con una orden real: les
pregunta a Mercado Pago por cada uno cada 10 minutos, durante una semana
(`pagos_por_consultar()`).

El webhook funciona en producción: el 13/10/2026 llegaron tres avisos reales con
firma válida.

Reglas de Mercado Pago que condicionan el diseño:

- Hay que contestar **200 o 201 en menos de 22 segundos**; si no, reintenta cada
  15 minutos. Por eso la función no llama a nadie ni hace nada lento.
- Un reintento trae el mismo `x-request-id`, así que ese campo tiene índice
  único: el mismo aviso no se guarda dos veces.
- El aviso viene firmado en `x-signature` (`ts=…,v1=…`). La firma es un
  HMAC-SHA256 del texto `id:<data.id>;request-id:<x-request-id>;ts:<ts>;` con la
  clave secreta que Mercado Pago muestra al configurar la notificación, y que va
  como secreto `MP_WEBHOOK_SECRET`.

Sin `MP_WEBHOOK_SECRET` no se valida y se guarda igual con `firma_valida` en
null, para poder probar con el simulador de notificaciones antes de tener la
clave. **Solo los avisos con `firma_valida` se procesan**
(`mp_avisos_por_procesar()`): si no, cualquiera que conozca la URL podría darnos
un pago por bueno.

URL a cargar en Mercado Pago (Tus integraciones → la aplicación → Webhooks):

```
https://wqahdncdqnzrusrmdyui.supabase.co/functions/v1/mp-webhook
```

### Probar con credenciales de prueba

Las de prueba salen del panel de Mercado Pago igual que las de producción. Dos
cosas que se descubrieron probando y conviene saber antes de perder una tarde:

- **La API de customers rechaza las credenciales de una cuenta de prueba**
  (`401 Unauthorized use of live credentials`). O sea: **las tarjetas guardadas
  solo se pueden probar en producción**. El cobro anda igual; lo que no se
  puede ejercitar en el sandbox es guardar la tarjeta ni, por lo tanto, la
  renovación automática de Plus.
- El resultado del cobro lo decide **el nombre del titular**, no el número:
  `APRO` aprueba, `FUND` rebota por fondos, `CONT` lo deja en revisión, `SECU`
  es código inválido, `CALL` pide autorizar con el banco.

Por eso `customerDe()` nunca frena el cobro: si no se puede crear el customer,
se cobra igual y la tarjeta no queda guardada. Quedarse sin la comodidad de la
próxima vez es molesto; no poder pagar es perder la venta.

## Si el local rechaza un pedido cobrado

Antes quedaba ahí: el pedido pasaba a `rechazado`, la pantalla le prometía al
cliente "te devolvemos el dinero" y no había función ni pantalla para hacerlo,
ni siquiera para anotar que se devolvió por afuera. Con pagos simulados no se
notaba; cobrando de verdad es plata del cliente retenida sin circuito.

- **Al cliente se le devuelve el 100%**, productos y envío. El que falló fue el
  local; el cliente no hizo nada mal y el envío ni siquiera se hizo.
- **Al local se le cobra una penalidad**: un porcentaje de lo que hubiera
  cobrado por ese pedido (`tarifarios.penalidad_rechazo_pct`, 50% por defecto),
  sobre los productos y no sobre el envío. Entra en `cargos_comercio` con el
  `pedido_id`, así que aparece sola en su liquidación y en la que mira la
  administración — y tres semanas después se puede explicar de dónde salió.

El reembolso contra Mercado Pago **no lo hace la base**: hace falta el access
token, que vive solo en las Edge Functions. `rechazar_pedido` lo deja marcado
como pendiente y lo ejecuta el cron **`reembolsar-pedidos`** (cada minuto, llama
a `reembolsar`), con `POST /v1/orders/{id}/refund` sin cuerpo, que es la
devolución total. Si falla —sin red, Mercado Pago caído— la fila queda pendiente
y se reintenta sola; colgado del rechazo, un fallo dejaría al cliente sin su
plata y sin que nadie se entere. Después de un día deja de reintentarse y lo
mira una persona: puede que haya que resolverlo por afuera.

Un pedido que **nunca llegó a cobrarse** no deja nada pendiente ni genera
penalidad. `tests/reembolsos.sql` cubre las dos cosas.

## Si el rider se baja

Un rider que ya aceptó **no cancela el envío: se baja** (`abandonar_envio`). El
envío vuelve a `buscando_repartidor`, sale a ofrecerse en el acto y el pedido
sigue su curso. Nadie pierde plata, solo se demora.

Antes el rider estaba entre los que podían cancelar, y un envío cancelado es
terminal: no vuelve a la búsqueda. Como el trigger que sincroniza envío y pedido
solo mira "retirado" y "entregado", el pedido quedaba en `listo`, pago, sin
envío y sin que nadie lo volviera a buscar. No pasaba porque la app del rider no
tiene botón de cancelar, pero la base lo permitía: alcanzaba con llamar la RPC.

**Solo puede bajarse antes de retirar** (`asignado` o `en_local`). Con la comida
encima ya no es un problema de asignación y lo resuelve una persona.

Al que se baja no hace falta excluirlo a mano: `repartidores_cercanos` ya saltea
a quien tuvo una oferta de ese envío. Cada bajada queda en `abandonos_envio`,
con el motivo y en qué estado estaba — que es el registro con el que después se
le podrá cobrar.

Esto obligó a abrir dos transiciones que no existían (`asignado` y `en_local`
hacia `buscando_repartidor`), por la misma razón por la que no existían: hasta
ahora el envío solo avanzaba o se moría.

**Si el envío se cancela de verdad** y el pedido sigue vivo, se cancela también
el pedido. Y **cancelar un pedido cobrado ahora devuelve el 100%**, igual que
rechazarlo, pero sin penalidad al local: acá el local no rechazó nada. La
pantalla del cliente venía prometiendo esa devolución desde el día uno.

`tests/abandono_de_envio.sql` cubre las dos puntas: que el pedido no se muera
cuando el rider se baja, y que la plata quede por devolver cuando se cancela.

## Liquidaciones

La plata la cobra MODO YA, con tarjeta en la app.
Después hay que repartirla:

- **Local** = lo que vendió en productos − comisión por pedido − cobro con
  tarjeta − mensualidad − publicidad − ajustes (`cargos_comercio`). El envío no
  entra: ese dinero es de MODO YA.
- **Rider** = la ganancia de los envíos que entregó − el efectivo que cobró en
  la puerta y todavía no rindió.

`pendiente_de_liquidar_comercios()` y `pendiente_de_liquidar_riders()` son lo
que muestra el panel; `cerrar_liquidacion_*()` la deja registrada y marca esos
pedidos y envíos, para que **no se paguen dos veces**. `supabase/tests/liquidaciones.sql`
recorre el circuito entero.

### Cada uno ve la suya (0065)

Las funciones de liquidación arrancaban con `where public.es_admin()`: el rider
y el local podían leer el *resultado* (el RLS de `liquidaciones`,
`liquidaciones_comercio`, `cargos_comercio` y `cargos_repartidor` ya los
habilitaba) pero no de qué se componía. 0065 **amplía esas mismas funciones** en
vez de agregar unas nuevas: `es_admin()` **o** el dueño de los datos, que sale
de `mi_repartidor_id()` / `mi_comercio_id()` (del JWT, no de un parámetro). Un
rider pidiendo el detalle de otro recibe cero filas.

Se suman `cargos_a_liquidar_rider()` / `cargos_a_liquidar_comercio()` —los
descuentos del período con **el mismo filtro que el resumen**, así los renglones
suman el saldo del encabezado— y `renglones_de_liquidacion_rider()` /
`..._comercio()`, el detalle de una liquidación ya cerrada.

La del local une `cargos_comercio` con `campania_gastos`: el resumen suma las
dos (0046), así que mostrar una sola dejaba al local con un descuento sin
explicar.

`tests/mi_liquidacion.sql` prueba las dos puntas con dos riders y dos locales:
que A no vea nada de B (detalle, resumen, cargos, la tabla por RLS y la
liquidación cerrada) y que A sí vea todo lo suyo. Cerrar de más también es un
bug: un rider que no ve su liquidación es el problema que esto vino a resolver.

### El pedido que el local no responde (0076)

Un pedido pagado queda en `pagado` hasta que el local lo acepta o lo rechaza.
Si no hace ninguna de las dos (cerró la app, se quedó sin internet), a los
**15 minutos** `vencer_pedidos_sin_aceptar()` (cron cada minuto) lo da por
rechazado: al cliente se le devuelve el 100% y el local carga la misma
penalidad que si hubiera apretado "Rechazar". Así no responder nunca sale más
barato que rechazar. Si fue un corte de luz, la administración borra el cargo
antes de cerrar la liquidación. El cliente lo ve venir: mientras espera, la app
le dice que a los 15 minutos se le devuelve todo.

La devolución y la penalidad viven en `devolver_pedido_rechazado()`, que usan
las dos puntas. `tests/pedido_sin_aceptar.sql`.

### Comisión por pedido (0075)

Además de la mensualidad, MODO YA se queda con un porcentaje de los productos
de cada pedido, y le pasa al local lo que cobra Mercado Pago por las tarjetas
(el cobro lo hace MODO YA, así que la comisión de MP sale de su cuenta). Los dos
porcentajes viven en el tarifario (`comision_pedido_pct`, `costo_cobro_pct`;
arrancan en 10% y 8%) y se cambian desde **Tarifas y reglas**.

Cada pedido **congela** los porcentajes al crearse (trigger
`pedidos_congela_comision`), igual que el envío congela su precio: subir la
comisión no le cambia la cuenta a un pedido que ya existía. Si cambia el
subtotal, se recalculan los montos con el porcentaje que ya tenía.

Entran a la liquidación los pedidos **entregados** (un rechazado se devuelve
entero y no deja nada). En la hoja aparecen agrupados, no pedido por pedido:
"10% de $20.000 en 3 pedidos". Las cuatro funciones de la liquidación del local
(resumen, cargos, cierre y hoja cerrada) los suman igual, así que el detalle
siempre da el saldo del encabezado. `tests/comision_por_pedido.sql`.

> Los tests de liquidación que existían (`liquidaciones`, `mi_liquidacion`,
> `campanias`, `envio_regalado_con_plus`) verifican montos exactos: ponen los
> porcentajes en cero mientras corren y los restauran al final.

## Campañas y MODO YA Plus

El local pone plata en una **campaña** y elige para qué la usa:

- **Publicidad** — aparece primero en la lista de locales (`destacado`). Se
  cobra por día, una sola vez por día (`cobrar_dia_de_publicidad()`, cron
  `publicidad-del-dia` a las 03:05).
- **MODO YA Plus** — el local le regala el envío a los clientes con Plus. El
  rider cobra igual: la diferencia sale del fondo de la campaña
  (`pedidos.envio_cubierto` y la fila en `campania_gastos`).

El fondo se termina y la campaña queda `sin_fondo` sola: nadie paga de más ni
hay que acordarse de apagarla. `fondo_disponible()` descuenta lo ya gastado y
`rendimiento_campania()` devuelve lo que se ve en el panel (ingresos, pedidos,
costo y retorno por peso invertido).

**El cliente paga la mensualidad de Plus** (`tarifarios.precio_plus_mensual`,
$2.500) con la misma pantalla de tarjeta que el pedido, y durante 30 días no
paga envío en los locales adheridos. `cotizar_para_cliente` ya devuelve
`costo_envio` en 0, más `costo_envio_real`, `envio_gratis`, `local_adherido` y
`tiene_plus`, así el carrito puede decirle cuánto se ahorraría si se suscribe.

La plata de las campañas **se descuenta en la liquidación del local**, igual que
la mensualidad: es gasto suyo, no de MODO YA. `tests/campanias.sql` recorre el
circuito entero (fondo, envío cubierto, publicidad diaria, cierre por falta de
fondo y el descuento en la liquidación).

## Plus se renueva solo

Al vencerse, se le vuelve a cobrar con la tarjeta que dejó guardada. Lo maneja
el cron **`renovar-plus`** (07:10 UTC, 04:10 de Argentina):

1. `plus_por_renovar()` arma la lista del día: la última suscripción de cada
   cliente que ya se venció, con `renovar = true` y una tarjeta guardada.
2. Si hay alguien, `renovar_plus_del_dia()` le pega con `pg_net` a la Edge
   Function `pagar-pedido` (acción `renovar_plus`), que es la única que puede
   cobrar. La URL y la clave de servicio salen de **Vault**, no del código:
   las carga `scripts/guardar_secretos.ps1` leyéndolas de la Management API.
3. Cobrada, `activar_plus()` suma **un mes**, no 30 días: el que se suscribió un
   25 se le cobra todos los 25 (0043). Si la tarjeta rebota se anota el motivo y
   **al tercer intento se deja de insistir**: el cliente renueva a mano y ve el
   porqué en la pantalla de Plus.

**La suscripción se renueva sola desde el día uno**: el cliente no prende nada.
Lo único que tiene es la baja (`cortar_renovacion_plus`), que le deja los días
que ya pagó y no le vuelve a cobrar; si se arrepiente, al reactivarla se le
perdonan los rechazos anteriores. `tests/renovacion_plus.sql` cubre a quién le
toca, a quién no, y que el día del mes no se corra.

> Cobrar una tarjeta guardada sin pedir el código de seguridad es lo que
> Mercado Pago llama pago recurrente: se pide un token con el `card_id` y se
> cobra con ese token. Hace falta tenerlo habilitado en la cuenta.

## Mandados del cliente

Un cliente puede pedir un rider sin que haya un local de por medio: "retirame
esto de acá y llevalo allá" (0052). Por eso `envios.comercio_id` dejó de ser
obligatorio y apareció `cliente_id`: un envío es **de un local o de un cliente**,
y una restricción impide que sea de los dos o de ninguno.

**El rider no adelanta plata.** Solo retira y entrega algo que ya está pago o
listo. Que ponga plata de su bolsillo abre otro problema (topes, qué pasa si el
cliente no aparece) y se dejó afuera a propósito.

Qué hay que retirar va en `origen_referencia`, que es justo lo que el rider
necesita leer al llegar al punto de retiro.

El mandado se paga **con tarjeta en la app, antes de salir a buscar rider**
(0088). `pedir_mandado()` lo crea en `cotizado`; `pagar-pedido` lo cobra con
`mandado_id` en vez de `pedido_id`, y `confirmar_pago_mandado()` lo pasa a
`buscando_repartidor` cuando la tarjeta aprueba. El pago se ata por
`pagos.envio_id`, y la toma del cobro es la misma de los pedidos
(`tomar_el_cobro`), así que dos toques tampoco cobran dos veces.

`crear_mandado()`, la que usaba la app hasta la 1.20, quedó solo para contestar
que hay que actualizar: esa versión le dice al cliente que paga en efectivo.

**Si se cancela, la plata vuelve sola**: el trigger `envios_devolver_mandado` la
anota y la devuelve la misma cola que los pedidos. `vencer_mandados()` (cron,
cada 5 minutos) cancela los que no se pagaron en media hora y los pagos que
pasaron una hora sin rider.

La administración puede cancelar un mandado y devolver el total, pero no una
parte: `admin_devolver` es solo para pedidos.

`tests/mandados.sql` cubre la cotización, el pago (rechazado, en revisión,
aprobado y repetido), las devoluciones, los vencimientos, que un cliente no vea
ni cancele el mandado de otro, y que no entre un envío sin local ni cliente.

## El rider propio del local

Un local con un cadete de confianza lo marca en Mi local → Mis riders y sus
envíos **se le ofrecen primero a él** (0051).

Es lo único que cambia. **La plata queda igual**: MODO YA cobra su comisión y le
liquida al rider como a cualquier otro, así no hay dos formas de cobrar el mismo
servicio ni un caso aparte en la liquidación.

Es preferencia, no exclusividad: si no contesta a tiempo, `ofrecer_al_siguiente`
sigue con el resto. Un envío no puede quedar trabado porque el cadete de
confianza dejó el celular en la mochila.

El rider del local **no pasa por el filtro de radio**. El radio existe para no
ofrecerle un envío a alguien que está lejos y va a tardar; si el local lo eligió
a propósito, que esté a cuatro cuadras o a tres kilómetros lo decide el local.

`tests/rider_propio.sql` comprueba las cuatro cosas: sin vínculo gana el más
cercano, con vínculo gana el del local aunque esté a 9 km, si rechaza el envío
sigue buscando, y la cotización no cambió.

### Pedir el alta de un rider nuevo

Si el cadete del local todavía no tiene cuenta, el local la pide desde Mis
riders con nombre, teléfono, vehículo y una foto por cada documento que exige
`documentos_exigidos` para ese vehículo (0055). Las fotos van al bucket privado
`documentos`, en `solicitudes/<solicitud_id>/`, porque el rider todavía no
tiene id; las ve el local que la pidió y la administración.

La administración la revisa en Riders. **Aprobar** llama a
`admin-crear-usuario` con `solicitud_id`: crea la cuenta, marca la solicitud
aprobada y vincula el rider al local en el mismo paso; si algo de eso falla, se
borra el usuario recién creado. **No aprobar** (`admin_rechazar_solicitud_rider`)
exige un motivo, que es lo que ve el local.

## Doble pedido del mismo local

Si un local tiene un pedido listo y ya hay un rider yendo a buscarle otro (o
esperando en la puerta), el pedido nuevo **se le ofrece primero a él** y se lo
lleva en el mismo viaje (0056). Va antes que el rider propio y no pasa por el
filtro de radio: ya está yendo para ahí.

Se suma solo si el envío que tiene en curso es **de ese mismo local**, es
**uno solo** y está todavía en `asignado` o `en_local`: si ya lo retiró, ya se
fue. Los mandados no se suman, porque no tienen local. Con dos envíos encima no
recibe un tercero (`responder_oferta` lo vuelve a controlar, por si aceptara
dos ofertas a la vez).

Cada envío sigue siendo independiente: su código de entrega, sus estados y su
ganancia. Lo único que cambió es `ocupado`, que pasa a ser "tiene algún envío
activo" (`recalcular_ocupado`): entregar o cancelar el primero no lo libera si
le queda el segundo.

### Encadenar envíos de otros locales (0077)

Desde 0077 el rider que lleva **un** envío (de cualquier local, en cualquier
estado) también recibe ofertas de otros locales, dentro del radio de búsqueda,
y el tope sigue siendo dos. El orden de `repartidores_cercanos()` es: el que ya
va a ese mismo local, después los libres y recién después los ocupados (en cada
grupo, primero los riders propios del local y después por distancia). Así un
rider libre no se queda mirando mientras otro acumula.

La app del rider no cambió: la oferta ya aparecía encima de cualquier pantalla
y el inicio ya listaba dos envíos ("Servicio en curso · 1 de 2").

### La búsqueda no se rinde (0077)

Desde 0029 un envío pasaba a `sin_repartidor` a las 3 horas de buscar. Para un
pedido de la app eso dejaba al cliente con la plata cobrada y el pedido en
"listo" para siempre. Ahora los pedidos de la app y los mandados se siguen
ofreciendo hasta que alguien acepte o se cancelen; el tope de 3 horas queda
solo para la cadetería del local, que el local relanza desde su pantalla.

En la app del rider la oferta dice **OTRO PEDIDO** y de qué envío en curso es
compañero, el inicio lista los dos y cada servicio avisa del otro.

## Promociones del local

El local baja el precio de **todo su menú**, de **las secciones que elija** o de
**productos sueltos**, con fecha de fin opcional y, si quiere, solo ciertos días
("martes de pizza"). A diferencia de una campaña, acá no se le paga nada a MODO
YA: el descuento sale de su propio precio, y como la liquidación se arma con lo
que realmente se vendió (`pedidos.subtotal`), se descuenta solo.

**El precio con descuento lo calcula la base.** `promociones_del_local()` le da
a la app los productos que hoy tienen promoción, y `crear_pedido` lo vuelve a
calcular antes de cobrar: una app vieja o modificada no puede inventarse un
precio. El renglón del pedido guarda `precio_lista` y `promocion_id`, así un
pedido de hace un mes sigue diciendo con qué promo se hizo.

Si dos promociones tocan el mismo producto gana la que más descuenta. El
descuento es sobre el producto, no sobre los agregados: la muzzarella con 20%
sigue cobrando el extra de jamón completo. `v_comercios.descuento` es el mejor
porcentaje vigente, que la vidriera muestra como "20% OFF".

`tests/promociones.sql` recorre el circuito entero (13 comprobaciones: alcances,
días, vencimiento, pausa, cuál gana, el precio cobrado y la liquidación).

## Notificaciones

La administración escribe un mensaje y elige a quién le llega: todos, los
clientes, los que hoy tienen Plus, los que hace N días que no piden, los locales
o los riders. `destinatarios()` resuelve el segmento y `enviar_notificacion()`
deja **una fila por destinatario** en `notificacion_envios`.

Es fila por persona, y no "un mensaje para todos", por tres razones: cada uno ve
solo lo suyo (RLS), se sabe quién la abrió (`leida_en`, que es lo que muestra
`v_notificaciones_admin` como "llegó a 140, la abrieron 12"), y el día que haya
push cada fila ya sabe a quién mandárselo.

El mismo `alcance_de()` que muestra "le llega a 143 personas" antes de mandar es
el que se usa al mandar: el número que se ve no puede separarse del que se usa.
Una notificación enviada no se manda dos veces ni se edita; `alcance` queda
congelado, porque es a cuánta gente le llegó *ese día*.

**Cómo llega:** dentro de la app en la campanita (en vivo por Realtime), y al
celular con la app cerrada por push (0053).

### El push

**Firebase entra solo como el caño.** Los datos siguen enteros en Supabase y la
app los lee de acá; FCM se usa únicamente porque es lo único que despierta un
Android con la app cerrada, ya que el sistema operativo mantiene una sola
conexión para todas las apps en vez de una por app.

Dos secretos hacen falta: `FCM_SERVICE_ACCOUNT` en los secretos de las Edge
Functions (el JSON entero de la cuenta de servicio de Firebase) y los
`google-services.json` en `apps/*/android/app/`. Esos últimos **sí van al
repo**: viajan dentro del APK, cualquiera los saca de ahí, y la clave
`AIzaSy...` que traen es un identificador de la app, no un secreto. Lo que la
protege son las restricciones de la clave en Google Cloud (apps Android +
solo la API de FCM), no esconderla.

El envío sale **por cron y no al insertar la fila** (`empujar-notificaciones`,
cada minuto, llama a la Edge Function `enviar-push`). Si el push falla —sin
señal, token vencido, Google caído— la fila queda con `push_enviado_en` nulo y
se reintenta sola. Colgado del insert, un fallo se perdería sin que nadie se
entere. Solo se miran las últimas 6 horas: una notificación de anteayer que no
salió ya no sirve empujarla.

El texto sale de `v_notificaciones`, la misma vista que lee la app, así el
`{nombre}` se reemplaza en un solo lugar y el push dice exactamente lo mismo que
la campanita.

Un token que FCM rechaza por `UNREGISTERED` (desinstaló la app o limpió los
datos) **se borra**: si no, la tabla se llena de celulares muertos y cada vuelta
se gastan llamadas en ellos.

**Solo Android por ahora.** iOS necesita cuenta de desarrollador de Apple y
certificados; Windows no lo soporta FCM, y ahí importa menos porque la app está
abierta mientras se usa y recibe todo en vivo por Realtime.

`tests/notificaciones.sql` recorre los segmentos, el envío, que no se mande dos
veces y que nadie vea la notificación de otro.

### Las que salen solas

Dos mensajes no conviene mandarlos a mano, porque llegan tarde o no llegan
(0048). Una automatización **es** una notificación, con `disparador` cargado: se
escribe una vez y se le van colgando envíos, así el panel muestra una sola fila
("Carrito abandonado · salió 137 veces, abrieron 41") en vez de una por disparo.
Hay como mucho una prendida por disparador, y lo garantiza un índice único.

- **Carrito abandonado.** El cliente armó el pedido, eligió tarjeta y se fue de
  la pantalla de pago. Como `cerrar_pagos_vencidos()` lo cancela a los 30
  minutos, el aviso sale a los 10 (configurable hasta 25) para que **todavía
  llegue a pagarlo**, y lleva derecho a la pantalla de pago de *ese* pedido —
  que hoy no tiene ningún otro camino de vuelta. No se repite por el mismo
  pedido: lo impide un índice único por `(notificacion_id, pedido_id)`.
- **Cliente dormido.** Hace N días que no pide. Acá el riesgo no es llegar
  tarde sino cansarlo, así que no se le vuelve a escribir hasta pasados
  `repetir_cada_dias`.

Las dispara el cron **`notificaciones-automaticas`** cada 5 minutos.

`destinatarios()` exige `es_admin()`, que es lo correcto cuando la llama una
pantalla; el cron no es nadie y esa verificación le daría siempre falso. Por eso
la cuenta de quién entra en un segmento vive en `perfiles_del_segmento()` y
`destinatarios()` es solo el permiso encima: una sola copia de la regla.

**`{nombre}`** en el título o el cuerpo se reemplaza **al leer**, no al mandar:
si la persona después corrige cómo se llama, el mensaje que todavía no abrió ya
la trata bien.

`tests/notificaciones_automaticas.sql` cubre las dos, con foco en lo que no
tiene que pasar: que avise antes de tiempo, que le escriba al que sí pagó, que
repita por el mismo pedido o que insista con el dormido antes del período.

## Cargos del rider

Los locales ya tenían `cargos_comercio` —mensualidad, publicidad, la penalidad
por rechazar—. Los riders no tenían nada: su liquidación era ganancias menos el
efectivo sin rendir, y no había forma de cobrarles una bajada ni un faltante.

**La liquidación es la única vía de cobro que funciona.** Una tarjeta guardada
no se puede retener: el rider puede desconocer el cargo o darla de baja. Lo que
sí se puede es descontar de lo que se le va a pagar, que es lo que hacen todas
las plataformas.

**Lo carga la administración, no el sistema.** Que un rider se baje queda
registrado solo (`abandonos_envio`, 0061), pero cobrarlo lo decide una persona:
no es lo mismo bajarse porque sí que porque lo chocaron, y automatizar esa
diferencia sale caro de los dos lados. `v_abandonos` es esa bandeja: quién se
bajó, de qué envío, en qué estado y si ya se le cobró.

Un cargo puede ser **negativo**, y así se devuelve algo cobrado de más sin
borrar el registro. El total de la liquidación **puede dar negativo**: ahí el
rider debe, y queda asentado en vez de perderse. Un cargo ya liquidado no se
borra: con ese número ya se le pagó.

`tests/cargos_del_rider.sql` cubre que solo la administración cargue, que cada
rider vea solo lo suyo (con `set local role`, que si no la prueba no prueba
nada), que llegue a la liquidación y que no se cobre dos veces.

## Fotos

| Bucket | Acceso | Ruta |
|---|---|---|
| `catalogo` | público (CDN) | `<comercio_id>/logo.jpg`, `<comercio_id>/productos/<producto_id>.jpg` |
| `documentos` | privado: el rider dueño y la administración | `<repartidor_id>/<tipo>.jpg` |

Cada local solo puede escribir dentro de la carpeta con su propio id.

## Vistas para la app

PostgREST devuelve las columnas `geography` como EWKB en hexadecimal, que desde
Flutter no sirve. `v_comercios`, `v_envios`, `v_pedidos`, `v_repartidores`,
`v_direcciones` y `ofertas_abiertas` exponen `lat`/`lng` como números y traen
resueltos los nombres que cada pantalla necesita. Todas son `security_invoker`,
así que respetan el RLS de quien consulta.

## Pedido y envío son cosas distintas

El sistema cubre dos productos que conviven:

- **Cadetería** — el comercio pide un cadete. Genera un `envio` sin `pedido_id`.
- **Marketplace** — el cliente arma un carrito. Genera un `pedido`, y cuando el
  comercio lo acepta nace el `envio` que lo lleva (`envios.pedido_id`).

Modelarlos por separado es lo que permite que la cadetería siga funcionando sola
sin arrastrar el catálogo, y que el marketplace reutilice entero el motor de
asignación que ya existía.

Dos detalles que importan:

**La cotización del envío se congela en el pedido.** El cliente paga $3.500 de
envío al comprar; media hora después el comercio acepta y el envío se crea con
*esos* $3.500, no con una cotización nueva. Por eso `pedidos` guarda
`envio_tarifario_id`, `envio_ganancia_repartidor` y `envio_comision`.

**Se busca cadete recién cuando el pedido está listo**, no cuando se acepta. No
tiene sentido tener a alguien esperando en la puerta mientras se prepara la
comida.

**El estado del envío arrastra al del pedido.** Cuando el cadete marca
"retirado", el pedido pasa solo a `en_camino`; al confirmar la entrega, queda
`entregado`. Lo hace un trigger, así el cliente ve un estado coherente sin que
nadie lo sincronice a mano.

## Privacidad

El documento de la clienta pide no mostrar datos completos del cliente a
repartidores no asignados. Se implementa en tres capas:

1. **Antes de aceptar**, el cadete ve el envío por la vista `ofertas_abiertas`,
   que **no expone** `cliente_nombre`, `cliente_telefono` ni
   `cliente_indicaciones`. Esos campos aparecen recién cuando acepta.
2. **El cadete nunca ve el pedido.** Qué productos pidió el cliente y cuánto
   pagó no le hace falta para entregar. `pedidos` y `pedido_items` no le
   devuelven ni una fila.
3. **La libreta de direcciones es del cliente.** Ni el comercio ni el cadete la
   ven: a ellos les llega copiada, en el pedido y en el envío, solo la dirección
   de esa entrega.

Las tres están verificadas en `tests/flujo_marketplace.sql`.

## Códigos de error

Viajan en la respuesta de PostgREST, así que la app puede distinguirlos sin leer
el texto del mensaje.

| Código | Significado |
|---|---|
| `MY001` | transición de estado inválida |
| `MY002` | código de entrega incorrecto |
| `MY003` | la oferta ya no está disponible (venció o la tomó otro) |
| `MY004` | no existe el recurso pedido |
| `MY005` | el comercio está cerrado |
| `MY006` | datos inválidos (cantidad, opción que no corresponde) |
| `MY007` | el costo del envío cambió entre la cotización y la confirmación |
| `MY008` | la dirección (o el punto de retiro, o el local) queda fuera de la zona de reparto |
| `MY009` | no se puede eliminar la cuenta con un pedido en curso |
| `MY010` | no hay ningún rider conectado para llevar el pedido o el mandado |
| `42501` | sin permiso o cuenta no aprobada (PostgREST → HTTP 403) |

> No usar la clase `P00xx`: ya está tomada por PL/pgSQL. En particular `P0004`
> es `assert_failure`, que `exception when others` **no atrapa**.

## Pruebas de regresión

Todas dejan la base como la encontraron. Se corren con:

```powershell
.\supabase\scripts\sql.ps1 supabase\tests\permisos.sql
```

**`tests/horarios.sql`** — `comercio_abierto_en()` con momentos fijos: turnos
normales, que cruzan medianoche, vuelta de sábado a domingo, pausa manual.

**`tests/cuentas.ps1`** — alta de cuentas contra la API real de Auth y la Edge
Function. Existe porque GoTrue escribe el `app_metadata` en un UPDATE posterior
al INSERT, algo que un test SQL no puede ver (ver 0018).

**`../packages/my_core/test/integracion_test.dart`** — los repositorios de la app
contra la base real: nombres de columnas de las vistas, parámetros de las RPC,
parseo de respuestas y Realtime con el RLS de cada usuario. Se prepara con
`tests/preparar_prueba_app.ps1`.

**`tests/permisos.sql`** — escalada de privilegios. Cliente que intenta hacerse
admin, local que intenta aprobarse, rider que se infla los viajes o valida su
propio documento, registro con `rol: admin` en user_metadata. Y del otro lado,
que cada uno sí pueda editar lo suyo.

**`tests/flujo_completo.sql`** — cadetería. Crear → cotizar → buscar → ofertar →
aceptar → retirar → entregar. Verifica que el precio lo ponga el servidor, que
el motor elija al cadete más cercano *dentro del radio* (hay un segundo cadete a
9 km que debe quedar afuera), que una transición inválida rebote y que un código
de entrega equivocado no cierre el envío.

**`tests/doble_pedido.sql`** — el segundo pedido del local va al rider que ya
va para ahí aunque haya otro libre más cerca, no pasa de dos, no se suman
pedidos de otro local ni después de retirar el primero, y entregar uno no lo
libera si le queda el otro.

**`tests/campanias.sql`** — campañas del local, envío gratis con Plus,
publicidad cobrada una vez por día y lo que termina en la liquidación.

**`tests/promociones.sql`** — descuentos del local: los tres alcances, los días,
vencida y pausada, cuál gana cuando hay dos, el precio que realmente se cobra y
cómo queda la liquidación.

**`tests/renovacion_plus.sql`** — a quién le toca renovar Plus hoy (y a quién
no), los tres intentos y el interruptor del cliente.

**`tests/tarifario.sql`** — que guardar una tarifa no pise lo que no se tocó.
El caso que importa es el tercero: cambiar la ganancia del rider **sin mandar**
el precio de Plus tiene que dejarlo donde estaba, porque así llama una app vieja.

**`tests/notificaciones.sql`** — notificaciones: a quién le llega cada segmento,
que el alcance que se muestra sea el que se manda, que no se mande dos veces y
que un cliente no vea ni la notificación de otro ni la lista de destinatarios.

**`tests/flujo_marketplace.sql`** — marketplace. Carrito con opciones → pago →
aceptación → preparación → entrega. Además de los precios y la sincronía entre
pedido y envío, comprueba las tres reglas de privacidad de arriba.

**`tests/mi_liquidacion.sql`** — aislamiento de las liquidaciones (0065). Dos
riders y dos locales con plata de verdad en el período: cruzado tiene que dar
cero y propio tiene que dar completo. 20 comprobaciones.

**`tests/envio_regalado_con_plus.sql`** — el envío que el local regala con Plus
(0069). Los tres caminos por los que muere un pedido (el pago que vence, la
cancelación del cliente, el rechazo del local) tienen que devolverle el fondo al
local, y el envío que sí se entregó tiene que seguir cobrándose. Además: que el
carrito y `crear_pedido` digan el mismo número, y que un total que cambió en el
medio corte con `MY007` en vez de crear el pedido con otro precio.

**`tests/pagos_en_revision.sql`** — el pago que el banco deja en revisión
(0068). Que no se pueda cobrar dos veces, que el aviso aprobado tarde mande el
pedido al local si sigue vivo y pida la devolución si ya murió, que el carrito
abandonado se cierre a la media hora y el cobro en revisión a un día, y que un
aviso sin firma válida no mueva nada. 22 comprobaciones.

**`tests/renovacion_plus_cobrada_una_vez.sql`** — la renovación de Plus (0068):
que la clave identifique el período, que el pago y el mes vayan juntos, y que
una renovación cobrada y no activada salga de la cola en vez de cobrarse de
nuevo al día siguiente.

**`tests/cargos_del_local.sql`** — borrar un cargo de un local (0070): sin
liquidar se borra, ya liquidado no, y un cargo negativo le devuelve la plata.

**`tests/entrega_repetida.sql`** — confirmar dos veces la misma entrega (0070)
rebota y no suma un viaje de más.

**`tests/zona_de_reparto.sql`** — la zona de reparto (0071). Un pin en Mendoza
capital no se guarda como dirección, ni se cotiza como mandado, ni ubica un
local; sin zonas cargadas manda el radio de la ciudad y con una zona activa
manda el polígono.

**`tests/eliminar_cuenta.sql`** — el cliente elimina su cuenta (0073): con un
pedido en curso no se puede; después se borran el usuario, las direcciones, las
tarjetas, Plus y el dispositivo, y los pedidos quedan sin nombre, teléfono ni
dirección. También que un local no pueda darse de baja solo y que la
administración pueda dar de baja por email.

**`tests/pedido_sin_aceptar.sql`** — el vencimiento (0076): el pagado hace 20
minutos se rechaza con devolución y penalidad; el de hace 5, el aceptado y el
sin pagar no se tocan; una segunda pasada no cobra dos veces; el botón de
rechazar deja el mismo cargo. Usa la penalidad real del tarifario: el
vencimiento pasa por toda la base, y un pedido trabado de verdad no puede
llevarse una penalidad de prueba.

**`tests/rider_sin_senal.sql`** — el rider sin señales (0078): al conectado con
la posición de hace dos horas no le llega la oferta y se desconecta solo; al que
lleva un envío no se lo saca del viaje.

**`tests/rider_encadena.sql`** — el reparto (0077): el rider con un envío
recibe ofertas de otro local pero después de los libres, el que va al mismo
local sigue primero, con dos no le llega un tercero, y un pedido de la app
sigue buscando rider después de 3 horas mientras la cadetería del local se
corta.

**`tests/comision_por_pedido.sql`** — la comisión por pedido (0075): el
pedido congela el porcentaje y un tarifario nuevo no lo cambia; un rechazado no
cobra comisión; el resumen, los cargos y la hoja cerrada dan lo mismo; el
detalle se lee ("10% de $20.000 en 1 pedido"); cambiar las tarifas conserva la
penalidad por rechazo; y el local no puede tocar su comisión.

**`tests/alta_de_plus_y_pagos_sin_aviso.sql`** — lo que quedó de los pagos
(0072): el alta de Plus no se cobra dos veces y, aprobada tarde, se activa
sola; qué pagos en revisión se consultan sin aviso; y que una devolución
parcial no deje el pago como si no hubiera entrado nada.

> **Ojo al escribir pruebas de RLS.** Estos scripts corren como `postgres`, que
> es dueño de las tablas y **saltea RLS por completo**. Cualquier comprobación
> de políticas necesita `set local role authenticated` (y volver con
> `reset role` antes de escribir en la tabla temporal de resultados, que
> `authenticated` no puede tocar). Sin eso, un test de RLS pasa siempre y no
> prueba nada. `flujo_completo.sql` ejercita las RPC, que validan por dentro,
> pero **no** verifica RLS; el de marketplace sí.

## Que no se pause el proyecto

El plan gratuito de Supabase pausa el proyecto a los 7 días sin actividad, y
despausarlo es a mano desde el panel. Los cron de la base corren *adentro* de
Postgres y no cuentan: hace falta una petición que entre por la API.

La hace el workflow **`.github/workflows/mantener-viva.yml`**, todos los días:
pide una fila de `ciudades` con la clave publicable y falla ruidosamente si no
responde 200. No escribe nada.

> GitHub apaga los workflows programados si el repositorio pasa 60 días sin
> commits (avisa por mail y se reactiva con un click).

## Pendiente

- **Custom Access Token Hook** para llevar el rol en el JWT. Hoy las políticas
  lo leen de `perfiles` con funciones `security definer`, que funciona bien; el
  hook ahorraría una consulta por request.
- **El polígono de Malargüe.** Desde 0071 se rechazan destinos fuera del área,
  pero con el radio de la ciudad (`ciudades.radio_km`, 15 km). Cuando se sepa
  exactamente hasta dónde llegan los riders, se carga una fila en `zonas` y
  pasa a mandar el polígono, sin tocar código:

  ```sql
  insert into public.zonas (ciudad_id, nombre, poligono)
  select id, 'Malargüe', extensions.ST_GeogFromText('POLYGON((lng lat, ..., lng lat))')
    from public.ciudades where nombre = 'Malargue';
  ```
