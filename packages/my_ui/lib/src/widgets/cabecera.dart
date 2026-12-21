import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens.dart';
import '../typography.dart';
import 'animaciones.dart';
import 'controls.dart';
import 'responsive.dart';

/// Pone la cabecera amarilla del login en todas las `MyPagina` que tenga
/// debajo, solo en el celular.
///
/// Va una sola vez en el contenedor de la sección (hoy, el del cliente) en vez
/// de ser un parámetro de cada pantalla: así ninguna queda despareja, y el
/// local, la administración y el rider siguen con la suya.
class MyConCabeceraAmarilla extends InheritedWidget {
  const MyConCabeceraAmarilla({super.key, required super.child});

  static bool de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MyConCabeceraAmarilla>() != null && context.esMovil;

  @override
  bool updateShouldNotify(MyConCabeceraAmarilla oldWidget) => false;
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
                    MySpacing.screenEdge,
                    arriba + MySpacing.md,
                    MySpacing.screenEdge,
                    MySpacing.lg,
                  ),
                  child: cabecera,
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
                      MySpacing.screenEdge,
                      MySpacing.lg,
                      MySpacing.screenEdge,
                      conDock ? MySpacing.dockClearance + MySpacing.md : MySpacing.xl,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: anchoMaximo),
                        child: MyApareceEn(child: child),
                      ),
                    ),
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
  const MyTituloAmarillo({super.key, required this.titulo, this.bajada, this.volver});

  final String titulo;
  final String? bajada;
  final VoidCallback? volver;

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
      ],
    );
  }
}
