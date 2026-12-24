import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_ui/my_ui.dart';

/// Un botón que se desliza de punta a punta en vez de tocarse.
///
/// Para lo que no puede pasar por accidente: el celular va en el bolsillo o en
/// el manubrio, y un toque de más conectaba al rider o daba por retirado un
/// pedido.
class Deslizar extends StatefulWidget {
  const Deslizar({super.key, required this.texto, required this.onListo, this.oscuro = false});

  final String texto;
  final Future<void> Function() onListo;
  final bool oscuro;

  @override
  State<Deslizar> createState() => _DeslizarState();
}

class _DeslizarState extends State<Deslizar> with SingleTickerProviderStateMixin {
  /// De 0 (a la izquierda) a 1.
  late final _x = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  var _trabajando = false;

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  Future<void> _soltar() async {
    if (_trabajando) return;
    if (_x.value < 0.7) {
      _x.reverse();
      return;
    }
    await _confirmar();
  }

  Future<void> _confirmar() async {
    if (_trabajando) return;
    setState(() => _trabajando = true);
    _x.forward();
    try {
      await widget.onListo();
    } finally {
      if (mounted) {
        setState(() => _trabajando = false);
        _x.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final (fondo, letra, perilla, dibujo) = widget.oscuro
        ? (MyColors.onSurface, MyColors.surface, MyColors.primary, MyColors.onPrimary)
        : (MyColors.primary, MyColors.onPrimary, MyColors.onPrimary, MyColors.primary);

    return Semantics(
      button: true,
      label: widget.texto,
      // Con el lector de pantalla no se puede arrastrar: ahí sí es un toque.
      onTap: _confirmar,
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, medidas) {
        final recorrido = medidas.maxWidth - 66;
        return GestureDetector(
          onHorizontalDragUpdate: _trabajando ? null : (d) => _x.value += d.delta.dx / recorrido,
          onHorizontalDragEnd: (_) => _soltar(),
          onHorizontalDragCancel: _soltar,
          child: Container(
            height: 66,
            decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(MyRadius.full)),
            clipBehavior: Clip.antiAlias,
            child: AnimatedBuilder(
              animation: _x,
              builder: (context, _) => Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 66 + recorrido * _x.value,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: perilla.withValues(alpha: widget.oscuro ? 0.33 : 0.13),
                        borderRadius: BorderRadius.circular(MyRadius.full),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    left: 66,
                    right: 14,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(widget.texto, style: MyType.headlineSm.copyWith(color: letra)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 5 + recorrido * _x.value,
                    top: 5,
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: perilla, shape: BoxShape.circle),
                      child: _trabajando
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 3, color: dibujo),
                            )
                          : Icon(Symbols.double_arrow, color: dibujo, size: 26),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
