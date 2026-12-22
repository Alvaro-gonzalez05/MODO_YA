import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'widgets/pedido.dart';

/// Inicio del local: el interruptor de abierto y dos listas, **Nuevos** (para
/// aceptar) y **En curso** (lo que está en la cocina).
///
/// Lo que ya salió de la cocina no está acá: al tocar "Listo" el pedido se va
/// y se sigue en Pedidos. Lo que va a cobrar tampoco: es de Dinero, porque
/// Carolina elige cada cuánto le paga a cada local. El inicio es lo que el
/// local deja abierto mientras cocina, y cada cosa de más lo distraía.
class InicioComercioPage extends ConsumerWidget {
  const InicioComercioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comercio = ref.watch(comercioActualProvider).value;
    final pedidosAsync = ref.watch(pedidosDelComercioProvider);
    final envios = ref.watch(enviosDelComercioProvider).value ?? const <Envio>[];
    final hoy = DateTime.now();

    final estado = comercio == null ? const SizedBox() : _EstadoLocal(comercio: comercio);
    final cadeteria = _Cadeteria(comercio: comercio);

    final listas = MyAsync(
      valor: pedidosAsync,
      onReintentar: () => ref.invalidate(pedidosDelComercioProvider),
      datos: (pedidos) {
        // Arriba lo más urgente: el nuevo al que menos tiempo le queda y el que
        // está más cerca de salir.
        final nuevos = pedidos.where((p) => p.estado == EstadoPedido.pagado).toList()
          ..sort((a, b) => a.respondeAntesDe!.compareTo(b.respondeAntesDe!));
        final enCurso = pedidos.where((p) => p.estado.enCocina).toList()
          ..sort((a, b) => (a.listoEstimadoEn ?? a.creadoEn).compareTo(b.listoEstimadoEn ?? b.creadoEn));
        Envio? envioDe(Pedido p) => envios.where((e) => e.id == p.envioId).firstOrNull;

        final columnaNuevos = _Lista(
          titulo: 'Nuevos',
          cantidad: nuevos.length,
          urgente: true,
          vacio: (Symbols.notifications, 'Sin pedidos nuevos. Cuando entre uno, suena y aparece acá.'),
          children: [for (final p in nuevos) TarjetaNuevo(key: ValueKey(p.id), pedido: p)],
        );
        final columnaEnCurso = _Lista(
          titulo: 'En curso',
          cantidad: enCurso.length,
          vacio: (Symbols.skillet, 'Nada en la cocina.'),
          children: [for (final p in enCurso) TarjetaEnCurso(key: ValueKey(p.id), pedido: p, envio: envioDe(p))],
        );

        if (context.esMovil) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [columnaNuevos, const SizedBox(height: MySpacing.xl), columnaEnCurso],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: columnaNuevos),
            const SizedBox(width: MySpacing.lg),
            Expanded(child: columnaEnCurso),
          ],
        );
      },
    );

    return MyPagina(
      rotulo: DateFormat("EEEE d 'de' MMMM", 'es_AR').format(hoy),
      titulo: comercio == null ? 'Mi local' : 'Hola, ${comercio.nombre}',
      onRefresh: () async {
        ref.invalidate(comercioActualProvider);
        ref.invalidate(pedidosDelComercioProvider);
      },
      // Abrir el local es lo primero que se toca: va en la cabecera.
      enCabecera: estado,
      children: [
        listas,
        const SizedBox(height: MySpacing.xl),
        cadeteria,
      ],
    );
  }
}

/// Una de las dos listas del inicio, con su contador. El de Nuevos se pone
/// rojo cuando hay alguno: es lo único con un reloj corriendo.
class _Lista extends StatelessWidget {
  const _Lista({
    required this.titulo,
    required this.cantidad,
    required this.vacio,
    required this.children,
    this.urgente = false,
  });

  final String titulo;
  final int cantidad;
  final (IconData, String) vacio;
  final List<Widget> children;
  final bool urgente;

  @override
  Widget build(BuildContext context) {
    final rojo = urgente && cantidad > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(titulo, style: MyType.headlineMd),
            const SizedBox(width: MySpacing.xs),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
              decoration: BoxDecoration(
                color: rojo ? MyColors.error : MyColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(MyRadius.full),
              ),
              child: Text('$cantidad', style: MyType.labelLg.copyWith(color: rojo ? MyColors.onError : MyColors.onSurface)),
            ),
          ],
        ),
        const SizedBox(height: MySpacing.sm),
        if (children.isEmpty)
          Container(
            padding: const EdgeInsets.all(MySpacing.md),
            decoration: BoxDecoration(
              border: Border.all(color: MyColors.outlineVariant, width: 2),
              borderRadius: BorderRadius.circular(MyRadius.card),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: MyColors.primaryFixed, shape: BoxShape.circle),
                  child: Icon(vacio.$1, size: 22, color: MyColors.onPrimaryFixed),
                ),
                const SizedBox(width: MySpacing.sm),
                Expanded(child: Text(vacio.$2, style: MyType.bodyMd.copyWith(color: MyColors.secondary))),
              ],
            ),
          )
        else
          // Al aceptar o tocar Listo la lista cambia de alto sin saltar.
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final c in children) ...[c, const SizedBox(height: MySpacing.sm)],
              ],
            ),
          ),
      ],
    );
  }
}

