import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'carrito.dart';
import 'direcciones_page.dart';

/// Lo que se suele mandar. Es un atajo para no escribir: lo que se elige va
/// adelante del detalle en "qué tiene que retirar".
enum _Cosa {
  sobre('Un sobre', Symbols.mail),
  llaves('Llaves', Symbols.key),
  ropa('Ropa', Symbols.apparel),
  paquete('Paquete', Symbols.package_2),
  compra('Una compra', Symbols.shopping_bag),
  otra('Otra cosa', Symbols.more_horiz);

  const _Cosa(this.nombre, this.icono);

  final String nombre;
  final IconData icono;
}

/// Una de las dos puntas del mandado: una dirección guardada, o una que se
/// escribe y se marca en el mapa.
class _Punta {
  final calle = TextEditingController();

  /// Id de la dirección guardada. null: todavía no eligió, o es [otra].
  String? guardada;
  var otra = false;
  LatLng? punto;

  bool get lista => punto != null && calle.text.trim().isNotEmpty;

  void elegir(DireccionCliente d) {
    guardada = d.id;
    otra = false;
    calle.text = d.calle;
    punto = LatLng(d.lat, d.lng);
  }

  void escribirOtra() {
    if (otra) return;
    guardada = null;
    otra = true;
    calle.clear();
    punto = null;
  }

  void limpiar() {
    guardada = null;
    otra = false;
    calle.clear();
    punto = null;
  }
}

/// Pedir un rider para un mandado: que retire algo en un lado y lo lleve a otro.
///
/// Va de a una pregunta por pantalla, con la misma cabecera que el registro y
/// la moto avanzando de una punta a la otra.
///
/// El rider **no pone plata**: retira algo que ya está pago o listo y lo lleva.
/// Por eso la pantalla pide decir qué tiene que retirar, y no cuánto cuesta lo
/// que se retira.
class PedirMandadoPage extends ConsumerStatefulWidget {
  const PedirMandadoPage({super.key});

  @override
  ConsumerState<PedirMandadoPage> createState() => _PedirMandadoPageState();
}

class _PedirMandadoPageState extends ConsumerState<PedirMandadoPage> {
  final _origen = _Punta();
  final _destino = _Punta();
  final _detalle = TextEditingController();
  final _referencia = TextEditingController();
  final _scroll = ScrollController();

  _Cosa? _cosa;
  ({int total, double distanciaKm, int minutos})? _cotizacion;
  var _cotizando = false;
  var _pidiendo = false;
  var _paso = 0;

  /// Hacia dónde entra la pregunta nueva: 1 al avanzar, -1 al volver.
  var _sentido = 1;
  var _revisionCotizacion = 0;

  static const _preguntas = [
    '¿Qué llevamos?',
    '¿De dónde lo retira?',
    '¿A dónde lo lleva?',
    'Revisá tu mandado',
  ];
  static const _ultimo = 3;

