import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens.dart';
import '../typography.dart';
import 'animaciones.dart';
import 'controls.dart';
import 'responsive.dart';

/// Pone la cabecera amarilla del login en todas las `MyPagina` que tenga
/// debajo.
///
/// Va una sola vez en el contenedor de la sección (el del cliente y el del
/// local) en vez de ser un parámetro de cada pantalla: así ninguna queda
/// despareja, y la administración y el rider siguen con la suya.
class MyConCabeceraAmarilla extends InheritedWidget {
  const MyConCabeceraAmarilla({
    super.key,
    required super.child,
    this.enCompu = false,
    this.conRotulo = false,
    this.botones,
  });

  /// Lo que va a la derecha del título en todas las pantallas de la sección
  /// (los reclamos y los avisos de la administración).
  final Widget? botones;

  /// El cliente la usa solo en el celular. El local también en la compu: es
  /// donde más trabaja.
  final bool enCompu;

  /// El rótulo chico arriba del título ("CATÁLOGO", la fecha), como en el
  /// diseño del panel del local. El cliente no lo usa.
  final bool conRotulo;

  static MyConCabeceraAmarilla? _de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MyConCabeceraAmarilla>();

  static bool de(BuildContext context) {
    final w = _de(context);
    return w != null && (w.enCompu || context.esMovil);
  }

  static bool conRotuloEn(BuildContext context) => _de(context)?.conRotulo ?? false;

  static Widget? botonesEn(BuildContext context) => _de(context)?.botones;

  @override
  bool updateShouldNotify(MyConCabeceraAmarilla oldWidget) =>
      oldWidget.enCompu != enCompu || oldWidget.conRotulo != conRotulo || oldWidget.botones != botones;
}

/// Pantalla con la cabecera amarilla y el contenido en un panel que sube con
/// las esquinas redondeadas, como el login y el registro.
class MyPantallaAmarilla extends StatelessWidget {
  const MyPantallaAmarilla({
    super.key,
    required this.cabecera,
    required this.child,
    this.anchoMaximo = 1440,
    this.conDock = false,
    this.onRefresh,
    this.controller,
  });

  final Widget cabecera;
  final Widget child;
  final double anchoMaximo;
  final bool conDock;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    final borde = context.esMovil ? MySpacing.screenEdge : MySpacing.xxl;
    // La cabecera y el panel con el mismo ancho: en una compu grande el título
    // quedaba contra el borde y el contenido centrado.
    Widget medido(Widget hijo) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(constraints: BoxConstraints(maxWidth: anchoMaximo), child: hijo),
        );

    Widget lista = CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: ColoredBox(
            color: MyColors.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    borde,
                    arriba + (context.esMovil ? MySpacing.md : MySpacing.xl),
                    borde,
                    context.esMovil ? MySpacing.lg : MySpacing.xxl,
                  ),
                  child: medido(cabecera),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: MyColors.surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(MyRadius.hero)),
                    // El amarillo de atrás del panel asomaba como una rayita en
                    // el borde de abajo cuando el alto no daba píxeles enteros.
                    boxShadow: [BoxShadow(color: MyColors.surface, offset: const Offset(0, 2))],
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      borde,
                      MySpacing.lg,
                      borde,
                      conDock && context.esMovil ? MySpacing.dockClearance + MySpacing.md : MySpacing.xxl,
                    ),
                    child: medido(MyApareceEn(child: child)),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Con poco contenido, lo que sobra abajo es del color del panel. Un
        // píxel más arriba para que no quede una rayita amarilla en la unión.
        SliverFillRemaining(
          hasScrollBody: false,
          child: Transform.translate(
            offset: const Offset(0, -1),
            child: ColoredBox(color: MyColors.surface, child: const SizedBox.expand()),
          ),
        ),
      ],
    );
    if (onRefresh != null) {
      lista = RefreshIndicator(
        onRefresh: onRefresh!,
        color: MyColors.onPrimary,
        backgroundColor: MyColors.primary,
        edgeOffset: arriba,
        child: lista,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // La hora y la batería van en negro: sobre el amarillo el blanco no se lee.
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: DecoratedBox(
        // Mitad y mitad: al estirar la lista de más, arriba se ve amarillo y
        // abajo el fondo de la app.
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.5, 0.5],
            colors: [MyColors.primary, MyColors.surface],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: lista),
            // La franja de la hora queda amarilla al bajar, para que el
            // contenido no se le pise por detrás.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: arriba,
              child: ColoredBox(color: MyColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flecha, título y bajada, en negro sobre el amarillo.
class MyTituloAmarillo extends StatelessWidget {
  const MyTituloAmarillo({super.key, required this.titulo, this.bajada, this.volver, this.rotulo, this.botones});

  final String titulo;
  final String? bajada;
  final VoidCallback? volver;

  /// Rótulo chico en mayúsculas arriba del título.
  final String? rotulo;

  /// A la derecha del título.
  final Widget? botones;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (volver != null) ...[
          MyCircleIconButton(
            icon: Symbols.arrow_back,
            onTap: volver,
            background: MyColors.onPrimary.withValues(alpha: 0.08),
            foreground: MyColors.onPrimary,
            shadows: const [],
          ),
          const SizedBox(width: MySpacing.sm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (rotulo != null && rotulo!.isNotEmpty)
                Text(
                  rotulo!.toUpperCase(),
                  style: MyType.labelSm.copyWith(
                    color: MyColors.onPrimary.withValues(alpha: 0.8),
                    letterSpacing: 0.6,
                  ),
                ),
              Text(
                titulo,
                style: MyType.headlineLg.copyWith(color: MyColors.onPrimary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (bajada != null && bajada!.isNotEmpty)
                Text(
                  bajada!,
                  style: MyType.bodyMd.copyWith(color: MyColors.onPrimary.withValues(alpha: 0.82)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        if (botones != null) ...[const SizedBox(width: MySpacing.xs), botones!],
      ],
    );
  }
}
