import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'inicio_page.dart';

/// Entregado: un festejo corto, lo que ganó y lo que sigue.
class Entregado extends ConsumerStatefulWidget {
  const Entregado({super.key, required this.envio});

  final Envio envio;

  @override
  ConsumerState<Entregado> createState() => _EntregadoState();
}

class _EntregadoState extends ConsumerState<Entregado> with SingleTickerProviderStateMixin {
  late final _papelitos = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && _papelitos.value == 0) _papelitos.forward();
  }

  @override
  void dispose() {
    _papelitos.dispose();
    super.dispose();
  }

  Future<void> _seguir(Envio otro) async {
    try {
      // Ya lo tiene encima: sale para allá directo.
      if (otro.estado == EstadoEnvio.retirado) {
        await ref.read(enviosRepositoryProvider).avanzar(otro.id, EstadoEnvio.enCamino);
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
    if (mounted) context.pushReplacement('/servicio/${otro.id}');
  }

  @override
  Widget build(BuildContext context) {
    final otro = (ref.watch(enviosEnCursoProvider).value ?? const <Envio>[])
        .where((e) => e.id != widget.envio.id)
        .firstOrNull;
    final hoy = ref.watch(miHoyProvider);
    final quieto = MediaQuery.disableAnimationsOf(context);
    final gana = widget.envio.cotizacion.gananciaRepartidor;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: ColoredBox(
        color: MyColors.primary,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _Papelitos(_papelitos))),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, medidas) => SingleChildScrollView(
                  padding: const EdgeInsets.all(MySpacing.screenEdge),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: medidas.maxHeight - 2 * MySpacing.screenEdge),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        MyApareceEn(
                          child: Image.asset(
                            'assets/branding/moto.png',
                            package: 'my_ui',
                            width: min(240, medidas.maxHeight * 0.34),
                          ),
                        ),
                        const SizedBox(height: MySpacing.lg),
                        Text('¡Entregado!', style: MyType.headlineLg.copyWith(color: MyColors.onPrimary)),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: quieto ? 1 : 0, end: 1),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (_, k, _) => FittedBox(
                            child: Text(
                              '+${Formato.pesos(k == 1 ? gana : (gana * k / 50).round() * 50)}',
                              style: MyType.displayLg.copyWith(
                                color: MyColors.onPrimary,
                                fontSize: 68,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (hoy != null)
                          Text(
                            'Hoy llevás ${Formato.pesos(hoy.ganancias)} en ${hoy.envios} '
                            '${hoy.envios == 1 ? 'viaje' : 'viajes'}',
                            textAlign: TextAlign.center,
                            style: MyType.bodyLg.copyWith(color: MyColors.onPrimary, fontWeight: FontWeight.w500),
                          ),
                        const SizedBox(height: MySpacing.xxl),
                        FilledButton(
                          onPressed: () => otro == null ? context.go('/') : _seguir(otro),
                          style: FilledButton.styleFrom(
                            backgroundColor: MyColors.onPrimary,
                            foregroundColor: MyColors.primary,
                            minimumSize: const Size.fromHeight(60),
                          ),
                          child: Text(
                            otro == null
                                ? 'Seguir buscando'
                                : otro.estado.index < EstadoEnvio.retirado.index
                                    ? 'Ir a retirar el otro'
                                    : 'Ir a la otra entrega',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Papelitos extends CustomPainter {
  _Papelitos(this.t) : super(repaint: t);

  final Animation<double> t;

  static const _colores = [Color(0xFF171200), Colors.white, Color(0xFFD93025), Color(0xFF2E9E5B)];

  @override
  bool shouldRepaint(_Papelitos viejo) => false;

  @override
  void paint(Canvas c, Size tam) {
    if (t.value == 0 || t.value == 1) return;
    final p = Paint();
    for (var i = 0; i < 26; i++) {
      final cae = t.value * 6 / (2.2 + i % 5 * 0.3) - (i * 0.37 % 1.4);
      if (cae < 0) continue;
      final v = cae % 1;
      c.save();
      c.translate((i * 0.37 % 1) * tam.width + sin(v * 7 + i) * 14, v * (tam.height + 40) - 20);
      c.rotate(v * 9 + i);
      // Se van apagando al final en vez de cortarse de golpe.
      p.color = _colores[i % 4].withValues(alpha: min(1, (1 - t.value) * 5));
      c.drawRect(const Rect.fromLTWH(-5, -7, 10, 14), p);
      c.restore();
    }
  }
}
