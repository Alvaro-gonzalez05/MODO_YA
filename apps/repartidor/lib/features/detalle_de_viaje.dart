import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

/// Lo que pasó con un servicio terminado: por dónde fue, cuándo y cuánto ganó
/// (y cuánta plata juntó en la puerta, que después rinde).
class DetalleDeViaje extends StatelessWidget {
  const DetalleDeViaje({super.key, required this.envio});

  final Envio envio;

  @override
  Widget build(BuildContext context) {
    final e = envio;
    final o = e.origen;
    final d = e.destino;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: MySpacing.xs,
          runSpacing: MySpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MyBadge(e.estado.label, tone: e.estado == EstadoEnvio.entregado ? MyBadgeTone.success : MyBadgeTone.danger),
            Text(
              '${Formato.fechaCorta(e.entregadoEn ?? e.creadoEn)} ${Formato.hora(e.entregadoEn ?? e.creadoEn)}',
              style: MyType.bodySm.copyWith(color: MyColors.secondary),
            ),
          ],
        ),
        if (e.estado == EstadoEnvio.cancelado && e.motivoCancelacion != null) ...[
          const SizedBox(height: MySpacing.sm),
          Text(e.motivoCancelacion!, style: MyType.bodyMd.copyWith(color: MyColors.error)),
        ],
        const SizedBox(height: MySpacing.md),
        MyRouteTimeline(
          background: MyColors.surfaceContainerLowest,
          stops: [
            MyRouteStop(
              overline: 'Retiro',
              title: e.nombreRetiro,
              subtitle: [o.calle, if (o.referencia != null) o.referencia!].join(' - '),
              icon: Symbols.restaurant,
            ),
            MyRouteStop(
              overline: 'Entrega',
              title: d.calle,
              subtitle: d.referencia,
              icon: Symbols.home,
              iconBackground: MyColors.dock,
            ),
          ],
        ),
        const SizedBox(height: MySpacing.md),
        MyStatRow(tiles: [
          MyStatTile(icon: Symbols.payments, value: Formato.pesos(e.cotizacion.gananciaRepartidor), label: 'Ganaste'),
          MyStatTile(icon: Symbols.route, value: Formato.km(e.cotizacion.distanciaKm), label: 'Viaje'),
        ]),
        // Sin esto un mandado se lee como ganancia pura: lo cobró entero en
        // mano y lo tiene que rendir (0052).
        if (e.hayQueCobrar) ...[
          const SizedBox(height: MySpacing.md),
          MyCard(
            color: MyColors.primaryFixed,
            shadows: const [],
            padding: const EdgeInsets.all(MySpacing.md),
            child: Row(
              children: [
                Icon(Symbols.payments, color: MyColors.onPrimaryFixed),
                const SizedBox(width: MySpacing.sm),
                Expanded(
                  child: Text(
                    'Juntaste ${Formato.pesos(e.cobrarAlEntregar)} en la puerta: entra en tu liquidación.',
                    style: MyType.bodyMd.copyWith(color: MyColors.onPrimaryFixed),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
