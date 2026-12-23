import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/formulario_emergente.dart';

/// Carga un cargo a un rider. Lo decide una persona: el sistema registra las
/// bajadas, pero no cobra solo.
Future<void> cargarARider(
  BuildContext context,
  WidgetRef ref,
  String repartidorId,
  String rider, {
  String? envioId,
  ConceptoCargoRider? concepto,
  String? detalleSugerido,
}) async {
  final monto = TextEditingController();
  final detalle = TextEditingController(text: detalleSugerido ?? '');
  final form = GlobalKey<FormState>();
  var elegido = concepto ?? ConceptoCargoRider.abandono;

  await mostrarFormularioEmergente(
    context,
    titulo: 'Cobrarle o devolverle a $rider',
    builder: (h) => StatefulBuilder(
      builder: (h, refrescar) => Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Se le descuenta de lo que cobra en su próxima liquidación. '
              'Un monto negativo se lo devuelve.',
              style: MyType.bodyMd.copyWith(color: MyColors.secondary),
            ),
            const SizedBox(height: MySpacing.md),
            Wrap(
              spacing: MySpacing.xs,
              runSpacing: MySpacing.xs,
              children: [
                for (final c in ConceptoCargoRider.values)
                  MyChip(c.rotulo, selected: elegido == c, onTap: () => refrescar(() => elegido = c)),
              ],
            ),
            const SizedBox(height: MySpacing.md),
            MyCampo(
              controller: detalle,
              label: 'Por qué',
              hint: 'Se bajó con el pedido listo en el local',
              icon: Symbols.notes,
              validar: (v) => v.trim().isEmpty ? 'Escribí por qué se le cobra' : null,
            ),
            MyCampo(
              controller: monto,
              label: 'Cuánto',
              hint: '4.000',
              icon: Symbols.payments,
              miles: true,
              negativos: true,
              validar: (v) {
                final n = MilesFormatter.leer(v);
                if (n == null || n == 0) return 'Escribí un monto';
                return null;
              },
            ),
            MyBotonAccion(
              label: 'Cargar',
              icon: Symbols.check,
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                try {
                  await ref.read(liquidacionesRepositoryProvider).cargarARider(
                        repartidorId: repartidorId,
                        concepto: elegido,
                        detalle: detalle.text,
                        monto: MilesFormatter.leer(monto.text)!,
                        envioId: envioId,
                      );
                  // Sin el período a mano se invalida toda la familia: son dos
                  // o tres consultas y se rearman solas.
                  ref.invalidate(cargosDelPeriodoRiderProvider);
                  ref.invalidate(cargosDeRiderProvider(repartidorId));
                  if (h.mounted) Navigator.pop(h);
                } catch (e) {
                  if (h.mounted) mostrarError(h, e);
                }
              },
            ),
          ],
        ),
      ),
    ),
  );

  monto.dispose();
  detalle.dispose();
}
