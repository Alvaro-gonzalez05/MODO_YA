import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens.dart';

/// La silueta de algo que está cargando: un bloque gris con un brillo que lo
/// recorre. Con la forma de lo que va a venir, la espera se siente más corta
/// que con un circulito.
class MyHueso extends StatefulWidget {
  const MyHueso({super.key, this.ancho, required this.alto, this.radio = MyRadius.md});

  final double? ancho;
  final double alto;
  final double radio;

  @override
  State<MyHueso> createState() => _MyHuesoState();
}

class _MyHuesoState extends State<MyHueso> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Container(
        width: widget.ancho,
        height: widget.alto,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radio),
          gradient: LinearGradient(
            begin: Alignment(-2.4 + _c.value * 4, -0.2),
            end: Alignment(-0.4 + _c.value * 4, 0.2),
            colors: [
              MyColors.surfaceContainer,
              MyColors.surfaceContainerHigh,
              MyColors.surfaceContainer,
            ],
          ),
        ),
      ),
    );
  }
}

/// Un renglón que se borra a la vista: se tiñe de rojo, se va deslizando hacia
/// la izquierda y los de abajo suben a ocupar su lugar.
///
/// Sirve para el botón ([MyBorrableState.borrar]) y para el dedo: deslizarlo
/// hacia la izquierda hace lo mismo. [alBorrar] se llama recién cuando terminó
/// de irse, que es cuando hay que sacarlo de los datos; si falla (sin señal), el
/// renglón vuelve a su lugar. El error lo muestra quien lo usa.
class MyBorrable extends StatefulWidget {
  const MyBorrable({super.key, required this.child, required this.alBorrar});

  final Widget child;
  final FutureOr<void> Function() alBorrar;

  @override
  State<MyBorrable> createState() => MyBorrableState();
}

class MyBorrableState extends State<MyBorrable> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 640));
  late final _rojo = CurvedAnimation(parent: _c, curve: const Interval(0, 0.22, curve: Curves.easeOut));
  late final _sale = CurvedAnimation(parent: _c, curve: const Interval(0.16, 0.66, curve: Curves.easeInCubic));
  late final _cierra = CurvedAnimation(parent: _c, curve: const Interval(0.64, 1, curve: Curves.easeInOutCubic));

  /// Cuánto lo corrió el dedo, en píxeles (siempre hacia la izquierda).
  var _arrastre = 0.0;

  /// Desde dónde arranca la salida: donde lo soltó el dedo, no desde cero.
  var _desde = 0.0;

  Future<void> borrar() async {
    if (_c.isAnimating || _c.isCompleted) return;
    _desde = _arrastre;
    if (!MediaQuery.disableAnimationsOf(context)) await _c.forward().orCancel.catchError((_) {});
    if (!mounted) return;
    try {
      await widget.alBorrar();
    } catch (_) {
      if (!mounted) return;
      _c.reset();
      setState(() => _arrastre = 0);
    }
  }

  @override
  void dispose() {
    _rojo.dispose();
    _sale.dispose();
    _cierra.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final ancho = limites.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: (d) => setState(() => _arrastre = (_arrastre - d.primaryDelta!).clamp(0, ancho)),
          onHorizontalDragEnd: (d) {
            if (_arrastre > ancho * 0.35 || (d.primaryVelocity ?? 0) < -700) {
              borrar();
            } else {
              setState(() => _arrastre = 0);
            }
          },
          child: AnimatedBuilder(
            animation: _c,
            child: widget.child,
            builder: (context, hijo) {
              final corrido = _c.isDismissed ? _arrastre : _desde + (ancho * 1.05 - _desde) * _sale.value;
              final fuerza = math.max(_rojo.value, (_arrastre / 90).clamp(0.0, 1.0));
              return ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: 1 - _cierra.value,
                  child: Stack(
                    children: [
                      if (fuerza > 0)
                        Positioned.fill(
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: MySpacing.xxs),
                            padding: const EdgeInsets.only(right: MySpacing.lg),
                            alignment: Alignment.centerRight,
                            decoration: BoxDecoration(
                              color: MyColors.error.withValues(alpha: fuerza),
                              borderRadius: BorderRadius.circular(MyRadius.lg),
                            ),
                            child: Transform.scale(
                              scale: 0.7 + 0.5 * fuerza,
                              child: Icon(Symbols.delete, color: MyColors.onError, fill: 1, size: 26),
                            ),
                          ),
                        ),
                      Transform.translate(
                        offset: Offset(-corrido, 0),
                        child: DecoratedBox(
                          // El renglón también se tiñe antes de irse: si no, el
                          // rojo recién se veía por detrás cuando ya casi no estaba.
                          decoration: BoxDecoration(
                            color: Color.lerp(
                              Theme.of(context).colorScheme.surfaceContainerLowest,
                              MyColors.errorContainer,
                              _rojo.value,
                            ),
                            borderRadius: BorderRadius.circular(MyRadius.lg * fuerza),
                          ),
                          child: hijo,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// El tachito de un renglón que está adentro de un [MyBorrable]: con el mouse
/// nadie adivina que se desliza.
class MyBotonBorrar extends StatelessWidget {
  const MyBotonBorrar({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Borrar',
        icon: Icon(Symbols.delete, size: 20, color: MyColors.outline),
        onPressed: () => context.findAncestorStateOfType<MyBorrableState>()?.borrar(),
      );
}

/// Imágenes recortadas que se van turnando en el mismo lugar: una se achica y
/// se va mientras la otra entra rodando desde la derecha.
class MyFotosQueRotan extends StatefulWidget {
  const MyFotosQueRotan({super.key, required this.imagenes, this.cada = const Duration(seconds: 4)});

  final List<ImageProvider> imagenes;
  final Duration cada;

  @override
  State<MyFotosQueRotan> createState() => _MyFotosQueRotanState();
}

class _MyFotosQueRotanState extends State<MyFotosQueRotan> {
  Timer? _reloj;
  var _actual = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reloj?.cancel();
    if (MediaQuery.disableAnimationsOf(context) || widget.imagenes.length < 2) return;
    _reloj = Timer.periodic(widget.cada, (_) {
      if (mounted) setState(() => _actual = (_actual + 1) % widget.imagenes.length);
    });
    // Ya decodificadas: si no, la primera vuelta mostraba un hueco.
    for (final i in widget.imagenes) {
      precacheImage(i, context);
    }
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 700),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (hijo, anim) {
        // La que sale trae la animación al revés. Se corre apenas, para no
        // pasarle por encima al texto que tenga al lado.
        final entra = hijo.key == ValueKey(_actual);
        return AnimatedBuilder(
          animation: anim,
          child: hijo,
          builder: (_, foto) => Opacity(
            opacity: anim.value.clamp(0, 1),
            child: FractionalTranslation(
              translation: Offset((1 - anim.value) * (entra ? 0.9 : -0.2), 0),
              child: Transform.rotate(
                angle: (1 - anim.value) * (entra ? 0.5 : -0.3),
                child: Transform.scale(scale: entra ? 1 : 0.6 + 0.4 * anim.value, child: foto),
              ),
            ),
          ),
        );
      },
      child: Image(
        key: ValueKey(_actual),
        image: widget.imagenes[_actual],
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        excludeFromSemantics: true,
      ),
    );
  }
}
