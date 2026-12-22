import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'widgets/pedido.dart';

/// Los pedidos del día, en una lista. Lo que hay que atender está en el
/// inicio (Nuevos y En curso); acá se busca uno, se ve si ya salió o si se
/// entregó. Tocar uno abre el detalle ([mostrarDetallePedido]).
///
/// Con lugar es una tabla (hora, productos, total, estado). Sin lugar, cada
/// pedido es un renglón con su estado a la derecha.
class PedidosLocalPage extends ConsumerStatefulWidget {
  const PedidosLocalPage({super.key});

  /// Ancho de contenido desde el que entra la tabla.
  static const anchoTabla = 760.0;

  @override
  ConsumerState<PedidosLocalPage> createState() => _PedidosLocalPageState();
}

enum _Filtro {
  todos('Todos'),
  nuevos('Nuevos'),
  cocina('En cocina'),
  calle('En la calle'),
  entregados('Entregados'),
  rechazados('Rechazados');

  const _Filtro(this.label);
  final String label;

  bool incluye(Pedido p) => switch (this) {
        todos => true,
        nuevos => p.estado == EstadoPedido.pagado,
        cocina => p.estado.enCocina,
        calle => p.estado.enLaCalle,
        entregados => p.estado == EstadoPedido.entregado,
        rechazados => p.estado == EstadoPedido.rechazado || p.estado == EstadoPedido.cancelado,
      };
}

class _PedidosLocalPageState extends ConsumerState<PedidosLocalPage> {
  var _filtro = _Filtro.todos;

