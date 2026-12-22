import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../../comun/estados_ui.dart';
import 'envio.dart';

/// Abre el pedido encima de lo que se está mirando: panel al costado en la
/// compu, hoja desde abajo en el celular.
///
/// Se usa desde la lista de Pedidos, el inicio y el aviso de pedido nuevo. Antes cada
/// uno mandaba a la pestaña Pedidos y el local tenía que volver a buscarlo.
Future<void> mostrarDetallePedido(BuildContext context, Pedido pedido) => mostrarHojaLateral(
      context,
      titulo: 'Detalle del pedido',
      builder: (_) => DetallePedido(inicial: pedido),
    );

/// Redibuja lo de adentro cada [cada]: las cuentas regresivas del inicio.
///
/// Solo el pedazo que cambia con la hora, no la pantalla entera.
class ConReloj extends StatefulWidget {
  const ConReloj({super.key, required this.cada, required this.builder});

  final Duration cada;
  final Widget Function(BuildContext context, DateTime ahora) builder;

  @override
  State<ConReloj> createState() => _ConRelojState();
}

class _ConRelojState extends State<ConReloj> {
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(widget.cada, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}

/// Los renglones de un pedido como los lee la cocina: cantidad resaltada,
/// opciones y la aclaración del cliente.
class _Renglones extends StatelessWidget {
  const _Renglones({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    final secundario = MyType.bodySm.copyWith(color: MyColors.secondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in pedido.items)
          Padding(
            padding: const EdgeInsets.only(bottom: MySpacing.xxs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(right: MySpacing.xs),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: MyColors.primaryFixed,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('${item.cantidad}×', style: MyType.labelMd.copyWith(color: MyColors.onPrimaryFixed)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.nombreProducto, style: MyType.labelLg),
                      if (item.opciones.isNotEmpty) Text(item.opciones.join(' · '), style: secundario),
                      // La aclaración del cliente ("sin cebolla") es lo que
                      // más se pierde en la cocina: va siempre a la vista.
                      if (item.nota != null)
                        Text('"${item.nota}"', style: MyType.bodySm.copyWith(fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (pedido.nota != null) ...[
          const SizedBox(height: MySpacing.xs),
          _Nota(texto: pedido.nota!),
        ],
      ],
    );
  }
}

/// Un pedido que acaba de entrar: reloj de lo que queda para aceptarlo, todo
/// lo que pidió y los dos botones. Tocarla abre el detalle.
class TarjetaNuevo extends StatelessWidget {
  const TarjetaNuevo({super.key, required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    return Material(
      color: MyColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MyRadius.card),
        side: BorderSide(color: MyColors.primary, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => mostrarDetallePedido(context, p),
        child: Padding(
          padding: const EdgeInsets.all(MySpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (p.respondeAntesDe case final limite?) ...[
                    RelojParaAceptar(limite: limite),
                    const SizedBox(width: MySpacing.sm),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const MyBadge('Pedido nuevo', tone: MyBadgeTone.danger, icon: Symbols.notifications_active),
                        const SizedBox(height: MySpacing.xxs),
                        Text('${p.codigo} · ${p.clienteNombre ?? 'Cliente'}', style: MyType.headlineSm),
                        Text('Pagado con tarjeta · ${p.entrega.calle}',
                            style: MyType.bodySm.copyWith(color: MyColors.secondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: MySpacing.lg),
              _Renglones(pedido: p),
              const Divider(height: MySpacing.lg),
              Row(
                children: [
                  Expanded(child: Text('Total de productos', style: MyType.bodySm.copyWith(color: MyColors.secondary))),
                  Text(Formato.pesos(p.subtotal), style: MyType.headlineMd),
                ],
              ),
              const SizedBox(height: MySpacing.sm),
              AccionesPedido(pedido: p),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anillo con lo que queda para aceptar: se vacía y se pone rojo al final.
/// Si se vence, la base lo rechaza sola y cobra la penalidad (0076).
class RelojParaAceptar extends StatelessWidget {
  const RelojParaAceptar({super.key, required this.limite});

  final DateTime limite;

  @override
  Widget build(BuildContext context) {
    return ConReloj(
      cada: const Duration(seconds: 1),
      builder: (context, ahora) {
        final queda = limite.difference(ahora);
        final seg = queda.isNegative ? 0 : queda.inSeconds;
        final apura = seg <= 120;
        final color = apura ? MyColors.error : MyColors.primary;
        return Semantics(
          label: 'Quedan ${seg ~/ 60} minutos para aceptarlo',
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: seg / (Pedido.minutosParaResponder * 60),
                    strokeWidth: 6,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: MyColors.surfaceContainerHigh,
                  ),
                ),
                Text(
                  '${seg ~/ 60}:${(seg % 60).toString().padLeft(2, '0')}',
                  style: MyType.labelLg.copyWith(color: apura ? MyColors.error : MyColors.onSurface),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Un pedido en la cocina: cuánto le falta según la demora del local, qué
/// pasa con el rider (sale solo unos minutos antes, 0084) y el botón "Listo".
class TarjetaEnCurso extends StatelessWidget {
  const TarjetaEnCurso({super.key, required this.pedido, this.envio});

  final Pedido pedido;

  /// El envío del pedido, si ya llegó: dice si el rider está buscándose, en
  /// camino o esperando.
  final Envio? envio;

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    return MyCard(
      padding: const EdgeInsets.all(MySpacing.md),
      onTap: () => mostrarDetallePedido(context, p),
      child: ConReloj(
        // Muestra minutos: con redibujar cada tanto alcanza.
        cada: const Duration(seconds: 15),
        builder: (context, ahora) {
          final estimado = p.listoEstimadoEn;
          final desde = p.aceptadoEn ?? p.creadoEn;
          final falta = estimado == null ? null : (estimado.difference(ahora).inSeconds / 60).ceil();
          final tarde = falta != null && falta <= 0;
          final total = estimado?.difference(desde).inSeconds ?? 0;
          final progreso = total <= 0 ? 0.0 : (ahora.difference(desde).inSeconds / total).clamp(0.0, 1.0);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${p.codigo} · ${p.clienteNombre ?? 'Cliente'}',
                      style: MyType.headlineSm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: MySpacing.xs),
                  const MyBadge('En cocina', tone: MyBadgeTone.neutral, icon: Symbols.skillet),
                ],
              ),
              const SizedBox(height: MySpacing.xxs),
              Text(
                [for (final i in p.items) '${i.cantidad}× ${i.nombreProducto}'].join(' · '),
                style: MyType.bodySm.copyWith(color: MyColors.secondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (falta != null) ...[
                const SizedBox(height: MySpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(MyRadius.full),
                  child: LinearProgressIndicator(
                    value: progreso,
                    minHeight: 8,
                    color: tarde ? MyColors.error : MyColors.primary,
                    backgroundColor: MyColors.surfaceContainerHigh,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tarde ? 'Ya pasó el tiempo estimado' : 'Listo en ~$falta min',
                  style: MyType.labelMd.copyWith(color: tarde ? MyColors.error : MyColors.onSurface),
                ),
              ],
              const SizedBox(height: MySpacing.sm),
              _EstadoDelRider(pedido: p, envio: envio, ahora: ahora),
              const SizedBox(height: MySpacing.sm),
              AccionesPedido(pedido: p),
            ],
          );
        },
      ),
    );
  }
}

class _EstadoDelRider extends StatelessWidget {
  const _EstadoDelRider({required this.pedido, required this.envio, required this.ahora});

  final Pedido pedido;
  final Envio? envio;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final nombre = envio?.repartidorNombre ?? 'El rider';
    final sale = pedido.listoEstimadoEn?.subtract(const Duration(minutes: Pedido.minutosAntesDeBuscarRider));
    final buscando = (Symbols.radar, 'Buscando rider…', MyColors.primaryFixed, MyColors.onPrimaryFixed);

    final (icono, texto, fondo, tinta) = switch (envio?.estado) {
      null || EstadoEnvio.cotizado when sale != null && sale.isAfter(ahora) => (
          Symbols.schedule,
          'El rider sale a buscarlo a las ${Formato.hora(sale)}',
          MyColors.surfaceContainerLow,
          MyColors.onSurface,
        ),
      // Sin hora estimada (un pedido de antes de 0084) se busca al tocar Listo.
      null || EstadoEnvio.cotizado when sale == null => (
          Symbols.schedule,
          'Salimos a buscar rider cuando lo marques listo',
          MyColors.surfaceContainerLow,
          MyColors.onSurface,
        ),
      EstadoEnvio.asignado => (Symbols.sports_motorsports, '$nombre va a tu local', MyColors.primaryFixed, MyColors.onPrimaryFixed),
      EstadoEnvio.enLocal => (
          Symbols.storefront,
          '$nombre ya está en tu local esperando',
          MyColors.successContainer,
          MyColors.onSuccessContainer,
        ),
      _ => buscando,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MySpacing.sm, vertical: 10),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(MyRadius.lg)),
      child: Row(
        children: [
          Icon(icono, size: 22, color: tinta),
          const SizedBox(width: MySpacing.xs),
          Expanded(child: Text(texto, style: MyType.bodySm.copyWith(color: tinta))),
        ],
      ),
    );
  }
}

/// Una pastilla que, si no entra en el ancho, se achica en vez de desbordar.
/// `MyBadge` no corta el texto, y "En preparación" en una columna de 150 px
/// del tablero no entraba.
class _Achicable extends StatelessWidget {
  const _Achicable(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: child);
}

/// "Respondé antes de las 20:55…". Sin esto el local se enteraba del
/// vencimiento (0076) recién al ver la penalidad en la liquidación.
class AvisoVencimiento extends StatelessWidget {
  const AvisoVencimiento({super.key, required this.limite});

  final DateTime limite;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Symbols.timer, size: 16, color: MyColors.error),
        const SizedBox(width: MySpacing.xxs),
        Expanded(
          child: Text(
            'Respondé antes de las ${Formato.hora(limite)}: si no, se rechaza solo y se cobra la penalidad.',
            style: MyType.bodySm.copyWith(color: MyColors.error),
          ),
        ),
      ],
    );
  }
}

class _Nota extends StatelessWidget {
  const _Nota({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MySpacing.sm),
      decoration: BoxDecoration(
        color: MyColors.secondaryContainer,
        borderRadius: BorderRadius.circular(MyRadius.md),
      ),
      child: Text('Nota: $texto', style: MyType.bodySm),
    );
  }
}

/// El paso siguiente del pedido. Es el mismo en la tarjeta y en el detalle,
/// así el botón está donde lo busque.
class AccionesPedido extends ConsumerWidget {
  const AccionesPedido({super.key, required this.pedido});

  final Pedido pedido;

  Future<void> _hacer(BuildContext context, Future<void> Function() accion) async {
    try {
      await accion();
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  Future<void> _rechazar(BuildContext context, PedidosRepository repo) async {
    final motivo = await pedirTexto(
      context,
      titulo: 'Rechazar ${pedido.codigo}',
      label: 'Motivo (se lo decimos al cliente)',
      aceptar: 'Rechazar',
      // Lo que hace `rechazar_pedido` desde 0060: el cliente no pierde nada y
      // el local sí. Mejor saberlo antes de tocar.
      ayuda: 'Al cliente le devolvemos todo lo que pagó. A vos se te descuenta '
          'una penalidad en la liquidación.',
    );
    if (motivo != null && context.mounted) {
      await _hacer(context, () => repo.rechazar(pedido.id, motivo));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(pedidosRepositoryProvider);
    final p = pedido;

    return switch (p.estado) {
      // Uno arriba del otro y no lado a lado: en una columna de 200 px dos
      // botones en fila no dejan leer ninguno.
      EstadoPedido.pagado => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MyBotonAccion(
              label: 'Aceptar pedido',
              icon: Symbols.check,
              onPressed: () => _hacer(context, () => repo.aceptar(p.id)),
            ),
            const SizedBox(height: MySpacing.xxs),
            MyBoton(
              label: 'Rechazar',
              tipo: MyBotonTipo.texto,
              onPressed: () => _rechazar(context, repo),
            ),
          ],
        ),
      // Un solo paso en la cocina desde 0084: aceptar ya lo pone a preparar.
      EstadoPedido.aceptado || EstadoPedido.enPreparacion => MyBotonAccion(
          label: 'Listo',
          icon: Symbols.check,
          onPressed: () => _hacer(context, () async {
            // Uno aceptado con la base vieja quedó en `aceptado`, y de ahí a
            // listo no se puede saltar.
            if (p.estado == EstadoPedido.aceptado) await repo.avanzar(p.id, EstadoPedido.enPreparacion);
            await repo.avanzar(p.id, EstadoPedido.listo);
          }),
        ),
      EstadoPedido.listo || EstadoPedido.enCamino when p.envioId != null => MyBotonAccion(
          label: p.estado == EstadoPedido.listo ? 'Ver el rider' : 'Seguir el envío',
          icon: Symbols.near_me,
          secundario: true,
          onPressed: () => mostrarDetalleEnvio(context, p.envioId!),
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// Todo el pedido: cliente, renglones con sus opciones, notas, cuentas y el
/// paso siguiente.
///
/// Se dibuja con el pedido en vivo: si lo acepta desde acá, la hoja pasa a
/// "En preparación" y muestra "Listo" sin cerrarse.
class DetallePedido extends ConsumerWidget {
  const DetallePedido({super.key, required this.inicial});

  /// El que se tocó. Se usa mientras llega la lista y si el pedido ya no está
  /// en ella (los más viejos se caen de la consulta).
  final Pedido inicial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enVivo = ref.watch(pedidosDelComercioProvider).value?.where((x) => x.id == inicial.id).firstOrNull;
    final p = enVivo ?? inicial;
    final secundario = MyType.bodySm.copyWith(color: MyColors.secondary);
    const espacio = SizedBox(height: MySpacing.lg);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pedido ${p.codigo}', style: MyType.headlineMd),
        const SizedBox(height: MySpacing.xxs),
        Wrap(
          spacing: MySpacing.xs,
          runSpacing: MySpacing.xxs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _Achicable(MyBadge(p.estado.label, tone: tonoPedido(p.estado), dot: p.estado == EstadoPedido.pagado)),
            Text('Entró a las ${Formato.hora(p.creadoEn)} · ${Formato.haceCuanto(p.creadoEn)}', style: secundario),
          ],
        ),
        if (p.respondeAntesDe case final limite?) ...[
          const SizedBox(height: MySpacing.sm),
          AvisoVencimiento(limite: limite),
        ],
        if (p.motivoDelCierre case final motivo?) ...[
          const SizedBox(height: MySpacing.sm),
          Container(
            padding: const EdgeInsets.all(MySpacing.sm),
            decoration: BoxDecoration(color: MyColors.errorContainer, borderRadius: BorderRadius.circular(MyRadius.md)),
            child: Text('Motivo: $motivo', style: MyType.bodySm.copyWith(color: MyColors.onErrorContainer)),
          ),
        ],
        if (!p.estado.esFinal) ...[
          const SizedBox(height: MySpacing.md),
          AccionesPedido(pedido: p),
        ],
        espacio,
        const MyOverline('Cliente'),
        MyDato('Nombre', p.clienteNombre ?? 'Cliente', icono: Symbols.person),
        if ((p.clienteTelefono ?? '').isNotEmpty) MyDato('Teléfono', p.clienteTelefono!, icono: Symbols.call),
        MyDato(
          'Entrega',
          [p.entrega.calle, if ((p.entrega.referencia ?? '').isNotEmpty) p.entrega.referencia!].join(' · '),
          icono: Symbols.location_on,
        ),
        espacio,
        MyOverline('Qué pidió · ${p.cantidadProductos} ${p.cantidadProductos == 1 ? 'producto' : 'productos'}'),
        const SizedBox(height: MySpacing.xs),
        for (final item in p.items)
          Padding(
            padding: const EdgeInsets.only(bottom: MySpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 30, child: Text('${item.cantidad}×', style: MyType.labelLg.copyWith(color: MyColors.tertiary))),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.nombreProducto, style: MyType.labelLg),
                      for (final o in item.opciones) Text(o, style: secundario),
                      if (item.nota != null) Text('"${item.nota}"', style: MyType.bodySm.copyWith(fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),
                const SizedBox(width: MySpacing.xs),
                Text(Formato.pesos(item.subtotal), style: MyType.labelMd),
              ],
            ),
          ),
        if (p.nota != null) _Nota(texto: p.nota!),
        espacio,
        const MyOverline('Cuentas'),
        const SizedBox(height: MySpacing.xs),
        MyRenglon('Productos', Formato.pesos(p.subtotal), fuerte: true, color: MyColors.tertiary),
        const SizedBox(height: MySpacing.xxs),
        // Con Plus el cliente no paga el envío y `costoEnvio` viene en 0, así
        // que acá decía "$0": el envío igual vale lo que vale y lo pone el
        // local con su campaña. Mostrarle cero era mentirle sobre su plata.
        Text(
          p.envioLoPoneElLocal
              ? 'El envío (${Formato.pesos(p.envioReal)}) lo ponés vos con tu campaña Plus: '
                  'se te descuenta de tus ventas.'
              : 'El envío (${Formato.pesos(p.envioReal)}) lo cobra MODO YA.',
          style: secundario,
        ),
        // En la app solo se paga con tarjeta desde 0058: el pedido llega al
        // local ya cobrado. Los métodos viejos no se nombran: ningún pedido
        // abierto los usa.
        if (p.metodoPago == MetodoPago.mercadoPago) ...[
          const SizedBox(height: MySpacing.sm),
          Row(
            children: [
              Icon(Symbols.credit_card, size: 18, color: MyColors.secondary),
              const SizedBox(width: MySpacing.xs),
              Expanded(child: Text('Pagado con tarjeta en la app', style: MyType.labelMd)),
            ],
          ),
        ],
      ],
    );
  }
}
