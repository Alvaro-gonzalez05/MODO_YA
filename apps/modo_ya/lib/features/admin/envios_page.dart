import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/estados_ui.dart';
import 'piezas.dart';

/// La ficha de un envío: el recorrido, quién lo lleva y cómo se reparte la
/// plata.
///
/// Se lee por su id y no de la lista de los que están en la calle: así también
/// se ve uno ya entregado, y el de un pedido que todavía está en la cocina no
/// dice que "ya terminó" (que era justo lo contrario de lo que pasaba).
Future<void> mostrarFichaEnvio(BuildContext context, String envioId) => mostrarHojaLateral(
      context,
      titulo: 'Envío',
      builder: (_) => _FichaEnvio(envioId: envioId),
    );

class _FichaEnvio extends ConsumerWidget {
  const _FichaEnvio({required this.envioId});

  final String envioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MyAsync(
      valor: ref.watch(envioProvider(envioId)),
      onReintentar: () => ref.invalidate(envioProvider(envioId)),
      datos: (e) => e == null
          ? const MyEmptyState(icon: Symbols.search_off, title: 'Envío no encontrado', message: 'Puede que se haya borrado.')
          : _contenido(context, ref, e),
    );
  }

  Widget _contenido(BuildContext context, WidgetRef ref, Envio e) {
    final rider = ref.watch(todosLosRepartidoresProvider).value?.where((r) => r.id == e.repartidorId).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabeceraFicha(
          e.nombreRetiro,
          detalle: '${e.codigo} · ${Formato.haceCuanto(e.creadoEn)} · '
              // Un mandado tampoco tiene pedido, pero no es de un local: lo
              // pidió un cliente.
              '${e.pedidoId != null ? 'pedido de la app' : e.esMandado ? 'mandado de un cliente' : 'rider pedido por el local'}',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: MyBadge(
            e.esperaElPago
                ? 'Falta que el cliente lo pague'
                : e.estado == EstadoEnvio.cotizado ? 'El rider todavía no salió' : e.estado.label,
            tone: tonoEnvio(e.estado),
            dot: true,
          ),
        ),
        if ((e.motivoCancelacion ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: MySpacing.xs),
            child: Text('Motivo: ${e.motivoCancelacion}', style: MyType.bodyMd.copyWith(color: MyColors.error)),
          ),
        const SizedBox(height: MySpacing.md),
        MyRouteTimeline(
          stops: [
            MyRouteStop(
              overline: 'Retiro',
              title: e.nombreRetiro,
              subtitle: [e.origen.calle, if (e.esMandado) ?e.origen.referencia].join(' · '),
              icon: Symbols.storefront,
            ),
            MyRouteStop(
              overline: e.entregadoEn == null ? 'Entrega' : 'Entregado a las ${Formato.hora(e.entregadoEn!)}',
              title: e.destino.calle,
              subtitle: e.cliente.nombre,
              icon: Symbols.home,
              iconBackground: MyColors.dock,
            ),
          ],
        ),
        const SizedBox(height: MySpacing.sm),
        DatoPanel('Rider', e.repartidorNombre ?? 'Todavía ninguno'),
        if (rider != null) BotonesDeContacto(telefono: rider.telefono),
        if (e.cliente.telefono.isNotEmpty) ...[
          DatoPanel('Recibe', '${e.cliente.nombre} · ${e.cliente.telefono}'),
          BotonesDeContacto(telefono: e.cliente.telefono),
        ],
        // Quedó de cuando el rider cobraba en la puerta: es plata que después se
        // le descuenta en su liquidación.
        if (e.hayQueCobrar) DatoPanel('En la puerta', e.textoCobro),
        const Divider(height: MySpacing.lg),
        DatoPanel('Gana el rider', Formato.pesos(e.cotizacion.gananciaRepartidor)),
        DatoPanel('Para MODO YA', Formato.pesos(e.cotizacion.comision)),
        DatoPanel('Total, ${Formato.km(e.cotizacion.distanciaKm)}', Formato.pesos(e.total)),
        // El de un pedido se cancela desde el pedido: cancelar solo el envío
        // también cancela el pedido, y desde acá no se entendía.
        if (!e.estado.esFinal && e.pedidoId == null) ...[
          const SizedBox(height: MySpacing.md),
          MyBoton(
            label: 'Cancelar envío',
            icon: Symbols.cancel,
            tipo: MyBotonTipo.peligro,
            onPressed: () async {
              final motivo = await pedirTexto(context, titulo: 'Cancelar ${e.codigo}', label: 'Motivo', aceptar: 'Cancelar envío');
              if (motivo == null) return;
              try {
                await ref.read(enviosRepositoryProvider).cancelar(e.id, motivo);
              } catch (err) {
                if (context.mounted) mostrarError(context, err);
              }
            },
          ),
        ],
      ],
    );
  }
}