  @override
  Widget build(BuildContext context) {
    final pedidos = ref.watch(pedidosDelComercioProvider);
    final envios = ref.watch(enviosDelComercioProvider).value ?? const <Envio>[];

    return MyPagina(
      rotulo: 'En vivo',
      titulo: 'Pedidos',
      bajada: 'Todos los de hoy. Tocá uno para ver el detalle.',
      anchoMaximo: 1200,
      children: [
        MyAsync(
          valor: pedidos,
          onReintentar: () => ref.invalidate(pedidosDelComercioProvider),
          datos: (lista) {
            final hoy = DateTime.now();
            bool esDeHoy(DateTime d) => d.year == hoy.year && d.month == hoy.month && d.day == hoy.day;
            // Los de hoy, y los de antes que todavía no se cerraron (uno que
            // entró a las 23:50 sigue en la calle pasada la medianoche).
            final delDia = lista
                .where((p) => p.estado != EstadoPedido.carrito && p.estado != EstadoPedido.pendientePago)
                .where((p) => esDeHoy(p.creadoEn) || !p.estado.esFinal)
                .toList()
              ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
            final visibles = delDia.where(_filtro.incluye).toList();
            String? riderDe(Pedido p) => envios.where((e) => e.id == p.envioId).firstOrNull?.repartidorNombre;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MyFiltros<_Filtro>(
                  seleccionado: _filtro,
                  onChanged: (f) => setState(() => _filtro = f),
                  opciones: [for (final f in _Filtro.values) (f, f.label, delDia.where(f.incluye).length)],
                ),
                const SizedBox(height: MySpacing.md),
                if (visibles.isEmpty)
                  MyCard(
                    child: MyEmptyState(
                      icon: Symbols.receipt_long,
                      title: _filtro == _Filtro.todos ? 'Todavía no hay pedidos hoy' : 'Nada por acá',
                      message: 'Cuando un cliente te haga un pedido, suena y aparece en el inicio.',
                    ),
                  )
                else
                  // Por el ancho que queda y no por el de la ventana: con la
                  // barra lateral, una compu chica deja menos lugar que una tableta.
                  LayoutBuilder(
                    builder: (context, c) {
                      final tabla = c.maxWidth >= PedidosLocalPage.anchoTabla;
                      return MyCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            if (tabla) const _Encabezado(),
                            for (var i = 0; i < visibles.length; i++) ...[
                              if (i > 0 || tabla) Divider(height: 1, color: MyColors.outlineVariant),
                              _Fila(pedido: visibles[i], rider: riderDe(visibles[i]), tabla: tabla),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Cómo se ve el estado en la lista. "En la calle" junta listo y en camino:
/// para la cocina ya salió, esté esperando al rider o yendo al cliente.
(IconData, String, MyBadgeTone) _estado(Pedido p) => switch (p.estado) {
      EstadoPedido.pagado => (Symbols.notifications_active, 'Nuevo', MyBadgeTone.danger),
      EstadoPedido.aceptado || EstadoPedido.enPreparacion => (Symbols.skillet, 'En cocina', MyBadgeTone.ember),
      EstadoPedido.listo || EstadoPedido.enCamino => (Symbols.near_me, 'En la calle', MyBadgeTone.info),
      EstadoPedido.entregado => (Symbols.check, 'Entregado', MyBadgeTone.success),
      EstadoPedido.rechazado => (Symbols.close, 'Rechazado', MyBadgeTone.neutral),
      EstadoPedido.cancelado => (Symbols.close, 'Cancelado', MyBadgeTone.neutral),
      _ => (Symbols.receipt_long, p.estado.label, MyBadgeTone.neutral),
    };

const _anchoHora = 64.0;
const _anchoTotal = 110.0;
const _anchoEstado = 190.0;

class _Encabezado extends StatelessWidget {
  const _Encabezado();

  @override
  Widget build(BuildContext context) {
    final estilo = MyType.labelSm.copyWith(color: MyColors.secondary);
    return Padding(
      padding: const EdgeInsets.fromLTRB(MySpacing.md + 40 + MySpacing.sm, MySpacing.sm, MySpacing.md, MySpacing.sm),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('PEDIDO', style: estilo)),
          SizedBox(width: _anchoHora, child: Text('HORA', style: estilo)),
          Expanded(flex: 4, child: Text('PRODUCTOS', style: estilo)),
          SizedBox(width: _anchoTotal, child: Text('TOTAL', style: estilo, textAlign: TextAlign.right)),
          const SizedBox(width: MySpacing.md),
          SizedBox(width: _anchoEstado, child: Text('ESTADO', style: estilo)),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.pedido, required this.rider, required this.tabla});

  final Pedido pedido;
  final String? rider;
  final bool tabla;

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    final (icono, label, tono) = _estado(p);
    final secundario = MyType.bodySm.copyWith(color: MyColors.secondary);
    final quien = '${p.codigo} · ${p.clienteNombre ?? 'Cliente'}';
    final conRider = p.estado.enLaCalle && rider != null ? '$label · $rider' : label;
    final productos = [for (final i in p.items) '${i.cantidad}× ${i.nombreProducto}'].join(' · ');
    // El color dice el estado de un vistazo: rojo lo que espera respuesta,
    // amarillo lo que está en marcha, verde lo entregado.
    final (fondoIcono, tintaIcono) = switch (tono) {
      MyBadgeTone.danger => (MyColors.errorContainer, MyColors.onErrorContainer),
      MyBadgeTone.ember || MyBadgeTone.info => (MyColors.primaryFixed, MyColors.onPrimaryFixed),
      MyBadgeTone.success => (MyColors.successContainer, MyColors.onSuccessContainer),
      _ => (MyColors.surfaceContainerHigh, MyColors.secondary),
    };
    final pastilla = Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(fit: BoxFit.scaleDown, child: MyBadge(conRider, tone: tono, icon: icono)),
    );

    return InkWell(
      onTap: () => mostrarDetallePedido(context, p),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: MySpacing.md, vertical: MySpacing.sm),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: fondoIcono, borderRadius: BorderRadius.circular(MyRadius.md)),
              child: Icon(icono, size: 20, color: tintaIcono),
            ),
            const SizedBox(width: MySpacing.sm),
            if (tabla) ...[
              Expanded(flex: 3, child: Text(quien, style: MyType.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis)),
              SizedBox(width: _anchoHora, child: Text(Formato.hora(p.creadoEn), style: secundario)),
              Expanded(
                flex: 4,
                child: Text(productos, style: secundario, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              SizedBox(
                width: _anchoTotal,
                child: Text(Formato.pesos(p.subtotal), style: MyType.labelLg, textAlign: TextAlign.right),
              ),
              const SizedBox(width: MySpacing.md),
              SizedBox(width: _anchoEstado, child: pastilla),
            ] else ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quien, style: MyType.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('${Formato.hora(p.creadoEn)} · ${Formato.pesos(p.subtotal)}', style: secundario),
                  ],
                ),
              ),
              const SizedBox(width: MySpacing.xs),
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: pastilla),
            ],
          ],
        ),
      ),
    );
  }
}