  @override
  void initState() {
    super.initState();
    // La dirección de siempre es el destino más probable: se la ofrece elegida
    // y el cliente la cambia si este mandado va a otro lado.
    final dir = ref.read(direccionActualProvider);
    if (dir != null) {
      _destino.elegir(dir);
      _referencia.text = dir.referencia ?? '';
    }
    for (final c in [_origen.calle, _destino.calle, _detalle]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final c in [_origen.calle, _destino.calle, _detalle, _referencia]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Lo que lee el rider: "Llaves: las de Marcela, llavero rojo".
  String get _queRetirar {
    final detalle = _detalle.text.trim();
    final cosa = _cosa;
    if (cosa == null) return detalle;
    // El rider no compra ni adelanta plata: que no se lea como un encargo.
    final nombre = switch (cosa) {
      _Cosa.otra => '',
      _Cosa.compra => 'Una compra ya paga',
      _ => cosa.nombre,
    };
    return [nombre, detalle].where((t) => t.isNotEmpty).join(': ');
  }

  /// Lo primero que falta en un paso, para decirlo al lado del botón apagado:
  /// sin esto el botón no hacía nada y no se sabía por qué.
  String? _faltaEn(int paso) => switch (paso) {
        0 when _cosa == null => 'Elegí qué tiene que llevar.',
        0 when _queRetirar.isEmpty => 'Contale al rider qué es.',
        1 when !_origen.lista => _faltaDe(_origen, 'Elegí de dónde lo retira.'),
        2 when !_destino.lista => _faltaDe(_destino, 'Elegí a dónde lo lleva.'),
        _ => null,
      };

  String _faltaDe(_Punta p, String siNoEligio) => !p.otra
      ? siNoEligio
      : p.calle.text.trim().isEmpty
          ? 'Falta escribir la dirección.'
          : 'Falta marcarla en el mapa.';

  String? get _falta => _paso == _ultimo ? _faltaEn(0) ?? _faltaEn(1) ?? _faltaEn(2) : _faltaEn(_paso);

  void _irA(int paso) {
    if (_pidiendo || paso == _paso) return;
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    // Una cotización que venga en camino no debe pisar a la próxima si el
    // cliente volvió a cambiar alguno de los puntos.
    _revisionCotizacion++;
    setState(() {
      _cotizando = false;
      _sentido = paso > _paso ? 1 : -1;
      _paso = paso;
    });
    if (paso == _ultimo) _cotizar();
  }

  Future<void> _siguiente() async {
    if (_falta == null) _irA(_paso + 1);
  }

  void _volver() {
    if (_pidiendo) return;
    if (_paso == 0) {
      context.canPop() ? context.pop() : context.go('/cliente/mandados');
    } else {
      _irA(_paso - 1);
    }
  }

  void _elegirGuardada(_Punta punta, DireccionCliente d) {
    setState(() {
      punta.elegir(d);
      if (identical(punta, _destino)) {
        _referencia.text = d.referencia ?? '';
      } else if (_destino.guardada == d.id) {
        // Retirar y entregar en el mismo lugar no es un mandado.
        _destino.limpiar();
        _referencia.clear();
      }
    });
  }

  Future<void> _escribirOtra(_Punta punta) async {
    setState(punta.escribirOtra);
    // Directo al mapa con el buscador: ahí se escribe la calle y se acomoda el
    // pin, y vuelve con las dos cosas.
    await _marcar(punta);
    // El campo y el botón del mapa se abren abajo de todo: en un celular chico
    // quedaban tapados y parecía que no había pasado nada.
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted || !_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _marcar(_Punta punta) async {
    final lugar = await MyMapa.elegirLugar(
      context,
      inicial: punta.punto,
      calle: punta.calle.text,
      titulo: identical(punta, _origen) ? '¿De dónde lo retira?' : '¿A dónde lo lleva?',
    );
    if (lugar == null || !mounted) return;
    setState(() {
      punta.punto = lugar.punto;
      if (lugar.calle.isNotEmpty) punta.calle.text = lugar.calle;
    });
  }

  Future<void> _cotizar() async {
    final origen = _origen.punto;
    final destino = _destino.punto;
    if (origen == null || destino == null || _cotizando) return;
    final revision = ++_revisionCotizacion;
    bool vigente() => mounted && revision == _revisionCotizacion;
    setState(() {
      _cotizando = true;
      _cotizacion = null;
    });
    try {
      final c = await ref.read(enviosRepositoryProvider).cotizarMandado(
            origenLat: origen.latitude,
            origenLng: origen.longitude,
            destinoLat: destino.latitude,
            destinoLng: destino.longitude,
          );
      if (vigente()) setState(() => _cotizacion = c);
    } catch (e) {
      if (mounted && vigente()) mostrarError(context, e);
    } finally {
      if (vigente()) setState(() => _cotizando = false);
    }
  }

  Future<void> _pedir() async {
    if (_paso != _ultimo || _falta != null || _cotizando || _pidiendo) return;
    setState(() => _pidiendo = true);
    final precio = _cotizacion;
    try {
      final ok = await confirmar(
        context,
        titulo: 'Pedir el rider',
        mensaje: precio == null
            ? 'Todavía no pudimos calcular el precio del envío. Si confirmás, vamos a buscarte un rider para el mandado.'
            : 'El envío sale ${Formato.pesos(precio.total)} y se los pagás al rider '
                'en efectivo cuando te lo entregue.',
        aceptar: 'Pedir rider',
      );
      if (!ok || !mounted) return;
      await ref.read(enviosRepositoryProvider).pedirMandado(
            origenCalle: _origen.calle.text.trim(),
            origenLat: _origen.punto!.latitude,
            origenLng: _origen.punto!.longitude,
            destinoCalle: _destino.calle.text.trim(),
            destinoLat: _destino.punto!.latitude,
            destinoLng: _destino.punto!.longitude,
            queRetirar: _queRetirar,
            destinoReferencia: _referencia.text.trim().isEmpty ? null : _referencia.text.trim(),
          );
      if (!mounted) return;
      ref.invalidate(misMandadosProvider);
      await _mostrarBuscando(context);
      if (mounted) context.go('/cliente/mandados');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _pidiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duracion =
        MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 320);
    final falta = _falta;

    return PopScope(
      canPop: _paso == 0 && !_pidiendo,
      onPopInvokedWithResult: (salio, _) {
        if (!salio && _paso > 0) _volver();
      },
      child: Column(
        children: [
          Expanded(
            child: MyPantallaAmarilla(
              controller: _scroll,
              anchoMaximo: 560,
              cabecera: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MyTituloAmarillo(titulo: 'Pedir un mandado', volver: _pidiendo ? null : _volver),
                  const SizedBox(height: MySpacing.xs),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: _Recorrido(avance: _paso / _ultimo),
                    ),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Paso ${_paso + 1} de ${_preguntas.length}',
                    style: MyType.bodySm.copyWith(color: MyColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: MySpacing.xs),
                  Row(
                    children: [
                      for (var i = 0; i < _preguntas.length; i++) ...[
                        if (i > 0) const SizedBox(width: MySpacing.xs),
                        Expanded(
                          child: AnimatedContainer(
                            duration: duracion,
                            height: 5,
                            decoration: BoxDecoration(
                              color: i <= _paso ? MyColors.primary : MyColors.outlineVariant,
                              borderRadius: BorderRadius.circular(MyRadius.full),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: MySpacing.lg),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_paso),
                    tween: Tween(begin: 0, end: 1),
                    duration: duracion,
                    curve: Curves.easeOutCubic,
                    builder: (_, t, hijo) => Opacity(
                      opacity: t,
                      child: Transform.translate(offset: Offset((1 - t) * 30 * _sentido, 0), child: hijo),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(_preguntas[_paso], style: MyType.headlineLg),
                        const SizedBox(height: MySpacing.md),
                        switch (_paso) {
                          0 => _que(),
                          1 => _donde(_origen),
                          2 => _donde(_destino),
                          _ => _revision(),
                        },
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _pie(falta),
        ],
      ),
    );
  }

  Widget _pie(String? falta) => ColoredBox(
        color: MyColors.surface,
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  MySpacing.screenEdge,
                  MySpacing.xs,
                  MySpacing.screenEdge,
                  MySpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (falta != null) ...[
                      Text(
                        falta,
                        textAlign: TextAlign.center,
                        style: MyType.bodySm.copyWith(color: MyColors.secondary),
                      ),
                      const SizedBox(height: MySpacing.xs),
                    ],
                    Row(
                      children: [
                        if (_paso > 0) ...[
                          SizedBox(
                            width: 112,
                            child: OutlinedButton(
                              onPressed: _pidiendo ? null : _volver,
                              child: const Text('Atrás'),
                            ),
                          ),
                          const SizedBox(width: MySpacing.sm),
                        ],
                        Expanded(
                          child: MyBotonAccion(
                            key: ValueKey('accion-$_paso'),
                            label: switch (_paso) {
                              _ultimo => 'Pedir el rider',
                              2 => 'Ver cuánto sale',
                              _ => 'Continuar',
                            },
                            inverso: true,
                            onPressed: falta != null || _cotizando || _pidiendo
                                ? null
                                : (_paso == _ultimo ? _pedir : _siguiente),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _que() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _Cosa.values.length; i += 3) ...[
            Row(
              children: [
                for (final (j, c) in _Cosa.values.skip(i).take(3).indexed) ...[
                  if (j > 0) const SizedBox(width: MySpacing.xs),
                  Expanded(
                    child: _OpcionCosa(
                      cosa: c,
                      elegida: _cosa == c,
                      onTap: () => setState(() => _cosa = c),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: MySpacing.xs),
          ],
          const SizedBox(height: MySpacing.xs),
          MyCampo(
            controller: _detalle,
            label: _cosa == _Cosa.otra ? '¿Qué es?' : 'Contale al rider (opcional)',
            hint: 'Ej.: a nombre de Marcela',
            icon: Symbols.edit_note,
            lineas: 2,
            obligatorio: _cosa == _Cosa.otra,
            compacto: true,
          ),
          Text(
            'Dejalo listo o pago. El rider no compra ni adelanta plata.',
            style: MyType.bodySm.copyWith(color: MyColors.secondary),
          ),
        ],
      );

  Widget _donde(_Punta punta) {
    final esDestino = identical(punta, _destino);
    final guardadas = [
      for (final d in ref.watch(direccionesProvider).value ?? const <DireccionCliente>[])
        // La que ya se eligió para retirar no se ofrece para entregar.
        if (!esDestino || d.id != _origen.guardada) d,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in guardadas) ...[
          _OpcionLugar(
            icono: iconoDeAlias(d.alias),
            titulo: d.alias,
            detalle: d.calle,
            elegida: punta.guardada == d.id,
            onTap: () => _elegirGuardada(punta, d),
          ),
          const SizedBox(height: MySpacing.xs),
        ],
        _OpcionLugar(
          icono: Symbols.add_location,
          titulo: 'Otra dirección',
          detalle: 'La escribís y la marcás en el mapa',
          elegida: punta.otra,
          onTap: () => _escribirOtra(punta),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !punta.otra
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: MySpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MyCampo(
                        controller: punta.calle,
                        label: 'Dirección (la podés corregir)',
                        hint: esDestino ? 'Ej.: San Martín 500' : 'Ej.: Av. Roca 420',
                        icon: Symbols.location_on,
                        compacto: true,
                      ),
                      _BotonPunto(punto: punta.punto, onTap: () => _marcar(punta)),
                    ],
                  ),
                ),
        ),
        if (esDestino) ...[
          const SizedBox(height: MySpacing.md),
          MyCampo(
            controller: _referencia,
            label: 'Referencia (opcional)',
            hint: 'Ej.: portón verde, timbre 2',
            icon: Symbols.info,
            obligatorio: false,
            compacto: true,
          ),
        ],
      ],
    );
  }

  Widget _revision() {
    final cotizacion = _cotizacion;
    final oscuro = MyColors.onPrimaryFixed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MyCard(
          color: MyColors.primaryFixed,
          shadows: const [],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Total del envío', style: MyType.labelLg.copyWith(color: oscuro)),
              if (_cotizando) ...[
                const SizedBox(height: MySpacing.xs),
                const Align(alignment: Alignment.centerLeft, child: MyHueso(ancho: 150, alto: 36)),
                const SizedBox(height: MySpacing.xs),
                Text('Calculando cuánto sale…', style: MyType.bodySm.copyWith(color: oscuro)),
              ] else if (cotizacion != null) ...[
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: cotizacion.total.toDouble()),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) =>
                      Text(Formato.pesos(v.round()), style: MyType.displayLg.copyWith(color: oscuro)),
                ),
                Text(
                  '${Formato.km(cotizacion.distanciaKm)} · unos ${cotizacion.minutos} min',
                  style: MyType.bodySm.copyWith(color: oscuro),
                ),
              ] else ...[
                Text('No pudimos calcular el precio.', style: MyType.bodyMd.copyWith(color: oscuro)),
                const SizedBox(height: MySpacing.xs),
                OutlinedButton(onPressed: _pidiendo ? null : _cotizar, child: const Text('Reintentar')),
              ],
              const SizedBox(height: MySpacing.sm),
              Row(
                children: [
                  Icon(Symbols.payments, color: oscuro),
                  const SizedBox(width: MySpacing.xs),
                  Expanded(
                    child: Text(
                      'Le pagás en efectivo al rider cuando te lo entregue.',
                      style: MyType.bodySm.copyWith(color: oscuro),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: MySpacing.sm),
        MyCard(
          padding: const EdgeInsets.fromLTRB(MySpacing.md, MySpacing.xs, MySpacing.xs, MySpacing.xs),
          child: Column(
            children: [
              _Resumen(
                icono: _cosa?.icono ?? Symbols.inventory_2,
                titulo: 'Lleva',
                texto: _queRetirar,
                onCambiar: () => _irA(0),
              ),
              _Resumen(
                icono: Symbols.location_on,
                titulo: 'Retira en',
                texto: _origen.calle.text.trim(),
                onCambiar: () => _irA(1),
              ),
              _Resumen(
                icono: Symbols.home_pin,
                titulo: 'Entrega en',
                texto: _destino.calle.text.trim(),
                detalle: _referencia.text.trim(),
                onCambiar: () => _irA(2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// De dónde sale, a dónde llega y la moto en el medio, según el paso.
class _Recorrido extends StatelessWidget {
  const _Recorrido({required this.avance});

  /// De 0 (en el retiro) a 1 (en la entrega).
  final double avance;

  static const _alto = 72.0;
  static const _anchoMoto = 80.0;

  @override
  Widget build(BuildContext context) {
    Widget punta(IconData icono) => Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: MyColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: MyColors.onPrimary, width: 3),
          ),
          child: Icon(icono, size: 22, color: MyColors.onPrimary, fill: 1),
        );

    return ExcludeSemantics(
      child: SizedBox(
        height: _alto,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: avance, end: avance),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          builder: (context, a, _) => CustomPaint(
            painter: _Camino(a),
            child: Stack(
              children: [
                Align(alignment: Alignment.centerLeft, child: punta(Symbols.inventory_2)),
                Align(alignment: Alignment.centerRight, child: punta(Symbols.home)),
                Align(
                  alignment: Alignment(-1 + 2 * a, 0),
                  child: Transform.translate(
                    // Un saltito en el medio de cada tramo, como en un lomo de burro.
                    offset: Offset(0, -3 * math.sin(a * 3 * math.pi).abs()),
                    child: Image.asset(
                      'assets/branding/moto.png',
                      package: 'my_ui',
                      width: _anchoMoto,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El camino: punteado lo que falta, lleno lo que ya se hizo.
class _Camino extends CustomPainter {
  _Camino(this.avance);

  final double avance;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    const desde = 44.0;
    final hasta = size.width - 44;
    final p = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = MyColors.onPrimary.withValues(alpha: 0.4);
    for (var x = desde + 6; x < hasta - 6; x += 15) {
      canvas.drawLine(Offset(x, y), Offset(x + 6, y), p);
    }
    if (avance > 0) {
      canvas.drawLine(
        Offset(desde, y),
        Offset(desde + (hasta - desde) * avance, y),
        p..color = MyColors.onPrimary,
      );
    }
  }

  @override
  bool shouldRepaint(_Camino anterior) => anterior.avance != avance;
}

class _OpcionCosa extends StatelessWidget {
  const _OpcionCosa({required this.cosa, required this.elegida, required this.onTap});

  final _Cosa cosa;
  final bool elegida;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = elegida ? MyColors.onPrimaryFixed : MyColors.onSurface;
    return Semantics(
      button: true,
      selected: elegida,
      child: MyPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: MySpacing.xxs),
          decoration: BoxDecoration(
            color: elegida ? MyColors.primaryFixed : MyColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: elegida ? MyColors.primary : MyColors.outlineVariant, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: elegida ? 1.15 : 1,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: Icon(cosa.icono, size: 28, color: color, fill: elegida ? 1 : 0),
              ),
              const SizedBox(height: MySpacing.xxs),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(cosa.nombre, style: MyType.labelMd.copyWith(color: color), maxLines: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpcionLugar extends StatelessWidget {
  const _OpcionLugar({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.elegida,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final bool elegida;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = elegida ? MyColors.onPrimaryFixed : MyColors.onSurface;
    return Semantics(
      button: true,
      selected: elegida,
      child: MyPressable(
        onTap: onTap,
        escala: 0.98,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(MySpacing.sm),
          decoration: BoxDecoration(
            color: elegida ? MyColors.primaryFixed : MyColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: elegida ? MyColors.primary : MyColors.outlineVariant, width: 2),
          ),
          child: Row(
            children: [
              MyIconoCaja(
                icono,
                circular: true,
                fondo: elegida ? MyColors.primary : MyColors.primaryFixed,
                color: elegida ? MyColors.onPrimary : MyColors.onPrimaryFixed,
              ),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: MyType.labelLg.copyWith(color: color)),
                    Text(
                      detalle,
                      style: MyType.bodySm.copyWith(color: color.withValues(alpha: 0.8)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              AnimatedScale(
                scale: elegida ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: Icon(Symbols.check_circle, color: MyColors.onPrimaryFixed, fill: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.onCambiar,
    this.detalle = '',
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final String detalle;
  final VoidCallback onCambiar;

  @override
  Widget build(BuildContext context) {
    final gris = MyType.bodySm.copyWith(color: MyColors.secondary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MySpacing.xxs),
      child: Row(
        children: [
          Icon(icono, size: 22, color: MyColors.onSurface),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: gris),
                Text(texto, style: MyType.labelLg),
                if (detalle.isNotEmpty) Text(detalle, style: gris),
              ],
            ),
          ),
          TextButton(onPressed: onCambiar, child: const Text('Cambiar')),
        ],
      ),
    );
  }
}

/// El punto en el mapa: un botón grande mientras falta y, una vez marcado,
/// el mapita con el pin para confirmar que quedó donde era.
///
/// Antes era una fila con el texto y el botón al lado: a 360 px el texto se
/// partía en tres renglones y el botón quedaba cortado.
class _BotonPunto extends StatelessWidget {
  const _BotonPunto({required this.punto, required this.onTap});

  final LatLng? punto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = punto;
    if (p == null) {
      return OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Symbols.map, size: 20),
        label: const Text('Marcar en el mapa'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MyMapaVista(
          alto: 90,
          marcadores: [MyMarcador(punto: p, icono: Symbols.location_on)],
        ),
        const SizedBox(height: MySpacing.xxs),
        Row(
          children: [
            Icon(Symbols.check_circle, color: MyColors.success, fill: 1, size: 18),
            const SizedBox(width: MySpacing.xs),
            Expanded(
              child: Text('Punto marcado', style: MyType.bodySm.copyWith(color: MyColors.secondary)),
            ),
            MyBoton(
              label: 'Cambiar',
              icon: Symbols.edit_location,
              tipo: MyBotonTipo.texto,
              onPressed: onTap,
            ),
          ],
        ),
      ],
    );
  }
}

/// Pantalla de "te estamos buscando un rider", con la moto y las ondas.
///
/// Se va sola: quién lo tomó se ve en "Mis mandados", que está en vivo. Acá no
/// se puede prometer nadie porque todavía no respondió ninguno.
Future<void> _mostrarBuscando(BuildContext context) => showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => const _BuscandoRider(),
      transitionBuilder: (_, anim, _, hijo) => FadeTransition(opacity: anim, child: hijo),
    );

class _BuscandoRider extends StatefulWidget {
  const _BuscandoRider();

  @override
  State<_BuscandoRider> createState() => _BuscandoRiderState();
}

class _BuscandoRiderState extends State<_BuscandoRider> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))
    ..forward().whenComplete(() {
      if (mounted) Navigator.of(context).pop();
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MyColors.primary,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(MySpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 210,
                height: 210,
                child: AnimatedBuilder(
                  animation: _c,
                  child: Image.asset('assets/branding/moto.png', package: 'my_ui', width: 122),
                  builder: (_, moto) => CustomPaint(
                    painter: _Ondas(_c.value),
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(0, 1.5 * math.sin(_c.value * 60)),
                        child: moto,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: MySpacing.xl),
              Text(
                'Buscando un rider',
                style: MyType.headlineLg.copyWith(color: MyColors.onPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: MySpacing.xs),
              Text(
                'Te avisamos cuando uno lo tome.',
                style: MyType.bodyLg.copyWith(color: MyColors.onPrimary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ondas extends CustomPainter {
  _Ondas(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final v = (t * 1.5 + i / 3) % 1;
      canvas.drawCircle(
        size.center(Offset.zero),
        size.width / 2 * (0.4 + 0.6 * v),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = MyColors.onPrimary.withValues(alpha: 0.7 * (1 - v)),
      );
    }
  }

  @override
  bool shouldRepaint(_Ondas anterior) => anterior.t != t;
}
