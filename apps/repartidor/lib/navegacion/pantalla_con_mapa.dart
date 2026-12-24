import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

/// El mapa a pantalla completa con una hoja blanca abajo, como todas las
/// pantallas de trabajo del rider.
class PantallaConMapa extends StatefulWidget {
  const PantallaConMapa({
    super.key,
    required this.mapa,
    required this.hoja,
    this.pie,
    this.encima,
    this.abajo = 0,
  });

  /// Recibe cuánto tapa la hoja, para que la cámara mire arriba de ella. Null:
  /// no hay mapa y se ve la pantalla de atrás.
  final Widget Function(double tapado)? mapa;
  final Widget hoja;

  /// Botones que quedan fijos aunque la hoja no entre entera y haya que bajar.
  final Widget? pie;

  final List<Widget> Function(double tapado)? encima;

  /// Lugar para el menú flotante.
  final double abajo;

  @override
  State<PantallaConMapa> createState() => _PantallaConMapaState();
}

class _PantallaConMapaState extends State<PantallaConMapa> {
  double _tapado = 260;

  @override
  Widget build(BuildContext context) {
    final borde = MediaQuery.paddingOf(context).bottom;
    final mapa = widget.mapa;
    return LayoutBuilder(
      // Material: la de la oferta es un diálogo y no trae uno de fondo.
      builder: (context, medidas) => Material(
        type: MaterialType.transparency,
        child: Stack(
        children: [
          if (mapa != null) ...[
            Positioned.fill(child: mapa(_tapado)),
            Positioned(
              left: 10,
              bottom: _tapado + 6,
              child: ExcludeSemantics(
                child: Text(
                  Entorno.mapaAtribucion,
                  style: TextStyle(fontSize: 10, color: MyColors.onSurfaceVariant),
                ),
              ),
            ),
          ],
          ...?widget.encima?.call(_tapado),
          Align(
            alignment: Alignment.bottomCenter,
            child: _Medidor(
              alCambiar: (alto) => setState(() => _tapado = alto),
              child: Container(
                constraints: BoxConstraints(maxWidth: 560, maxHeight: medidas.maxHeight * 0.88),
                decoration: BoxDecoration(
                  color: MyColors.surfaceContainerLowest,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 26, offset: Offset(0, -6))],
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  type: MaterialType.transparency,
                  child: AnimatedSize(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    // Pegado abajo: si la hoja crece, los botones no se mueven del dedo.
                    alignment: Alignment.bottomCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Flexible(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              MySpacing.screenEdge,
                              22,
                              MySpacing.screenEdge,
                              widget.pie == null ? 20 + borde + widget.abajo : MySpacing.xs,
                            ),
                            child: widget.hoja,
                          ),
                        ),
                        if (widget.pie != null)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              MySpacing.screenEdge,
                              MySpacing.xs,
                              MySpacing.screenEdge,
                              16 + borde + widget.abajo,
                            ),
                            child: widget.pie,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      )),
    );
  }
}

class _Medidor extends SingleChildRenderObjectWidget {
  const _Medidor({required this.alCambiar, required super.child});

  final ValueChanged<double> alCambiar;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMedidor(alCambiar);

  @override
  void updateRenderObject(BuildContext context, _RenderMedidor r) => r.alCambiar = alCambiar;
}

class _RenderMedidor extends RenderProxyBox {
  _RenderMedidor(this.alCambiar);

  ValueChanged<double> alCambiar;
  double? _alto;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == _alto) return;
    _alto = size.height;
    // En el medio del layout no se puede volver a construir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) alCambiar(size.height);
    });
  }
}

/// El título de la hoja.
class TituloDeHoja extends StatelessWidget {
  const TituloDeHoja(this.titulo, {super.key, this.bajada});

  final String titulo;
  final String? bajada;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: MyType.headlineLg.copyWith(fontSize: 26, height: 1.15)),
          if (bajada != null) ...[
            const SizedBox(height: MySpacing.xxs),
            Text(bajada!, style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant)),
          ],
        ],
      );
}

/// Recuadro amarillo pálido (o rojo) con algo que hay que saber ya.
class AvisoDeHoja extends StatelessWidget {
  const AvisoDeHoja({super.key, required this.icono, required this.texto, this.titulo, this.onTap, this.error = false});

  final IconData icono;
  final String? titulo;
  final String texto;
  final VoidCallback? onTap;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? MyColors.onErrorContainer : MyColors.onPrimaryFixed;
    return Padding(
      padding: const EdgeInsets.only(top: MySpacing.sm),
      child: Material(
        color: error ? MyColors.errorContainer : MyColors.primaryFixed,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icono, color: color, fill: 1),
                const SizedBox(width: MySpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (titulo != null) Text(titulo!, style: MyType.labelLg.copyWith(color: color, fontSize: 15)),
                      Text(texto, style: (titulo == null ? MyType.labelLg : MyType.bodyMd).copyWith(color: color)),
                    ],
                  ),
                ),
                if (onTap != null) Icon(Symbols.chevron_right, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El botón redondo que flota sobre el mapa.
class BotonDeMapa extends StatelessWidget {
  const BotonDeMapa({super.key, required this.icono, required this.nombre, required this.onTap, this.marcado = false});

  final IconData icono;
  final String nombre;
  final VoidCallback onTap;
  final bool marcado;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: nombre,
        onPressed: onTap,
        style: IconButton.styleFrom(
          fixedSize: const Size(50, 50),
          backgroundColor: marcado ? MyColors.error : MyColors.surfaceContainerLowest,
          foregroundColor: marcado ? MyColors.onError : MyColors.onSurface,
          elevation: 5,
          shadowColor: Colors.black54,
        ),
        icon: Icon(icono, size: 24, fill: 1),
      );
}
