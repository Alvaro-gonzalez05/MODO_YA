import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

/// Los mandados que pidió el cliente, en vivo.
class MisMandadosPage extends ConsumerWidget {
  const MisMandadosPage({super.key});

  Future<void> _cancelar(BuildContext context, WidgetRef ref, Envio e) async {
    final ok = await confirmar(
      context,
      titulo: 'Cancelar el mandado',
      mensaje: e.esperaElPago
          ? 'Todavía no lo pagaste: no se te cobra nada.'
          : 'Dejamos de buscarte un rider y te devolvemos los ${Formato.pesos(e.total)} a la tarjeta.',
      aceptar: 'Cancelar el mandado',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await ref.read(enviosRepositoryProvider).cancelar(e.id, 'Lo canceló el cliente');
      ref.invalidate(misMandadosProvider);
    } catch (err) {
      if (context.mounted) mostrarError(context, err);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mandados = ref.watch(misMandadosProvider);

    return MyPagina(
      rotulo: 'Mandados',
      titulo: 'Mis mandados',
      bajada: 'Un rider retira y lleva por vos',
      anchoMaximo: 700,
      onRefresh: () async => ref.invalidate(misMandadosProvider),
      children: [
        MyAsync(
          valor: mandados,
          onReintentar: () => ref.invalidate(misMandadosProvider),
          cargando: const Column(
            children: [
              MyHueso(alto: 52, radio: MyRadius.full),
              SizedBox(height: MySpacing.lg),
              MyHueso(alto: 220, radio: MyRadius.card),
            ],
          ),
          datos: (lista) {
            // Un solo botón: antes, con la lista vacía, "Pedir un rider"
            // aparecía arriba y otra vez en el medio.
            final pedir = MyBoton(
              label: 'Pedir un rider',
              icon: Symbols.add,
              onPressed: () => context.go('/cliente/mandados/nuevo'),
            );
            if (lista.isEmpty) {
              return MyEmptyState(
                icon: Symbols.sports_motorsports,
                title: 'Todavía no pediste ningún mandado',
                message: 'Sirve para que un rider te retire algo de un lado y '
                    'te lo lleve a otro: un sobre, algo que dejaste pago, la ropa.',
                action: pedir,
              );
            }
            final enCurso = lista.where((e) => !e.estado.esFinal).toList();
            final anteriores = lista.where((e) => e.estado.esFinal).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 52, child: pedir),
                if (enCurso.isNotEmpty) ...[
                  const SizedBox(height: MySpacing.lg),
                  const MySectionHeader(title: 'En curso'),
                  for (final e in enCurso) ...[
                    const SizedBox(height: MySpacing.sm),
                    _EnCurso(envio: e, onCancelar: () => _cancelar(context, ref, e)),
                  ],
                ],
                if (anteriores.isNotEmpty) ...[
                  const SizedBox(height: MySpacing.lg),
                  const MySectionHeader(title: 'Anteriores'),
                  for (final e in anteriores) _Anterior(envio: e),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Un mandado en marcha: si falta pagarlo, por qué paso va y el código para
/// recibirlo.
class _EnCurso extends StatelessWidget {
  const _EnCurso({required this.envio, required this.onCancelar});

  final Envio envio;
  final VoidCallback onCancelar;

  @override
  Widget build(BuildContext context) {
    final e = envio;
    // Una vez que el rider lo retiró, el paquete ya está en viaje: cancelar ahí
    // lo dejaba sin cobrar el viaje hecho. La base lo rechaza desde 0079.
    final cancelable = e.estado != EstadoEnvio.retirado && e.estado != EstadoEnvio.enCamino;
    final gris = MyType.bodySm.copyWith(color: MyColors.secondary);

    return MyCard(
      padding: const EdgeInsets.all(MySpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const MyIconoCaja(Symbols.sports_motorsports, circular: true),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.esperaElPago
                          ? 'Falta pagarlo'
                          : e.repartidorNombre == null
                              ? 'Buscando rider…'
                              : 'Lo lleva ${e.repartidorNombre}',
                      style: MyType.headlineSm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(e.codigo, style: gris),
                  ],
                ),
              ),
              const SizedBox(width: MySpacing.xs),
              MyPrecio(precio: Formato.pesos(e.total)),
            ],
          ),
          const SizedBox(height: MySpacing.sm),
          if ((e.origen.referencia ?? '').isNotEmpty)
            _Tramo(icono: Symbols.inventory_2, texto: e.origen.referencia!),
          _Tramo(icono: Symbols.location_on, texto: 'Retira en ${e.origen.calle}'),
          _Tramo(icono: Symbols.home_pin, texto: 'Lleva a ${e.destino.calle}'),
          const SizedBox(height: MySpacing.sm),
          if (e.esperaElPago)
            MyBoton(
              label: 'Pagar ${Formato.pesos(e.total)}',
              icon: Symbols.credit_card,
              onPressed: () => context.go('/cliente/mandados/pagar/${e.id}'),
            )
          else
            _Pasos(estado: e.estado),
          // Sin el código el rider no puede cerrar la entrega: confirmar_entrega
          // lo exige. Lo dicta el cliente o quien reciba en su nombre.
          if (e.codigoEntrega != null) ...[
            const SizedBox(height: MySpacing.sm),
            MyCard(
              color: MyColors.primaryFixed,
              shadows: const [],
              padding: const EdgeInsets.all(MySpacing.sm),
              child: Column(
                children: [
                  const MyOverline('Código de entrega'),
                  const SizedBox(height: MySpacing.xs),
                  SelectableText(
                    e.codigoEntrega!.split('').join('  '),
                    style: MyType.displayLg.copyWith(color: MyColors.onPrimaryFixed),
                  ),
                  Text(
                    'Dictáselo al rider cuando te lo entregue. Si lo recibe otra '
                    'persona, pasáselo antes.',
                    style: MyType.bodySm.copyWith(color: MyColors.onPrimaryFixed),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
          if (cancelable) ...[
            const SizedBox(height: MySpacing.xs),
            Center(
              child: MyBoton(
                label: 'Cancelar el mandado',
                icon: Symbols.close,
                tipo: MyBotonTipo.texto,
                onPressed: onCancelar,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Los pasos del rider, uno abajo del otro. El actual late.
class _Pasos extends StatelessWidget {
  const _Pasos({required this.estado});

  final EstadoEnvio estado;

  static const _nombres = [
    'Buscando rider',
    'Va a retirarlo',
    'Está en el lugar',
    'Ya lo retiró',
    'En camino',
  ];

  @override
  Widget build(BuildContext context) {
    final actual = switch (estado) {
      EstadoEnvio.asignado => 1,
      EstadoEnvio.enLocal => 2,
      EstadoEnvio.retirado => 3,
      EstadoEnvio.enCamino => 4,
      _ => 0,
    };
    Color linea(int hasta) => hasta == 0 || hasta == _nombres.length
        ? Colors.transparent
        : hasta <= actual
            ? MyColors.primary
            : MyColors.outlineVariant;

    return Column(
      children: [
        for (final (i, nombre) in _nombres.indexed)
          SizedBox(
            height: 38,
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        children: [
                          for (final mitad in [i, i + 1])
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 260),
                                width: 3,
                                color: linea(mitad),
                              ),
                            ),
                        ],
                      ),
                      if (i == actual) const MyPulso(size: 13),
                      MyPasoCirculo(
                        activo: i <= actual,
                        icon: i < actual ? Symbols.check : Symbols.circle,
                        size: 24,
                        iconSize: 14,
                        colorActivo: MyColors.primary,
                        colorInactivo: MyColors.outlineVariant,
                        iconoActivo: MyColors.onPrimary,
                        iconoInactivo: MyColors.secondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: MySpacing.sm),
                Expanded(
                  child: Text(
                    nombre,
                    style: i == actual
                        ? MyType.labelLg
                        : MyType.bodyMd.copyWith(color: i < actual ? MyColors.onSurface : MyColors.secondary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Un mandado que ya terminó, en un renglón.
class _Anterior extends StatelessWidget {
  const _Anterior({required this.envio});

  final Envio envio;

  @override
  Widget build(BuildContext context) {
    final e = envio;
    final gris = MyType.bodySm.copyWith(color: MyColors.secondary);
    final que = e.origen.referencia ?? '';
    final entregado = e.estado == EstadoEnvio.entregado;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: MySpacing.sm),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: MyColors.outlineVariant))),
      child: Row(
        children: [
          MyIconoCaja(
            entregado ? Symbols.check : Symbols.close,
            circular: true,
            fondo: entregado ? MyColors.successContainer : MyColors.surfaceContainer,
            color: entregado ? MyColors.onSuccessContainer : MyColors.secondary,
          ),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(que.isEmpty ? e.codigo : que, style: MyType.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  '${e.origen.calle} → ${e.destino.calle}',
                  style: gris,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text('${e.estado.label} · ${Formato.fechaCorta(e.creadoEn)}', style: gris),
                // Si lo cerró el reloj, acá dice por qué y que la plata vuelve.
                if (e.estado == EstadoEnvio.cancelado && (e.motivoCancelacion ?? '').isNotEmpty)
                  Text(e.motivoCancelacion!, style: gris),
              ],
            ),
          ),
          const SizedBox(width: MySpacing.xs),
          if (entregado) Text(Formato.pesos(e.total), style: MyType.labelLg),
        ],
      ),
    );
  }
}

class _Tramo extends StatelessWidget {
  const _Tramo({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MySpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 18, color: MyColors.outline),
          const SizedBox(width: MySpacing.xs),
          Expanded(child: Text(texto, style: MyType.bodySm)),
        ],
      ),
    );
  }
}
