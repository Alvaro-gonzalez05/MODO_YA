import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/eliminar_cuenta.dart';
import '../../comun/menu_usuario.dart';
import 'avisos.dart';
import 'avisos_mp.dart';
import 'piezas.dart';

/// Lo que se toca de vez en cuando, junto y fuera del camino. Eran cinco
/// secciones del menú que casi siempre estaban de más.
class AjustesPage extends ConsumerWidget {
  const AjustesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tarifarioProvider).value;
    final carteles = ref.watch(cartelesProvider).value?.where((c) => c.activo).length;
    final apagados = ref.watch(avisosApagadosProvider).value;

    return MyPagina(
      rotulo: 'De vez en cuando',
      titulo: 'Ajustes',
      anchoMaximo: 1200,
      children: [
        ListaPanel(
          children: [
            FilaPanel(
              icono: Symbols.tune,
              titulo: 'Tarifas',
              detalle: t == null ? 'Cuánto sale un envío y las comisiones' : 'Un envío sale ${Formato.pesos(t.precioBase)}',
              onTap: () => context.go('/admin/tarifas'),
            ),
            FilaPanel(
              icono: Symbols.send,
              titulo: 'Mensajes a la gente',
              detalle: 'Los que mandás vos y los que salen solos',
              onTap: () => context.go('/admin/notificaciones'),
            ),
            FilaPanel(
              icono: Symbols.campaign,
              titulo: 'Carteles',
              detalle: switch (carteles) {
                null || 0 => 'Lo primero que ve el cliente al entrar',
                1 => '1 prendido en el inicio del cliente',
                final n => '$n prendidos en el inicio del cliente',
              },
              onTap: () => context.go('/admin/carteles'),
            ),
            FilaPanel(
              icono: Symbols.sell,
              titulo: 'Promociones',
              detalle: 'Los descuentos que puso cada local',
              onTap: () => context.go('/admin/promociones'),
            ),
            FilaPanel(
              icono: Symbols.notifications_active,
              titulo: 'Qué me suena en el celular',
              detalle: apagados == null || apagados.isEmpty
                  ? 'Todos los avisos prendidos'
                  : '${TipoDeAviso.values.length - apagados.length} de ${TipoDeAviso.values.length} prendidos',
              onTap: () => mostrarQueMeAvisa(context),
            ),
            FilaPanel(
              icono: Symbols.credit_card,
              titulo: 'Mercado Pago',
              detalle: 'Qué avisó de cada pago',
              onTap: () => mostrarAvisosDeMercadoPago(context),
            ),
          ],
        ),
        const TituloPanel('La cuenta'),
        ListaPanel(
          children: [
            FilaPanel(
              icono: Symbols.person_remove,
              tono: MyBadgeTone.neutral,
              titulo: 'Dar de baja a un cliente',
              detalle: 'Cuando alguien pide que se borren sus datos',
              onTap: () => darDeBajaCliente(context, ref),
            ),
            for (final a in accionesDeUsuario(context, ref))
              FilaPanel(
                icono: a.icon,
                tono: a.peligrosa ? MyBadgeTone.danger : MyBadgeTone.neutral,
                titulo: a.label,
                onTap: a.onTap,
              ),
          ],
        ),
        if (versionVisible case final v?) ...[
          const SizedBox(height: MySpacing.lg),
          Text('Versión $v', style: MyType.bodySm.copyWith(color: MyColors.secondary)),
        ],
      ],
    );
  }
}