/// Pedir un rider para lo que entra por teléfono o WhatsApp. Va al pie: se
/// usa, pero no mientras hay pedidos de la app esperando.
class _Cadeteria extends StatelessWidget {
  const _Cadeteria({required this.comercio});

  final Comercio? comercio;

  @override
  Widget build(BuildContext context) {
    final puede = comercio?.puedePedirEnvios ?? false;
    const oscuro = Color(0xFF17150C);

    return Container(
      padding: const EdgeInsets.all(MySpacing.md),
      decoration: BoxDecoration(color: oscuro, borderRadius: BorderRadius.circular(MyRadius.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(MySpacing.sm),
                decoration: BoxDecoration(color: MyColors.primary, shape: BoxShape.circle),
                child: Icon(Symbols.sports_motorsports, color: MyColors.onPrimary, fill: 1),
              ),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pedir un rider', style: MyType.headlineSm.copyWith(color: Colors.white)),
                    Text(
                      'Para pedidos por teléfono o WhatsApp',
                      style: MyType.bodySm.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MySpacing.xs),
              FilledButton(
                onPressed: puede ? () => context.go('/local/envios/nuevo') : null,
                style: FilledButton.styleFrom(
                  backgroundColor: MyColors.primary,
                  foregroundColor: MyColors.onPrimary,
                  disabledBackgroundColor: Colors.white24,
                  minimumSize: const Size(0, 44),
                ),
                child: const Text('Pedir'),
              ),
            ],
          ),
          if (comercio != null && !comercio!.direccion.tieneCoordenadas)
            Padding(
              padding: const EdgeInsets.only(top: MySpacing.xs),
              child: Text(
                'Primero marcá la ubicación del local en "Mi local".',
                style: MyType.bodySm.copyWith(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

/// Abierto / pausado, con el interruptor a mano: es lo que más se toca en un
/// día de mucho trabajo.
class _EstadoLocal extends ConsumerWidget {
  const _EstadoLocal({required this.comercio});

  final Comercio comercio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sin horarios cargados la base no lo deja abrir nunca (0082): hay que
    // decirlo así, y no "fuera de tu horario", que hacía esperar un turno que
    // no existe.
    final sinHorarios = ref.watch(horariosProvider(comercio.id)).value?.isEmpty ?? false;
    if (!comercio.abierto && sinHorarios) {
      // Oscura y no amarilla: va sobre la cabecera amarilla y tiene que resaltar.
      const tinta = Colors.white;
      return MyCard(
        color: const Color(0xFF141416),
        shadows: const [],
        padding: const EdgeInsets.all(MySpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Symbols.schedule, color: tinta),
                const SizedBox(width: MySpacing.xs),
                Expanded(
                  child: Text('Cargá tus horarios para poder abrir', style: MyType.headlineSm.copyWith(color: tinta)),
                ),
              ],
            ),
            const SizedBox(height: MySpacing.xxs),
            Text(
              'Sin horarios los clientes te ven cerrado y no te pueden pedir.',
              style: MyType.bodySm.copyWith(color: const Color(0xFFCFCBBD)),
            ),
            const SizedBox(height: MySpacing.sm),
            MyBoton(
              label: 'Cargar horarios',
              icon: Symbols.schedule,
              onPressed: () => context.go('/local/cuenta/horarios'),
            ),
          ],
        ),
      );
    }
    return MyCard(
      shadows: const [],
      padding: const EdgeInsets.all(MySpacing.md),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: comercio.abierto
                  ? MyColors.success
                  : (comercio.enHorario ? MyColors.error : MyColors.outline),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(comercio.abierto ? 'Abierto' : 'Cerrado', style: MyType.headlineSm),
                Text(
                  comercio.abierto
                      ? 'Recibís pedidos. Se cierra solo cuando termina tu horario'
                      : comercio.enHorario
                          ? 'Abrilo para que los clientes te puedan pedir'
                          : 'Fuera de tu horario: vas a poder abrir cuando empiece',
                  style: MyType.bodySm.copyWith(color: MyColors.secondary),
                ),
              ],
            ),
          ),
          MyInterruptor(
            valor: comercio.aceptaPedidos,
            onChanged: (v) async {
              try {
                await ref.read(comerciosRepositoryProvider).actualizar(comercio.id, aceptaPedidos: v);
                ref.invalidate(comercioActualProvider);
              } catch (e) {
                if (context.mounted) mostrarError(context, e);
                rethrow;
              }
            },
          ),
        ],
      ),
    );
  }
}
