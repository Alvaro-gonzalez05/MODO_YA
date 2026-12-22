import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

/// Le pide al local que abra cuando entra a la app en horario con el local
/// cerrado. Abrir es a mano a propósito (0082): el horario solo no alcanza
/// para que le entren pedidos, alguien tiene que estar atendiendo.
///
/// Es una pantalla entera y roja, no un cartel chico: lo pidió Carolina para
/// que no quede duda de que una cosa es estar en horario y otra estar abierto.
class AbrirLocalAlEntrar extends ConsumerStatefulWidget {
  const AbrirLocalAlEntrar({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AbrirLocalAlEntrar> createState() => _AbrirLocalAlEntrarState();
}

class _AbrirLocalAlEntrarState extends ConsumerState<AbrirLocalAlEntrar> {
  bool _mostrando = false;

  @override
  void initState() {
    super.initState();
    // fireImmediately: el local ya puede estar cargado al llegar acá, y un
    // `ref.listen` común no avisaría del valor que ya estaba.
    ref.listenManual(comercioActualProvider, fireImmediately: true, (antes, ahora) {
      final c = ahora.value;
      if (c == null || _mostrando) return;
      if (!debeAbrir(c, antes?.value)) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => _mostrar(c));
    });
  }

  Future<void> _mostrar(Comercio c) async {
    if (!mounted || _mostrando) return;
    _mostrando = true;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, _, _) => LocalCerrado(comercio: c),
      // Se va para arriba, como una persiana que sube.
      transitionBuilder: (_, anim, _, hijo) => SlideTransition(
        position: Tween(begin: const Offset(0, -1), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeInOutCubic)),
        child: hijo,
      ),
    );
    _mostrando = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Si hay que pedirle que abra. No se insiste si recién estaba abierto (lo
/// pausó a mano) o si ya estaba cerrado en horario (ya se lo pidió y dijo que
/// no): solo al entrar y cuando empieza el turno con la app abierta.
bool debeAbrir(Comercio c, Comercio? antes) {
  if (c.aceptaPedidos || !c.enHorario || !c.aprobacion.puedeOperar) return false;
  if (antes == null) return true;
  return !antes.aceptaPedidos && !antes.enHorario;
}

// Los mismos en claro y en oscuro: es un cartel, no una superficie del tema.
const _rojo = Color(0xFFE5322D);
const _verde = Color(0xFF2E9E5B);
const _tinta = Color(0xFF171200);

/// "Tu negocio está cerrado", a pantalla entera, con el local dibujado y su
/// cartel colgando. Al abrir, la persiana sube, se prende la luz y el cartel
/// se da vuelta.
class LocalCerrado extends ConsumerStatefulWidget {
  const LocalCerrado({super.key, required this.comercio});

  final Comercio comercio;

  @override
  ConsumerState<LocalCerrado> createState() => _LocalCerradoState();
}

class _LocalCerradoState extends ConsumerState<LocalCerrado> with TickerProviderStateMixin {
  late final _hamaca = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  late final _abre = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _abriendo = false;
  bool _abierto = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _hamaca.stop();
    } else if (!_hamaca.isAnimating) {
      _hamaca.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _hamaca.dispose();
    _abre.dispose();
    super.dispose();
  }

  Future<void> _abrir() async {
    setState(() {
      _abriendo = true;
      _error = null;
    });
    try {
      await ref.read(comerciosRepositoryProvider).actualizar(widget.comercio.id, aceptaPedidos: true);
      ref.invalidate(comercioActualProvider);
      if (!mounted) return;
      setState(() => _abierto = true);
      _hamaca.stop();
      await _abre.forward();
      // Que alcance a ver el cartel de abierto antes de que suba la pantalla.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = traducirError(e).mensaje);
    } finally {
      if (mounted) setState(() => _abriendo = false);
    }
  }

  /// "Tu horario de hoy: 19:00 a 23:30". Sin horario de hoy no se muestra.
  String? _horarioDeHoy(List<Horario> horarios) {
    final hoy = DateTime.now().weekday % 7;
    final turnos = horarios.where((h) => h.dia == hoy).map((h) => '${h.abre} a ${h.cierra}').toList();
    return turnos.isEmpty ? null : 'Tu horario de hoy: ${turnos.join(' y ')}';
  }

  @override
  Widget build(BuildContext context) {
    final horario = _horarioDeHoy(ref.watch(horariosProvider(widget.comercio.id)).value ?? const []);
    final grande = !context.esMovil;
    const blanco = Colors.white;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      color: _abierto ? _verde : _rojo,
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: MySpacing.xl, vertical: MySpacing.xxxl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (horario != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: MySpacing.sm, vertical: 6),
                        decoration: BoxDecoration(
                          color: blanco.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(MyRadius.full),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Symbols.schedule, size: 18, color: blanco),
                            const SizedBox(width: 6),
                            Flexible(child: Text(horario, style: MyType.labelMd.copyWith(color: blanco))),
                          ],
                        ),
                      ),
                    const SizedBox(height: MySpacing.md),
                    ExcludeSemantics(
                      child: SizedBox(
                        width: 250,
                        child: AspectRatio(
                          aspectRatio: 240 / 200,
                          child: AnimatedBuilder(
                            animation: Listenable.merge([_hamaca, _abre]),
                            builder: (_, _) => CustomPaint(
                              painter: _DibujoDelLocal(hamaca: _hamaca.value, abre: _abre.value),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: MySpacing.md),
                    Text(
                      _abierto ? '¡Tu negocio está abierto!' : 'Tu negocio está cerrado',
                      textAlign: TextAlign.center,
                      style: MyType.displayLg.copyWith(
                        color: blanco,
                        fontSize: grande ? 40 : 34,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: MySpacing.sm),
                    Text(
                      _abierto
                          ? 'Ya te pueden pedir. Se cierra solo cuando termina tu horario.'
                          : 'Ya es tu horario, pero los clientes te ven cerrado y no te pueden pedir.',
                      textAlign: TextAlign.center,
                      style: MyType.bodyLg.copyWith(color: blanco.withValues(alpha: 0.88)),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: MySpacing.md),
                      Text(_error!, textAlign: TextAlign.center, style: MyType.labelMd.copyWith(color: blanco)),
                    ],
                    if (!_abierto) ...[
                      const SizedBox(height: MySpacing.xl),
                      // Late apenas, para que se vea que es lo que hay que tocar.
                      ScaleTransition(
                        scale: Tween(begin: 1.0, end: 1.04)
                            .animate(CurvedAnimation(parent: _hamaca, curve: Curves.easeInOut)),
                        child: FilledButton.icon(
                          onPressed: _abriendo ? null : _abrir,
                          style: FilledButton.styleFrom(
                            backgroundColor: blanco,
                            foregroundColor: _rojo,
                            disabledBackgroundColor: blanco.withValues(alpha: 0.8),
                            disabledForegroundColor: _rojo,
                            minimumSize: const Size(0, 62),
                            padding: const EdgeInsets.symmetric(horizontal: 34),
                            shape: const StadiumBorder(),
                            textStyle: MyType.headlineSm.copyWith(fontWeight: FontWeight.w700),
                          ),
                          icon: _abriendo
                              ? const SizedBox.square(
                                  dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: _rojo))
                              : const Icon(Symbols.storefront),
                          label: const Text('Tocá para abrir'),
                        ),
                      ),
                      const SizedBox(height: MySpacing.sm),
                      TextButton(
                        onPressed: _abriendo ? null : () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: blanco,
                          minimumSize: const Size(0, 44),
                          textStyle: MyType.labelLg.copyWith(decoration: TextDecoration.underline),
                        ),
                        child: const Text('Seguir cerrado por ahora'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El local del prototipo, dibujado sobre una grilla de 240 × 200.
///
/// [hamaca] va de 0 a 1 y vuelve: el cartel se balancea. [abre] va de 0 a 1
/// una sola vez: la persiana sube, se prende la luz y el cartel gira.
class _DibujoDelLocal extends CustomPainter {
  const _DibujoDelLocal({required this.hamaca, required this.abre});

  final double hamaca;
  final double abre;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 240, size.height / 200);

    final trazo = Paint()
      ..color = _tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round;
    Paint relleno(Color c) => Paint()..color = c;
    void caja(Rect r, double radio, Color c) {
      final rr = RRect.fromRectAndRadius(r, Radius.circular(radio));
      canvas
        ..drawRRect(rr, relleno(c))
        ..drawRRect(rr, trazo);
    }

    // El frente y el toldo a rayas.
    caja(const Rect.fromLTWH(40, 66, 160, 116), 6, Colors.white);
    for (var k = 0; k < 5; k++) {
      final x = 34 + k * 34.4;
      final c = k.isOdd ? Colors.white : _tinta;
      final franja = Path()
        ..addRect(Rect.fromLTWH(x, 48, 34.4, 22))
        ..addArc(Rect.fromLTWH(x, 70 - 17.2, 34.4, 34.4), 0, math.pi);
      canvas
        ..drawPath(franja, relleno(c))
        ..drawPath(franja, trazo);
    }

    // La vidriera: la luz se prende cuando la persiana ya va subiendo.
    caja(const Rect.fromLTWH(58, 104, 58, 46), 4, const Color(0xFFFFF3C4));
    final luz = Curves.easeOut.transform(((abre - 0.35) / 0.45).clamp(0.0, 1.0));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(62, 108, 50, 38), const Radius.circular(2)),
      relleno(const Color(0xFFFFD84D).withValues(alpha: luz)),
    );
    final sube = Curves.easeInOutCubic.transform(((abre - 0.25) / 0.55).clamp(0.0, 1.0));
    canvas
      ..save()
      ..translate(0, 104)
      ..scale(1, 1 - 0.88 * sube)
      ..translate(0, -104);
    caja(const Rect.fromLTWH(58, 104, 58, 46), 4, const Color(0xFFD8D4C6));
    final listones = Paint()
      ..color = _tinta
      ..strokeWidth = 2.5;
    for (final y in [115.0, 126.0, 137.0]) {
      canvas.drawLine(Offset(58, y), Offset(116, y), listones);
    }
    canvas.restore();

    // La puerta y el piso.
    caja(const Rect.fromLTWH(130, 104, 46, 78), 4, const Color(0xFFFFE08A));
    canvas.drawCircle(const Offset(168, 146), 3, relleno(_tinta));
    canvas.drawLine(
      const Offset(20, 182),
      const Offset(220, 182),
      Paint()
        ..color = _tinta
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // El cartel colgado del clavo: se hamaca y, al abrir, se da vuelta.
    final giro = (abre / 0.5).clamp(0.0, 1.0);
    final abierto = giro >= 0.5;
    canvas
      ..save()
      ..translate(152, 94)
      ..rotate((hamaca - 0.5) * 0.16 * (1 - giro))
      ..translate(-152, -94);
    final hilos = Paint()
      ..color = _tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas
      ..drawLine(const Offset(152, 94), const Offset(134, 116), hilos)
      ..drawLine(const Offset(152, 94), const Offset(170, 116), hilos)
      ..drawCircle(const Offset(152, 94), 3.5, relleno(_tinta))
      ..translate(152, 0)
      ..scale(math.cos(giro * math.pi).abs().clamp(0.02, 1.0), 1)
      ..translate(-152, 0);
    final cartel = RRect.fromRectAndRadius(const Rect.fromLTWH(122, 114, 60, 26), const Radius.circular(6));
    canvas
      ..drawRRect(cartel, relleno(abierto ? _verde : _rojo))
      ..drawRRect(cartel, Paint()
        ..color = _tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    final texto = TextPainter(
      text: TextSpan(
        text: abierto ? 'ABIERTO' : 'CERRADO',
        style: MyType.labelSm.copyWith(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    texto.paint(canvas, Offset(152 - texto.width / 2, 127 - texto.height / 2));
    canvas.restore();

    // Las zetas del local dormido, que se van cuando abre.
    if (abre == 0) {
      for (final (x, y, t, fase) in [(196.0, 52.0, 18.0, 0.0), (206.0, 40.0, 14.0, 0.33), (214.0, 30.0, 11.0, 0.66)]) {
        final a = (math.sin((hamaca + fase) * math.pi) * 0.9).clamp(0.0, 1.0);
        final z = TextPainter(
          text: TextSpan(
            text: 'z',
            style: MyType.labelLg.copyWith(
              color: Colors.white.withValues(alpha: a),
              fontSize: t,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        z.paint(canvas, Offset(x, y - z.height));
      }
    }
  }

  @override
  bool shouldRepaint(_DibujoDelLocal viejo) => viejo.hamaca != hamaca || viejo.abre != abre;
}
