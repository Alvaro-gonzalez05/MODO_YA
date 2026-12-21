import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'presentacion_arranque.dart';

/// Mantiene el fondo de marca mientras se resuelve la sesión. Si la carga falla (sin
/// internet, por ejemplo), muestra el error con opcion de reintentar o salir.
class CargandoPage extends ConsumerWidget {
  const CargandoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionActualProvider);

    if (!sesion.hasError) {
      return Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const FondoArranque(),
            Center(
              child: Transform.translate(
                offset: const Offset(0, 112),
                child: MyCargando(
                  size: 28,
                  padding: EdgeInsets.zero,
                  colorPunto: MyColors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: FondoArranque.color,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(MySpacing.screenEdge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MyLogoMark(size: 168),
                const SizedBox(height: MySpacing.xxl),
                MyApareceEn(
                  child: Column(
                    children: [
                      Text(
                        'No pudimos conectarnos',
                        style: MyType.headlineSm.copyWith(
                          color: MyColors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: MySpacing.xs),
                      Text(
                        '${sesion.error}',
                        textAlign: TextAlign.center,
                        style: MyType.bodySm.copyWith(
                          color: MyColors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: MySpacing.lg),
                      FilledButton.icon(
                        onPressed: () => ref.invalidate(sesionActualProvider),
                        style: FilledButton.styleFrom(
                          backgroundColor: MyColors.onPrimary,
                          foregroundColor: MyColors.primary,
                        ),
                        icon: const Icon(Symbols.refresh, size: 20),
                        label: const Text('Reintentar'),
                      ),
                      const SizedBox(height: MySpacing.sm),
                      TextButton(
                        onPressed: () =>
                            ref.read(authRepositoryProvider).salir(),
                        style: TextButton.styleFrom(
                          foregroundColor: MyColors.onPrimary,
                        ),
                        child: const Text('Cerrar sesión'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
