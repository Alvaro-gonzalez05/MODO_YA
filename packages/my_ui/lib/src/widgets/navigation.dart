import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens.dart';
import '../typography.dart';
import 'animaciones.dart';
import 'marca.dart';

/// Un destino del dock inferior.
class MyDockItem {
  const MyDockItem({required this.icon, required this.label, this.contador = 0});

  final IconData icon;
  final String label;

  /// Numero en el icono (pedidos nuevos, por cobrar). 0 = nada.
  final int contador;
}

/// Dock de navegacion flotante: capsula blanca suspendida sobre el contenido,
/// con una pastilla amarilla marcando la pestana activa (como la barra
/// inferior de la referencia).
///
/// Va dentro de un `Stack` alineado abajo, no como `bottomNavigationBar`,
/// porque flota por encima del scroll (por eso [MySpacing.dockClearance]
/// al final de cada lista). Entra deslizandose desde abajo al montarse.
class MyDock extends StatelessWidget {
  const MyDock({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    this.conEtiquetas = false,
  });

  final List<MyDockItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  /// Muestra el nombre de todas las secciones, no solo el de la activa, y la
  /// pastilla amarilla se desliza de una a otra. Es para el cliente, que entra
  /// de vez en cuando y no tiene por qué saberse los iconos.
  final bool conEtiquetas;

  @override
  Widget build(BuildContext context) {
    final fila = Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (var i = 0; i < items.length; i++)
          _DockSlot(
            item: items[i],
            active: i == currentIndex,
            conEtiqueta: conEtiquetas,
            onTap: () => onSelect(i),
          ),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(
        left: MySpacing.screenEdge,
        right: MySpacing.screenEdge,
        bottom: MySpacing.dockOffset + MediaQuery.paddingOf(context).bottom,
      ),
      child: MyApareceEn(
        desplazamiento: 32,
        duracion: const Duration(milliseconds: 460),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: MySpacing.xs),
          decoration: BoxDecoration(
            color: MyColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(MyRadius.full),
            border: Border.all(color: MyColors.outlineVariant),
            boxShadow: MyShadows.dock,
          ),
          child: !conEtiquetas
              ? fila
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    // Con -1 no hay ninguna activa y la pastilla no se dibuja.
                    if (currentIndex >= 0) AnimatedAlign(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      alignment: Alignment(items.length < 2 ? 0 : -1 + 2 * currentIndex / (items.length - 1), 0),
                      child: FractionallySizedBox(
                        widthFactor: 1 / items.length,
                        child: Container(
                          height: 54,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: MyColors.primary,
                            borderRadius: BorderRadius.circular(MyRadius.full),
                            boxShadow: MyShadows.glow,
                          ),
                        ),
                      ),
                    ),
                    fila,
                  ],
                ),
        ),
      ),
    );
  }
}

class _DockSlot extends StatelessWidget {
  const _DockSlot({
    required this.item,
    required this.active,
    required this.conEtiqueta,
    required this.onTap,
  });

  final MyDockItem item;
  final bool active;
  final bool conEtiqueta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: item.label,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              height: 52,
              padding: EdgeInsets.symmetric(horizontal: conEtiqueta ? 2 : (active ? 12 : 8)),
              decoration: BoxDecoration(
                color: active && !conEtiqueta ? MyColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(MyRadius.full),
                boxShadow: active && !conEtiqueta ? MyShadows.glow : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    isLabelVisible: item.contador > 0,
                    label: Text('${item.contador}'),
                    backgroundColor: active ? MyColors.dock : MyColors.error,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: active ? 1 : 0),
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.elasticOut,
                      builder: (context, t, hijo) => Transform.scale(scale: 1 + 0.12 * t, child: hijo),
                      child: Icon(
                        item.icon,
                        size: 22,
                        color: active ? MyColors.onPrimary : MyColors.secondary,
                        fill: active ? 1 : 0,
                      ),
                    ),
                  ),
                  if (active || conEtiqueta) ...[
                    const SizedBox(height: 2),
                    // Con cinco botones en un celular angosto el texto no entra
                    // entero: se achica en vez de cortarse ("Res...").
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        style: MyType.labelSm.copyWith(color: active ? MyColors.onPrimary : MyColors.secondary),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra superior de las apps moviles: marca, selector de zona y avatar.
class MyTopBar extends StatelessWidget implements PreferredSizeWidget {
  const MyTopBar({
    super.key,
    this.zona = 'Malargüe, Mza',
    this.onZona,
    this.onPerfil,
    this.trailing,
  });

  final String zona;
  final VoidCallback? onZona;
  final VoidCallback? onPerfil;
  final Widget? trailing;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MyColors.surface,
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: SizedBox(
        height: 64,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: MySpacing.screenEdge),
          child: Row(
            children: [
              const _BrandMark(),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MyPastillaZona(zona: zona, onTap: onZona),
                ),
              ),
              if (trailing != null) ...[
                trailing!,
                const SizedBox(width: MySpacing.xs),
              ],
              GestureDetector(
                onTap: onPerfil,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: MyColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.person,
                    size: 20,
                    color: MyColors.onPrimary,
                    fill: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MyLogoMark(size: 30),
        const SizedBox(width: MySpacing.xs),
        Text(
          'MODO YA',
          style: MyType.headlineSm.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

/// Pastilla blanca con el pin amarillo y una flechita: la zona del rider o la
/// direccion de entrega del cliente. Va en la barra superior, al lado de la marca.
class MyPastillaZona extends StatelessWidget {
  const MyPastillaZona({super.key, required this.zona, this.onTap, this.maxAncho = 120});

  final String zona;
  final VoidCallback? onTap;

  /// Ancho maximo del texto antes de recortarlo con puntos suspensivos.
  final double maxAncho;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MySpacing.sm,
          vertical: MySpacing.xs,
        ),
        decoration: BoxDecoration(
          color: MyColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(MyRadius.full),
          border: Border.all(color: MyColors.outlineVariant),
          boxShadow: MyShadows.subtle,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Symbols.location_on,
                size: 16, color: MyColors.primary, fill: 1),
            const SizedBox(width: MySpacing.xxs),
            // Flexible: si no entra (celular angosto), se recorta con "..." en
            // vez de desbordar la barra.
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxAncho),
                child: Text(
                  zona,
                  style: MyType.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Icon(Symbols.keyboard_arrow_down,
                size: 16, color: MyColors.outline),
          ],
        ),
      ),
    );
  }
}

/// Andamio con dock flotante ya posicionado.
///
/// [body] se dibuja a pantalla completa y el dock queda encima; acordate de
/// dejar [MySpacing.dockClearance] de padding inferior en el scroll.
class MyDockScaffold extends StatelessWidget {
  const MyDockScaffold({
    super.key,
    required this.body,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    this.appBar,
    this._backgroundColor,
    this.conEtiquetas = false,
  });

  final Widget body;
  final List<MyDockItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  /// Ver [MyDock.conEtiquetas].
  final bool conEtiquetas;
  final PreferredSizeWidget? appBar;
  final Color? _backgroundColor;
  Color get backgroundColor => _backgroundColor ?? MyColors.surface;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: appBar,
      body: Stack(
        children: [
          Positioned.fill(child: MyCambioDePestania(indice: currentIndex, child: body)),
          Align(
            alignment: Alignment.bottomCenter,
            child: MyDock(
              items: items,
              currentIndex: currentIndex,
              onSelect: onSelect,
              conEtiquetas: conEtiquetas,
            ),
          ),
        ],
      ),
    );
  }
}
