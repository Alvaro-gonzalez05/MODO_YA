import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_ui/my_ui.dart';

/// Cabecera de marca con el panel de acceso adaptado al tema y al alto disponible.
class PantallaAcceso extends StatelessWidget {
  const PantallaAcceso({
    super.key,
    required this.bajada,
    required this.contenido,
    this.pie,
    this.volver,
  });

  final String bajada;
  final Widget contenido;
  final Widget? pie;
  final VoidCallback? volver;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final teclado = MediaQuery.viewInsetsOf(context).bottom > 0;
    final margenInferior = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: colores.surface,
        systemNavigationBarIconBrightness: colores.brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colores.primary,
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, limites) {
              final compacto = limites.maxHeight < 700 || limites.maxWidth < 400;
              final altoCabecera = teclado ? 108.0 : (compacto ? 142.0 : 188.0);
              final altoPanel = math.max(0.0, limites.maxHeight - altoCabecera);
              final relleno = EdgeInsets.fromLTRB(
                MySpacing.screenEdge,
                compacto ? MySpacing.md : MySpacing.xl,
                MySpacing.screenEdge,
                (compacto ? MySpacing.sm : MySpacing.lg) + margenInferior,
              );

              return SingleChildScrollView(
                primary: false,
                physics: const ClampingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: altoCabecera,
                      child: Stack(
                        children: [
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 52,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  MyLogoMark(
                                    size: teclado ? 58 : (compacto ? 88 : 112),
                                  ),
                                  const SizedBox(height: MySpacing.xxs),
                                  Flexible(
                                    child: Text(
                                      bajada,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: MyType.bodySm.copyWith(
                                        color: colores.onPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (volver != null)
                            Positioned(
                              left: MySpacing.xs,
                              top: MySpacing.xxs,
                              child: IconButton(
                                tooltip: 'Volver',
                                onPressed: volver,
                                color: colores.onPrimary,
                                icon: const Icon(Symbols.arrow_back),
                              ),
                            ),
                          const Positioned(
                            right: MySpacing.xs,
                            top: MySpacing.xxs,
                            child: _TemaAcceso(),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      constraints: BoxConstraints(minHeight: altoPanel),
                      decoration: BoxDecoration(
                        color: colores.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(MyRadius.hero),
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Padding(
                            padding: relleno,
                            // El panel ocupa el alto de la pantalla; solo crece si
                            // el teclado, un error o un texto ampliado lo requieren.
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: math.max(
                                  0.0,
                                  altoPanel - relleno.vertical,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisAlignment: pie == null
                                    ? MainAxisAlignment.start
                                    : MainAxisAlignment.spaceBetween,
                                children: [
                                  contenido,
                                  if (pie != null)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: MySpacing.sm,
                                      ),
                                      child: pie,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// También se puede volver a activar el tema del sistema antes de iniciar sesión.
class _TemaAcceso extends ConsumerWidget {
  const _TemaAcceso();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modo = ref.watch(temaProvider);
    final colores = Theme.of(context).colorScheme;
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Apariencia de la app',
      initialValue: modo,
      onSelected: ref.read(temaProvider.notifier).cambiar,
      icon: Icon(Symbols.brightness_auto, color: colores.onPrimary),
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: ThemeMode.system,
          checked: modo == ThemeMode.system,
          child: const Text('Según el sistema'),
        ),
        CheckedPopupMenuItem(
          value: ThemeMode.light,
          checked: modo == ThemeMode.light,
          child: const Text('Modo claro'),
        ),
        CheckedPopupMenuItem(
          value: ThemeMode.dark,
          checked: modo == ThemeMode.dark,
          child: const Text('Modo oscuro'),
        ),
      ],
    );
  }
}
