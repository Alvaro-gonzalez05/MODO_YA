import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_ui/my_ui.dart';

/// El fondo coincide con el que muestra el sistema antes de arrancar Flutter.
class FondoArranque extends StatelessWidget {
  const FondoArranque({super.key});

  static const color = Color(0xFFFFC800);

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: color, child: Center(child: MyLogoMark(size: 168)));
}

/// La entrada de la app: la moto llega a toda velocidad con sus estelas, frena
/// en el centro y la pantalla sube por encima con las esquinas redondeadas.
///
/// Se monta una sola vez por arranque, por encima de la navegación: lo que hay
/// debajo ya está cargando mientras tanto. Si el usuario vuelve del segundo
/// plano, el estado ya terminó de animarse.
class PresentacionArranque extends StatefulWidget {
  const PresentacionArranque({super.key, required this.child});

  final Widget child;

  /// La capa amarilla, mientras está.
  static const capa = ValueKey('presentacion-arranque');

  @override
  State<PresentacionArranque> createState() => _PresentacionArranqueState();
}

class _PresentacionArranqueState extends State<PresentacionArranque> with SingleTickerProviderStateMixin {
  static const _dura = 1850;
  static const _logo = AssetImage('assets/branding/logo_modo_ya.png', package: 'my_ui');

  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: _dura));
  late final _llega = CurvedAnimation(parent: _c, curve: _tramo(0, 800, const Cubic(0.16, 1.1, 0.35, 1)));
  late final _sube = CurvedAnimation(parent: _c, curve: _tramo(1300, _dura, Curves.easeOutCubic));
  Timer? _espera;
  var _termino = false;
  var _quieta = false;

  static Interval _tramo(int desde, int hasta, Curve curva) =>
      Interval(desde / _dura, hasta / _dura, curve: curva);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        setState(() => _quieta = true);
        _espera = Timer(const Duration(milliseconds: 480), _terminar);
        return;
      }
      // Con el logo ya decodificado: si no, en un celular lento entraban las
      // estelas solas y la moto aparecía de golpe a mitad de camino.
      // El tope es por si la imagen no llega nunca: la app no puede quedar tapada.
      await precacheImage(_logo, context).timeout(const Duration(milliseconds: 400), onTimeout: () {});
      if (!mounted) return;
      _c.forward().whenComplete(_terminar);
    });
  }

  void _terminar() {
    if (mounted) setState(() => _termino = true);
  }

  @override
  void dispose() {
    _espera?.cancel();
    _llega.dispose();
    _sube.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_termino)
          // Mientras tapa la pantalla no deja tocar lo que hay abajo.
          AbsorbPointer(
            key: PresentacionArranque.capa,
            child: _quieta
                ? const FondoArranque()
                : ClipPath(
                    clipper: _Telon(_sube),
                    child: ColoredBox(
                      color: FondoArranque.color,
                      child: CustomPaint(
                        painter: _Estelas(_c),
                        child: AnimatedBuilder(
                          animation: _llega,
                          child: const Center(child: MyLogoMark(size: 200)),
                          builder: (context, logo) {
                            final falta = 1 - _llega.value;
                            return Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.translationValues(
                                -falta * (MediaQuery.sizeOf(context).width / 2 + 160),
                                0,
                                0,
                              )..multiply(Matrix4.skewX(-0.2 * falta)),
                              child: logo,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}

/// Recorta el amarillo desde abajo: lo que se ve subir es la pantalla de
/// verdad, no un panel de mentira que después haya que cambiar por ella.
class _Telon extends CustomClipper<Path> {
  _Telon(this.sube) : super(reclip: sube);

  final Animation<double> sube;

  @override
  Path getClip(Size size) {
    final todo = Path()..addRect(Offset.zero & size);
    if (sube.value == 0) return todo;
    final arriba = size.height * (1 - sube.value);
    final panel = Path()
      ..addRRect(RRect.fromRectAndCorners(
        Rect.fromLTRB(0, arriba, size.width, size.height + 1),
        topLeft: const Radius.circular(MyRadius.hero),
        topRight: const Radius.circular(MyRadius.hero),
      ));
    return Path.combine(PathOperation.difference, todo, panel);
  }

  @override
  bool shouldReclip(_Telon anterior) => anterior.sube != sube;
}

/// Las rayas de velocidad que cruzan la pantalla de derecha a izquierda.
class _Estelas extends CustomPainter {
  _Estelas(this.reloj) : super(repaint: reloj);

  final Animation<double> reloj;

  /// Alto en la pantalla (0 a 1), largo en píxeles y cuándo sale (ms).
  static const _rayas = [
    (0.14, 90.0, 50),
    (0.24, 150.0, 220),
    (0.33, 70.0, 400),
    (0.62, 120.0, 0),
    (0.71, 180.0, 300),
    (0.80, 80.0, 140),
    (0.88, 130.0, 450),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final ahora = reloj.value * _PresentacionArranqueState._dura;
    final pintura = Paint()
      ..color = const Color(0xFF171200)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (final (alto, largo, sale) in _rayas) {
      final t = (ahora - sale) / 620;
      if (t <= 0 || t >= 1) continue;
      final x = size.width + 6 - (size.width + largo + 12) * t;
      canvas.drawLine(Offset(x, size.height * alto), Offset(x + largo, size.height * alto), pintura);
    }
  }

  @override
  bool shouldRepaint(_Estelas anterior) => anterior.reloj != reloj;
}
