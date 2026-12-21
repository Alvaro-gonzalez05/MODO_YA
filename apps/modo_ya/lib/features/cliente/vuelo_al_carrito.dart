import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_ui/my_ui.dart';

/// Hace volar la foto de un plato desde [desde] hasta la bolsa del pedido, en
/// parábola y con las estelas de la moto atrás. [alLlegar] se llama cuando cae.
///
/// [hasta] se pregunta en cada cuadro y no una sola vez: con el primer plato la
/// barra del pedido todavía está subiendo mientras la foto ya viene en camino.
void volarAlPedido(
  BuildContext context, {
  required Rect desde,
  required Offset? Function() hasta,
  required String? fotoUrl,
  required VoidCallback alLlegar,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry capa;
  capa = OverlayEntry(
    builder: (_) => _Vuelo(
      desde: desde,
      hasta: hasta,
      fotoUrl: fotoUrl,
      alLlegar: () {
        capa.remove();
        alLlegar();
      },
    ),
  );
  overlay.insert(capa);
}

class _Vuelo extends StatefulWidget {
  const _Vuelo({required this.desde, required this.hasta, required this.fotoUrl, required this.alLlegar});

  final Rect desde;
  final Offset? Function() hasta;
  final String? fotoUrl;
  final VoidCallback alLlegar;

  @override
  State<_Vuelo> createState() => _VueloState();
}

class _VueloState extends State<_Vuelo> with SingleTickerProviderStateMixin {
  static const _lado = 86.0;

  /// Primero la foto se levanta y se hace redonda; después vuela.
  static const _despegue = 0.2;

  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 880))
    ..forward().whenComplete(() {
      if (mounted) widget.alLlegar();
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Offset _punto(double k, Offset a, Offset b) {
    final alto = math.max(40.0, math.min(a.dy - 70, 130.0));
    return Offset(
      a.dx + (b.dx - a.dx) * k * k * (3 - 2 * k),
      a.dy + (b.dy - a.dy) * k * k - alto * 4 * k * (1 - k) * (1 - k * 0.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pantalla = MediaQuery.sizeOf(context);
    final foto = MyImagen(url: widget.fotoUrl, icono: Symbols.restaurant, radio: 0);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        child: foto,
        builder: (context, hijo) {
          final destino = widget.hasta() ?? Offset(56, pantalla.height - 56);
          final origen = widget.desde.center - const Offset(0, 10);
          final sube = (_c.value / _despegue).clamp(0.0, 1.0);
          final k = ((_c.value - _despegue) / (1 - _despegue)).clamp(0.0, 1.0);

          final centro = Offset.lerp(widget.desde.center, _punto(k, origen, destino), sube)!;
          final paso = _punto(math.min(1, k + 0.02), origen, destino) - _punto(math.max(0, k - 0.02), origen, destino);
          final achica = 1 - 0.6 * k * k;
          final ancho = (widget.desde.width + (_lado - widget.desde.width) * sube) * achica;
          final alto = (widget.desde.height + (_lado - widget.desde.height) * sube) * achica;

          return Stack(
            children: [
              if (k > 0 && k < 0.94)
                Positioned(
                  left: centro.dx,
                  top: centro.dy,
                  child: Transform.rotate(
                    angle: paso.direction,
                    alignment: Alignment.topLeft,
                    child: CustomPaint(painter: _Estelas(escala: achica, fuerza: math.min(1, k * 6))),
                  ),
                ),
              Positioned(
                left: centro.dx - ancho / 2,
                top: centro.dy - alto / 2,
                width: ancho,
                height: alto,
                child: Transform.rotate(
                  angle: k * 3.4 * (destino.dx < origen.dx ? -1 : 1),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: MyColors.primary,
                      borderRadius: BorderRadius.circular(MyRadius.card + (_lado / 2 - MyRadius.card) * sube),
                      boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8))],
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(MyRadius.card + (_lado / 2 - MyRadius.card) * sube),
                      border: Border.all(color: MyColors.primary, width: 3),
                    ),
                    child: hijo,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Tres rayas detrás del plato, con el borde negro del logo para que se vean
/// tanto sobre el blanco como sobre las fotos.
class _Estelas extends CustomPainter {
  const _Estelas({required this.escala, required this.fuerza});

  final double escala;
  final double fuerza;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (alto, largo) in const [(-20.0, 52.0), (0.0, 78.0), (20.0, 46.0)]) {
      final a = Offset(-50 * escala, alto * escala);
      final b = a - Offset(largo * escala, 0);
      for (final (color, grosor) in [(const Color(0xFF171200), 8.0), (MyColors.primary, 5.0)]) {
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = color.withValues(alpha: fuerza)
            ..strokeWidth = grosor * escala
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Estelas anterior) => anterior.escala != escala || anterior.fuerza != fuerza;
}

/// La bolsa de la barra del pedido: cada vez que cambia [golpe] se aplasta,
/// rebota y larga un aro, como si el plato hubiera caído adentro.
class BolsaDelPedido extends StatefulWidget {
  const BolsaDelPedido({super.key, required this.cantidad, required this.golpe});

  final int cantidad;
  final int golpe;

  @override
  State<BolsaDelPedido> createState() => _BolsaDelPedidoState();
}

class _BolsaDelPedidoState extends State<BolsaDelPedido> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 560), value: 1);

  @override
  void didUpdateWidget(BolsaDelPedido vieja) {
    super.didUpdateWidget(vieja);
    if (vieja.golpe != widget.golpe) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          // Resorte que se va apagando: arranca aplastada y se estira.
          final t = _c.value;
          final resorte = t == 1 ? 0.0 : math.cos(t * math.pi * 3) * (1 - t);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (t < 1)
                Transform.scale(
                  scale: 1 + 0.9 * Curves.easeOut.transform(t),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: MyColors.primary.withValues(alpha: 1 - t), width: 3),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(color: MyColors.primary, shape: BoxShape.circle),
                child: const SizedBox.expand(),
              ),
              Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(1 + 0.32 * resorte, 1 - 0.34 * resorte, 1),
                child: Icon(Symbols.shopping_bag, color: MyColors.onPrimary, fill: 1, size: 25),
              ),
              if (widget.cantidad > 0)
                Positioned(
                  right: -5,
                  top: -5,
                  child: Transform.scale(
                    scale: 1 + 0.45 * math.max(0, resorte),
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 21),
                      height: 21,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(MyRadius.full),
                      ),
                      child: Text(
                        '${widget.cantidad}',
                        style: MyType.labelMd.copyWith(color: const Color(0xFF171200), height: 1),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
