import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/estados_ui.dart';
import 'detalle_pedido.dart';

/// Tocar un pedido: si está en curso se sigue en su pantalla (con el mapa y
/// los pasos); si ya terminó, el detalle se abre encima de la lista.
void abrirPedido(BuildContext context, Pedido p) {
  if (p.estado.esFinal) {
    mostrarPedidoTerminado(context, p);
  } else {
    context.go('/cliente/pedidos/${p.id}');
  }
}

/// Pedidos del cliente: los que están en curso arriba, después el historial.
class MisPedidosPage extends ConsumerWidget {
  const MisPedidosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedidos = ref.watch(pedidosDelClienteProvider);

    return MyPagina(
      rotulo: 'Historial',
      titulo: 'Mis pedidos',
      bajada: 'Tocá uno para seguirlo o ver el detalle',
      onRefresh: () => ref.refresh(pedidosDelClienteProvider.future),
      children: [
        MyAsync(
          valor: pedidos,
          onReintentar: () => ref.invalidate(pedidosDelClienteProvider),
          datos: (lista) {
            if (lista.isEmpty) {
              return MyEmptyState(
                icon: Symbols.receipt_long,
                title: 'Todavía no hiciste pedidos',
                message: 'Cuando pidas algo, lo vas a poder seguir desde acá.',
                action: MyBoton(label: 'Ver locales', icon: Symbols.storefront, onPressed: () => context.go('/cliente')),
              );
            }
            final enCurso = lista.where((p) => !p.estado.esFinal).toList();
            final cerrados = lista.where((p) => p.estado.esFinal).toList();

            Widget bloque(String titulo, List<Pedido> ps) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(titulo, style: MyType.headlineMd),
                    const SizedBox(height: MySpacing.sm),
                    if (context.esMovil)
                      for (final p in ps) ...[_Tarjeta(pedido: p), const SizedBox(height: MySpacing.sm)]
                    else
                      MyTabla(
                        columnas: const [
                          MyColumna('Local', flex: 3),
                          MyColumna('Pedido', flex: 2),
                          MyColumna('Total', alDerecha: true),
                          MyColumna('Estado', flex: 2, alDerecha: true),
                        ],
                        filas: [
                          for (final p in ps)
                            MyFila(
                              onTap: () => abrirPedido(context, p),
                              celdas: [
                                MyCeldaDoble(
                                  p.comercioNombre,
                                  inicio: MyImagen(url: p.comercioLogoUrl, ancho: 44, alto: 44, icono: Symbols.storefront),
                                ),
                                MyCeldaDoble(p.codigo, bajada: '${Formato.fechaCorta(p.creadoEn)} ${Formato.hora(p.creadoEn)}'),
                                Text(Formato.pesos(p.total), style: MyType.labelLg),
                                _Estado(pedido: p),
                              ],
                            ),
                        ],
                      ),
                  ],
                );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (enCurso.isNotEmpty) ...[bloque('En curso', enCurso), const SizedBox(height: MySpacing.xl)],
                if (cerrados.isNotEmpty) bloque('Anteriores', cerrados),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Estado extends StatelessWidget {
  const _Estado({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    final e = pedido.estado;
    return MyBadge(
      e == EstadoPedido.pagado ? 'Enviado al local' : e.label,
      tone: e.esFinal ? tonoPedido(e) : MyBadgeTone.ember,
      dot: !e.esFinal,
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    // Los pasos que se ven en el seguimiento, resumidos en una barrita.
    final avance = switch (p.estado) {
      EstadoPedido.aceptado => 1,
      EstadoPedido.enPreparacion || EstadoPedido.listo => 2,
      EstadoPedido.enCamino => 3,
      _ => 0,
    };
    final fila = Row(
      children: [
        MyImagen(url: p.comercioLogoUrl, ancho: 56, alto: 56, icono: Symbols.storefront),
        const SizedBox(width: MySpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.comercioNombre, style: MyType.headlineSm, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                '${p.codigo} · ${Formato.fechaCorta(p.creadoEn)} ${Formato.hora(p.creadoEn)}',
                style: MyType.bodySm.copyWith(color: MyColors.secondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: MySpacing.xxs),
              // La pastilla no achica su texto: en un celular angosto, con
              // "En preparación" y un total largo, se salía de la tarjeta.
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _Estado(pedido: p)),
            ],
          ),
        ),
        const SizedBox(width: MySpacing.xs),
        Text(Formato.pesos(p.total), style: MyType.labelLg),
      ],
    );
    return MyCard(
      padding: const EdgeInsets.all(MySpacing.md),
      onTap: () => abrirPedido(context, p),
      child: p.estado.esFinal
          ? fila
          : Column(
              children: [
                fila,
                const SizedBox(height: MySpacing.sm),
                Row(
                  children: [
                    for (var i = 1; i <= 4; i++) ...[
                      if (i > 1) const SizedBox(width: MySpacing.xs),
                      Expanded(
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: i <= avance ? MyColors.primary : MyColors.outlineVariant,
                            borderRadius: BorderRadius.circular(MyRadius.full),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
    );
  }
}
