import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'piezas.dart';
import 'reclamos_page.dart';

/// Los botones de la cabecera del panel: reclamos, avisos y (en el celular)
/// ajustes. Están en todas las pantallas.
///
/// Un reclamo no abre un cartel ni tapa nada: es un número en un botón. Carolina
/// lo ve esté donde esté y entra cuando puede.
class BotonesDelPanel extends ConsumerWidget {
  const BotonesDelPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reclamos = ref.watch(reclamosSinResolverProvider);
    final avisos = (ref.watch(avisosDelPanelProvider).value ?? const <AvisoDelPanel>[]).where((a) => !a.leido).length;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Boton(
          icono: Symbols.support_agent,
          rotulo: 'Reclamos',
          cuantos: reclamos,
          onTap: () => mostrarReclamos(context),
        ),
        const SizedBox(width: 6),
        _Boton(
          icono: Symbols.notifications,
          rotulo: 'Avisos',
          cuantos: avisos,
          onTap: () => mostrarAvisosDelPanel(context),
        ),
        if (context.esMovil) ...[
          const SizedBox(width: 6),
          _Boton(icono: Symbols.settings, rotulo: 'Ajustes', onTap: () => context.go('/admin/ajustes')),
        ],
      ],
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton({required this.icono, required this.rotulo, required this.onTap, this.cuantos = 0});

  final IconData icono;
  final String rotulo;
  final int cuantos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: rotulo,
        child: Semantics(
          button: true,
          label: cuantos == 0 ? rotulo : '$rotulo, $cuantos sin ver',
          excludeSemantics: true,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              MyCircleIconButton(
                icon: icono,
                onTap: onTap,
                background: MyColors.surfaceContainerLowest,
                foreground: MyColors.onSurface,
                shadows: const [],
              ),
              if (cuantos > 0)
                Positioned(
                  top: -3,
                  right: -3,
                  // Salta cuando cambia el número: llega algo y se nota, sin
                  // tapar lo que se está haciendo.
                  child: IgnorePointer(
                    child: MyPop(
                      disparador: cuantos,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: MyColors.error,
                          borderRadius: BorderRadius.circular(MyRadius.full),
                          border: Border.all(color: MyColors.primary, width: 2),
                        ),
                        child: Text(
                          cuantos > 9 ? '9+' : '$cuantos',
                          style: MyType.labelSm.copyWith(color: MyColors.onError, height: 1),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// La campanita del panel: lo mismo que sonó en el celular, por si se lo pasó.
Future<void> mostrarAvisosDelPanel(BuildContext context) =>
    mostrarHojaLateral(context, titulo: 'Avisos', builder: (_) => const _Avisos());

class _Avisos extends ConsumerStatefulWidget {
  const _Avisos();

  @override
  ConsumerState<_Avisos> createState() => _AvisosState();
}

class _AvisosState extends ConsumerState<_Avisos> {
  /// Los que estaban sin leer al abrir. Se marcan leídos enseguida, pero
  /// mientras está mirando siguen con el punto: si no, se borraba antes de que
  /// alcanzara a ver cuáles eran nuevos.
  Set<String>? _nuevos;

  Future<void> _marcar() async {
    try {
      await ref.read(panelRepositoryProvider).leerAvisos();
      if (mounted) ref.invalidate(avisosDelPanelProvider);
    } catch (_) {
      // Que no se puedan marcar no tiene que impedir leerlos.
    }
  }

  /// Uno, o todos si no se dice cuál.
  Future<void> _borrar([String? id]) async {
    try {
      await ref.read(panelRepositoryProvider).borrarAvisos(id);
      ref.invalidate(avisosDelPanelProvider);
    } catch (e) {
      if (mounted) mostrarError(context, e);
      rethrow;
    }
  }

  Future<void> _borrarTodos() async {
    final ok = await confirmar(
      context,
      titulo: 'Borrar todos los avisos',
      mensaje: 'Se van de la campanita. Lo que haya para resolver sigue en el inicio.',
      aceptar: 'Borrar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await _borrar();
    } catch (_) {
      // Ya se mostró.
    }
  }

  @override
  Widget build(BuildContext context) => MyAsync(
        valor: ref.watch(avisosDelPanelProvider),
        onReintentar: () => ref.invalidate(avisosDelPanelProvider),
        datos: (lista) {
          if (_nuevos == null) {
            _nuevos = {for (final a in lista) if (!a.leido) a.id};
            if (_nuevos!.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _marcar());
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CabeceraFicha('Avisos', detalle: 'Los de esta semana'),
              if (lista.isEmpty)
                const TodoBien('No hay avisos.')
              else
                ListaPanel(
                  dosColumnas: false,
                  children: [
                    for (final a in lista)
                      MyBorrable(
                        key: ValueKey(a.id),
                        alBorrar: () => _borrar(a.id),
                        child: FilaPanel(
                          derecha: const MyBotonBorrar(),
                          icono: switch (a.tipo) {
                            'reclamo' => Symbols.support_agent,
                            'web' => Symbols.language,
                            'solicitud' => Symbols.person_add,
                            'sin_aceptar' => Symbols.timer,
                            'documento' => Symbols.badge,
                            'abandono' => Symbols.person_off,
                            'devolucion' => Symbols.undo,
                            _ => Symbols.notifications,
                          },
                          tono: _nuevos!.contains(a.id) ? MyBadgeTone.ember : MyBadgeTone.neutral,
                          titulo: a.titulo,
                          detalle: '${a.cuerpo} · ${Formato.haceCuanto(a.creadoEn)}',
                          onTap: a.ruta == null
                              ? null
                              : () {
                                  final router = GoRouter.of(context);
                                  Navigator.of(context).pop();
                                  router.go(a.ruta!);
                                },
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: MySpacing.sm),
              if (lista.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: MyBoton(
                    label: 'Borrar todos',
                    icon: Symbols.delete,
                    tipo: MyBotonTipo.texto,
                    onPressed: _borrarTodos,
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: MyBoton(
                  label: 'Elegir qué me suena en el celular',
                  icon: Symbols.tune,
                  tipo: MyBotonTipo.texto,
                  onPressed: () => mostrarQueMeAvisa(context),
                ),
              ),
            ],
          );
        },
      );
}

/// Qué le suena en el celular a la administración. Lo apagado queda igual en la
/// campanita.
Future<void> mostrarQueMeAvisa(BuildContext context) =>
    mostrarHojaLateral(context, titulo: 'Avisos', builder: (_) => const _QueMeAvisa());

class _QueMeAvisa extends ConsumerWidget {
  const _QueMeAvisa();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MyAsync(
        valor: ref.watch(avisosApagadosProvider),
        onReintentar: () => ref.invalidate(avisosApagadosProvider),
        datos: (apagados) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CabeceraFicha('Qué me suena en el celular', detalle: 'Lo que apagues queda igual en la campanita.'),
            for (final t in TipoDeAviso.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: MySpacing.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(t.rotulo, style: MyType.labelLg)),
                    MyInterruptor(
                      valor: !apagados.contains(t.wire),
                      onChanged: (v) async {
                        try {
                          await ref.read(panelRepositoryProvider).prenderAviso(t, v);
                          ref.invalidate(avisosApagadosProvider);
                        } catch (e) {
                          if (context.mounted) mostrarError(context, e);
                          rethrow;
                        }
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}
