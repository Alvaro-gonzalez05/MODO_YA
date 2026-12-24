import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:my_ui/my_ui.dart';

import 'camino.dart';

/// Qué mira la cámara.
enum VistaMapa {
  /// Al rider, desde arriba.
  yo,

  /// Todo lo que falta del recorrido, desde arriba.
  todo,

  /// Desde atrás de la moto, con el mapa inclinado y girando con la calle.
  navegar,
}

class PinDeMapa {
  const PinDeMapa({required this.punto, required this.icono, required this.texto, this.oscuro = false});

  final Offset punto;
  final IconData icono;
  final String texto;
  final bool oscuro;
}

/// El mapa del rider, dibujado por la app con las calles que trae adentro.
///
/// No usa `MyMapaVista` a propósito: esas baldosas son fotos con los nombres
/// ya escritos, y al girar e inclinar el mapa quedan patas para arriba. Acá los
/// nombres se escriben siempre derechos, anda sin señal y no gasta consultas.
class MapaVivo extends StatefulWidget {
  const MapaVivo({
    super.key,
    required this.vista,
    this.yo,
    this.rumbo = 0,
    this.caminos = const [],
    this.avance = 0,
    this.velocidad = 0,
    this.enCamino = false,
    this.pines = const [],
    this.zoom = 1,
    this.arriba = 0,
    this.abajo = 0,
    this.radar = false,
    this.apagado = false,
    this.trazar = false,
  });

  final VistaMapa vista;

  /// Dónde está el rider, en metros ([aMetros]). Null: todavía no se sabe.
  final Offset? yo;
  final double rumbo;

  /// El primero en amarillo; los demás, lo que viene después, en gris.
  final List<Camino> caminos;

  /// Metros ya recorridos del primer camino, y a cuántos por segundo va.
  final double avance;
  final double velocidad;

  /// La posición se dibuja sobre el camino y no donde dijo el GPS, que le erra
  /// por media cuadra.
  final bool enCamino;

  final List<PinDeMapa> pines;

  /// Píxeles por metro en [VistaMapa.yo].
  final double zoom;

  /// Lo que tapan el cartel de arriba y la hoja de abajo.
  final double arriba;
  final double abajo;

  final bool radar;
  final bool apagado;

  /// Dibuja el recorrido de a poco, de una punta a la otra.
  final bool trazar;

  @override
  State<MapaVivo> createState() => _MapaVivoState();
}

class _MapaVivoState extends State<MapaVivo> with SingleTickerProviderStateMixin {
  late final Ticker _reloj = createTicker(_cuadro);
  final _dibujar = ValueNotifier(0);
  Calles? calles;
  Size _tam = Size.zero;
  var _antes = Duration.zero;
  var _colocada = false;

  // La cámara.
  Offset centro = Offset.zero;
  double z = 0.5, h = 0, t = 0, ay = 300;

  double avance = 0;
  Offset? yo;
  double trazo = 0;
  double radar = 0;
  double _desdeLectura = 0;

  bool get _quieto => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  Camino? get camino => widget.caminos.firstOrNull;

  @override
  void initState() {
    super.initState();
    avance = widget.avance;
    Calles.cargar().then((c) {
      if (!mounted) return;
      calles = c;
      _dibujar.value++;
    });
  }

  @override
  void didUpdateWidget(MapaVivo viejo) {
    super.didUpdateWidget(viejo);
    if (viejo.avance != widget.avance || viejo.yo != widget.yo) _desdeLectura = 0;
    if (viejo.caminos.firstOrNull != camino) avance = widget.avance;
    if (viejo.caminos.isEmpty) trazo = 0;
    _arrancar();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _arrancar();
  }

  void _arrancar() {
    if (_reloj.isActive) return;
    _antes = Duration.zero;
    _reloj.start();
  }

  @override
  void dispose() {
    _reloj.dispose();
    _dibujar.dispose();
    super.dispose();
  }

  ({Offset c, double z, double h, double t, double ay}) get _destino {
    final w = widget;
    final piso = _tam.height - w.abajo;
    final aca = yo ?? Offset.zero;
    final medio = (w.arriba + piso) / 2;
    switch (w.vista) {
      case VistaMapa.navegar:
        final c = camino;
        return (
          c: aca,
          z: 2.3,
          h: c != null && w.enCamino ? c.rumbo(avance) : w.rumbo,
          t: 0.9,
          ay: max(piso - 88, _tam.height * 0.45),
        );
      case VistaMapa.todo:
        final puntos = [
          ?yo,
          for (final p in w.pines) p.punto,
          for (final (i, c) in w.caminos.indexed) ...(i == 0 ? c.tramo(avance, c.largo) : c.puntos),
        ];
        if (puntos.length > 1) {
          var caja = Rect.fromPoints(puntos.first, puntos.first);
          for (final p in puntos) {
            caja = caja.expandToInclude(Rect.fromPoints(p, p));
          }
          // Aire para los carteles de los pines, que van arriba del punto.
          final alto = max(60.0, piso - w.arriba - 110);
          return (
            c: caja.center,
            z: min(min((_tam.width - 100) / max(caja.width, 1), alto / max(caja.height, 1)), 1.4),
            h: 0,
            t: 0,
            ay: medio + 30,
          );
        }
      case VistaMapa.yo:
    }
    return (c: aca, z: w.zoom, h: 0, t: 0, ay: medio);
  }

  void _cuadro(Duration ahora) {
    if (_tam.isEmpty) return;
    final dt = min(0.25, (ahora - _antes).inMicroseconds / 1e6);
    _antes = ahora;
    final quieto = _quieto;
    double k(double rapidez) => quieto || !_colocada ? 1 : 1 - exp(-dt * rapidez);

    // El GPS habla una vez por segundo: entre una lectura y la otra se sigue a
    // la velocidad que traía, sin pasarse de segundo y medio.
    _desdeLectura += dt;
    final c = camino;
    var sigue = false;
    if (c != null) {
      final meta = min(c.largo, widget.avance + widget.velocidad * min(_desdeLectura, 1.5));
      final falta = meta - avance;
      avance = falta.abs() > 150 ? meta : avance + falta * k(2.5);
      sigue = falta.abs() > 0.3;
    }
    final aca = c != null && widget.enCamino ? c.en(avance) : widget.yo;
    final venia = yo;
    yo = aca == null || venia == null || widget.enCamino ? aca : Offset.lerp(venia, aca, k(3));
    if (yo != null && aca != null) sigue = sigue || (yo! - aca).distance > 0.3;

    if (widget.trazar && c != null && trazo < 1) {
      trazo = quieto ? 1 : min(1, trazo + dt / 1.7);
      sigue = true;
    }
    if (widget.radar && !quieto) {
      radar = (radar + dt / 3) % 1;
      sigue = true;
    }

    final d = _destino;
    final p = k(widget.vista == VistaMapa.navegar ? 4.2 : 3.4);
    final giro = atan2(sin(d.h - h), cos(d.h - h));
    // La primera ubicación no viene paseando desde la plaza.
    final salto = (d.c - centro).distance > 3000;
    sigue = sigue ||
        (d.c - centro).distance * z > 0.5 ||
        (d.z - z).abs() / d.z > 0.004 ||
        giro.abs() > 0.004 ||
        (d.t - t).abs() > 0.004 ||
        (d.ay - ay).abs() > 0.5;
    centro = salto ? d.c : Offset.lerp(centro, d.c, p)!;
    z += (d.z - z) * p;
    h += giro * p;
    t += (d.t - t) * p;
    ay += (d.ay - ay) * p;
    _colocada = true;
    _dibujar.value++;
    if (!sigue) _reloj.stop();
  }

  @override
  Widget build(BuildContext context) {
    Widget mapa = LayoutBuilder(builder: (context, medidas) {
      final tam = medidas.biggest;
      if (tam != _tam) {
        _tam = tam;
        _arrancar();
      }
      return CustomPaint(size: tam, painter: _Pintor(this, MyColors.esOscuro ? _oscuro : _claro), isComplex: true);
    });
    if (widget.apagado) {
      mapa = ColorFiltered(colorFilter: const ColorFilter.matrix(_gris), child: mapa);
    }
    return Semantics(label: 'Mapa', child: ClipRect(child: RepaintBoundary(child: mapa)));
  }
}

const _gris = <double>[
  0.2, 0.67, 0.07, 0, -12, //
  0.2, 0.67, 0.07, 0, -12,
  0.2, 0.67, 0.07, 0, -12,
  0, 0, 0, 1, 0,
];

typedef _Tinta = ({
  Color fondo, Color calle, Color borde, Color pasto, Color agua, Color letra, //
  Color bordeRuta, Color hecha, Color despues, Color cartel, Color textoCartel,
});

const _Tinta _claro = (
  fondo: Color(0xFFEFEEE9), calle: Color(0xFFFFFFFF), borde: Color(0xFFDCD9CF), pasto: Color(0xFFCFE5BF), //
  agua: Color(0xFFB7D9EA), letra: Color(0xFF6A675C), bordeRuta: Color(0xFF171200), hecha: Color(0xFFC9C5B8),
  despues: Color(0xFF77715C), cartel: Color(0xFFFFFFFF), textoCartel: Color(0xFF141416),
);
const _Tinta _oscuro = (
  fondo: Color(0xFF1C1D21), calle: Color(0xFF3B3D45), borde: Color(0xFF25262B), pasto: Color(0xFF22382A), //
  agua: Color(0xFF1F3A4A), letra: Color(0xFFB3B1A6), bordeRuta: Color(0xFF000000), hecha: Color(0xFF565862),
  despues: Color(0xFFFFFFFF), cartel: Color(0xFF17171A), textoCartel: Color(0xFFF4F4F6),
);
const _amarillo = Color(0xFFFFC800);
const _tinta = Color(0xFF171200);

class _Pintor extends CustomPainter {
  _Pintor(this.m, this.tinta) : super(repaint: m._dibujar);

  final _MapaVivoState m;
  final _Tinta tinta;

  /// A cuántos píxeles está el ojo: más chico, más perspectiva.
  static const _ojo = 700.0;

  late double _co, _si, _ct, _st, _lim, _ax;
  late Size _tam;

  @override
  bool shouldRepaint(_Pintor viejo) => true;

  /// Metros a píxeles, ya girado y con la cámara en el cero.
  Offset _girar(Offset p) {
    final d = p - m.centro;
    return Offset((d.dx * _co + d.dy * _si) * m.z, (d.dy * _co - d.dx * _si) * m.z);
  }

  double _escala(Offset g) => _ojo / (_ojo - g.dy * _st);

  Offset _proyectar(Offset g) {
    final f = _escala(g);
    return Offset(_ax + g.dx * f, m.ay + g.dy * _ct * f);
  }

  /// Lo que queda atrás del ojo no se puede proyectar: se corta ahí.
  (Offset, Offset)? _cortar(Offset a, Offset b) {
    if (a.dy > _lim && b.dy > _lim) return null;
    Offset en(Offset p, Offset q) => Offset.lerp(p, q, (_lim - p.dy) / (q.dy - p.dy))!;
    return (a.dy > _lim ? en(a, b) : a, b.dy > _lim ? en(b, a) : b);
  }

  /// Junta los tramos por grosor: con el mapa inclinado cada pedacito tiene el
  /// suyo, y dibujarlos de a uno traba un celular modesto.
  void _juntar(Map<int, Path> grupos, List<Offset> puntos, double ancho) {
    for (var i = 1; i < puntos.length; i++) {
      final q = _cortar(_girar(puntos[i - 1]), _girar(puntos[i]));
      if (q == null) continue;
      final (a, b) = q;
      final pa = _proyectar(a), pb = _proyectar(b);
      if (max(pa.dx, pb.dx) < -40 || min(pa.dx, pb.dx) > _tam.width + 40) continue;
      if (max(pa.dy, pb.dy) < -40 || min(pa.dy, pb.dy) > _tam.height + 40) continue;
      final n = m.t > 0.05 ? min(8, 1 + (b - a).distance ~/ 90) : 1;
      var antes = a;
      for (var j = 1; j <= n; j++) {
        final ahora = Offset.lerp(a, b, j / n)!;
        final grosor = max(0.6, ancho * (_escala(antes) + _escala(ahora)) / 2);
        final desde = _proyectar(antes), hasta = _proyectar(ahora);
        grupos.putIfAbsent((grosor * 2).round(), Path.new)
          ..moveTo(desde.dx, desde.dy)
          ..lineTo(hasta.dx, hasta.dy);
        antes = ahora;
      }
    }
  }

  void _trazar(Canvas lienzo, Map<int, Path> grupos, Color color, [double mas = 0]) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    for (final e in grupos.entries) {
      lienzo.drawPath(e.value, p..strokeWidth = e.key / 2 + mas);
    }
  }

  void _linea(Canvas lienzo, List<Offset> puntos, double ancho, Color color, {double borde = 0, Color? colorBorde}) {
    final g = <int, Path>{};
    _juntar(g, puntos, ancho);
    if (colorBorde != null) _trazar(lienzo, g, colorBorde, borde);
    _trazar(lienzo, g, color);
  }

  @override
  void paint(Canvas lienzo, Size tam) {
    _tam = tam;
    _ax = tam.width / 2;
    _co = cos(m.h);
    _si = sin(m.h);
    _ct = cos(m.t);
    _st = sin(m.t);
    _lim = _st > 0.02 ? _ojo * 0.55 / _st : double.infinity;
    lienzo.drawRect(Offset.zero & tam, Paint()..color = tinta.fondo);

    // Solo lo que entra: con la cámara inclinada se ve hasta unas nueve cuadras.
    final radio = m.t > 0.05 ? 900.0 : tam.longestSide / m.z;
    final ojo = Rect.fromCircle(center: m.centro, radius: radio);
    final calles = m.calles;
    if (calles != null) _calles(lienzo, calles, ojo);
    _recorrido(lienzo);
    if (calles != null) _nombres(lienzo, calles, ojo);
    if (m.t > 0.05) {
      lienzo.drawRect(
        Rect.fromLTWH(0, 0, tam.width, 270),
        Paint()
          ..shader = ui.Gradient.linear(const Offset(0, 148), const Offset(0, 270), [
            tinta.fondo.withValues(alpha: min(1, m.t / 0.9)),
            tinta.fondo.withValues(alpha: 0),
          ]),
      );
    }
    final yo = m.yo;
    if (yo != null && m.widget.radar) _radar(lienzo, _proyectar(_girar(yo)));
    for (final p in m.widget.pines) {
      final g = _girar(p.punto);
      if (g.dy < _lim) _pin(lienzo, _proyectar(g), p);
    }
    if (yo != null) _moto(lienzo, _proyectar(_girar(yo)));
  }

  void _calles(Canvas lienzo, Calles calles, Rect ojo) {
    for (final p in calles.plazas) {
      if (!p.caja.overlaps(ojo)) continue;
      final borde = <Offset>[];
      for (var i = 0; i < p.puntos.length; i++) {
        final q = _cortar(_girar(p.puntos[i]), _girar(p.puntos[(i + 1) % p.puntos.length]));
        if (q != null) borde.addAll([_proyectar(q.$1), _proyectar(q.$2)]);
      }
      if (borde.length > 2) lienzo.drawPath(Path()..addPolygon(borde, true), Paint()..color = tinta.pasto);
    }
    final agua = <int, Path>{};
    for (final a in calles.aguas) {
      if (a.caja.overlaps(ojo)) _juntar(agua, a.puntos, max(1, 4 * m.z));
    }
    _trazar(lienzo, agua, tinta.agua);

    // De lejos (un viaje de diez kilómetros) las calles finitas: con el grosor
    // de siempre el pueblo quedaba hecho una mancha.
    final lejos = m.z < 0.25;
    final minimo = lejos ? const [0.0, 0.7, 1.4, 2.0] : const [1.0, 2.4, 4.0, 4.0];
    const metros = [4.0, 9.0, 12.0, 15.0];
    final grupos = <int, Path>{};
    for (final c in calles.calles) {
      if (c.clase == 0 && m.z < 0.2 || !c.caja.overlaps(ojo)) continue;
      _juntar(grupos, c.puntos, max(minimo[c.clase], metros[c.clase] * m.z));
    }
    if (!lejos) _trazar(lienzo, grupos, tinta.borde, 2.4);
    _trazar(lienzo, grupos, tinta.calle);
  }

  void _recorrido(Canvas lienzo) {
    final w = m.widget;
    final c = m.camino;
    if (c == null) return;
    final ancho = max(6.0, 9.5 * m.z);

    if (w.trazar) {
      final total = w.caminos.fold(0.0, (a, x) => a + x.largo) * m.trazo;
      var desde = c.largo;
      for (final d in w.caminos.skip(1)) {
        if (total > desde) {
          _linea(lienzo, d.tramo(0, total - desde), 5, tinta.despues, borde: 4, colorBorde: tinta.bordeRuta);
        }
        desde += d.largo;
      }
      _linea(lienzo, c.tramo(0, min(total, c.largo)), 6, _amarillo, borde: 4, colorBorde: tinta.bordeRuta);
      return;
    }

    final s = w.enCamino ? m.avance : 0.0;
    if (s > 1) _linea(lienzo, c.tramo(max(0, s - 260), s), ancho, tinta.hecha);
    _linea(lienzo, c.tramo(s, c.largo), ancho, _amarillo, borde: 5, colorBorde: tinta.bordeRuta);

    // La flecha blanca sobre la próxima esquina.
    final g = c.proximoGiro(s);
    if (w.vista != VistaMapa.navegar || g.tipo == 'llegada' || g.en - s > 260) return;
    _linea(lienzo, c.tramo(g.en - 20, g.en + 20), ancho * 0.62, Colors.white);
    final a = _girar(c.en(g.en + 14)), b = _girar(c.en(g.en + 31));
    if (a.dy > _lim || b.dy > _lim || (b - a).distance < 1) return;
    final v = (b - a) / (b - a).distance;
    final al = Offset(-v.dy, v.dx) * ancho * 0.95;
    lienzo.drawPath(
      Path()..addPolygon([_proyectar(a + al), _proyectar(b), _proyectar(a - al)], true),
      Paint()..color = Colors.white,
    );
  }

  static final _textos = <(String, Color), (TextPainter, TextPainter)>{};

  /// El nombre y su contorno, medidos una sola vez.
  (TextPainter, TextPainter) _texto(String t) => _textos.putIfAbsent((t, tinta.letra), () {
        final base = MyType.labelMd.copyWith(fontSize: 13, height: 1.1);
        TextPainter armar(TextStyle s) =>
            TextPainter(text: TextSpan(text: t, style: s), textDirection: TextDirection.ltr)..layout();
        return (
          armar(base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..strokeJoin = StrokeJoin.round
              ..color = tinta.calle,
          )),
          armar(base.copyWith(color: tinta.letra)),
        );
      });

  void _nombres(Canvas lienzo, Calles calles, Rect ojo) {
    if (m.z < 0.25) return;
    final usados = <Rect>[];
    final veces = <String, int>{};
    for (final r in calles.nombres) {
      if (usados.length > 13) break;
      if (r.clase < 2 && m.z < 0.8 || (veces[r.nombre] ?? 0) > 1 || !r.caja.overlaps(ojo)) continue;
      final q = _cortar(_girar(r.a), _girar(r.b));
      if (q == null) continue;
      final a = _proyectar(q.$1), b = _proyectar(q.$2);
      final medio = (a + b) / 2;
      final f = (_escala(q.$1) + _escala(q.$2)) / 2;
      if (medio.dx < 20 || medio.dx > _tam.width - 20 || medio.dy < 60 || medio.dy > _tam.height || f < 0.42) continue;
      var giro = (b - a).direction;
      if (giro > pi / 2) giro -= pi;
      if (giro < -pi / 2) giro += pi;
      final (contorno, letra) = _texto(r.nombre);
      final e = (13 * f).clamp(11.0, 15.0) / 13;
      final ancho = letra.width * e;
      if (ancho > (b - a).distance + 30) continue;
      final lugar = Rect.fromCenter(
        center: medio,
        width: cos(giro).abs() * ancho + 18,
        height: sin(giro).abs() * ancho + 22,
      );
      if (usados.any(lugar.overlaps)) continue;
      usados.add(lugar);
      veces.update(r.nombre, (n) => n + 1, ifAbsent: () => 1);
      lienzo.save();
      lienzo.translate(medio.dx, medio.dy);
      lienzo.rotate(giro);
      lienzo.scale(e);
      final esquina = Offset(-letra.width / 2, -letra.height / 2);
      contorno.paint(lienzo, esquina);
      letra.paint(lienzo, esquina);
      lienzo.restore();
    }
  }

  void _radar(Canvas lienzo, Offset p) {
    for (final corrido in const [0.0, 1 / 3, 2 / 3]) {
      final k = (m.radar + corrido) % 1;
      final r = 15 + 157 * k;
      final fuerza = 0.9 * (1 - k);
      lienzo.drawCircle(
        p,
        r,
        Paint()
          ..shader = ui.Gradient.radial(p, r, [
            _amarillo.withValues(alpha: 0),
            _amarillo.withValues(alpha: 0.53 * fuerza),
          ], [0.35, 1]),
      );
      lienzo.drawCircle(
        p,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _amarillo.withValues(alpha: fuerza),
      );
    }
  }

  void _moto(Canvas lienzo, Offset p) {
    final w = m.widget;
    final c = m.camino;
    lienzo.drawCircle(p + const Offset(0, 5), 23, _sombra);
    lienzo.drawCircle(p, 23, Paint()..color = Colors.white);
    lienzo.drawCircle(p, 20, Paint()..color = _tinta);
    lienzo.save();
    lienzo.translate(p.dx, p.dy);
    lienzo.rotate((c != null && w.enCamino ? c.rumbo(m.avance) : w.rumbo) - m.h);
    lienzo.drawPath(
      Path()
        ..moveTo(0, -12)
        ..lineTo(9, 10)
        ..lineTo(0, 5)
        ..lineTo(-9, 10)
        ..close(),
      Paint()..color = _amarillo,
    );
    lienzo.restore();
  }

  static final _sombra = Paint()
    ..color = const Color(0x55000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

  void _pin(Canvas lienzo, Offset p, PinDeMapa pin) {
    final (fondo, dibujo) = pin.oscuro ? (_tinta, _amarillo) : (_amarillo, _tinta);
    final c = p - const Offset(0, 32);
    final gota = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: c, radius: 21)),
      Path()..addPolygon([c + const Offset(-15, 14.5), p - const Offset(0, 2), c + const Offset(15, 14.5)], true),
    );
    lienzo.drawPath(gota.shift(const Offset(0, 4)), _sombra);
    lienzo.drawPath(
      gota,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 6,
    );
    lienzo.drawPath(gota, Paint()..color = fondo);
    final icono = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(pin.icono.codePoint),
        style: TextStyle(
          fontFamily: pin.icono.fontFamily,
          package: pin.icono.fontPackage,
          fontSize: 23,
          height: 1,
          color: dibujo,
          fontVariations: const [FontVariation('FILL', 1)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    icono.paint(lienzo, c - Offset(icono.width / 2, icono.height / 2));

    final texto = TextPainter(
      text: TextSpan(text: pin.texto, style: MyType.labelMd.copyWith(color: tinta.textoCartel, fontSize: 13)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 170);
    // Que el cartel no se salga por el costado aunque el pin esté en el borde.
    final medio = (texto.width + 20) / 2;
    final x = _tam.width > medio * 2 + 16 ? c.dx.clamp(medio + 8, _tam.width - medio - 8) : c.dx;
    final caja = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, c.dy - 39), width: medio * 2, height: 26),
      const Radius.circular(13),
    );
    lienzo.drawRRect(caja.shift(const Offset(0, 3)), _sombra);
    lienzo.drawRRect(caja, Paint()..color = tinta.cartel);
    texto.paint(lienzo, Offset(caja.center.dx - texto.width / 2, caja.center.dy - texto.height / 2));
  }
}

class Trazo {
  Trazo(List lista, {this.clase = 1, this.nombre = ''})
      : puntos = [
          for (var i = 0; i < lista.length; i += 2)
            Offset((lista[i] as num).toDouble(), (lista[i + 1] as num).toDouble()),
        ];

  final int clase;
  final String nombre;
  final List<Offset> puntos;

  late final Rect caja = () {
    var c = Rect.fromPoints(puntos.first, puntos.first);
    for (final p in puntos) {
      c = c.expandToInclude(Rect.fromPoints(p, p));
    }
    // Una calle recta da una caja sin ancho, y esa no se cruza con nada.
    return c.inflate(1);
  }();
}

/// Las calles, plazas y arroyos de la zona (assets/calles.json).
class Calles {
  Calles._(Map<String, dynamic> j)
      : calles = [
          for (final c in j['calles'] as List) Trazo(c[2] as List, clase: c[0] as int, nombre: c[1] as String),
        ]..sort((a, b) => a.clase - b.clase),
        plazas = [for (final p in j['plazas'] as List) Trazo(p as List)],
        aguas = [for (final a in j['aguas'] as List) Trazo(a as List)] {
    for (final c in calles) {
      if (c.nombre.isEmpty) continue;
      // El nombre va en el tramo más largo, que es donde entra.
      var k = 1;
      var largo = 0.0;
      for (var i = 1; i < c.puntos.length; i++) {
        final l = (c.puntos[i] - c.puntos[i - 1]).distance;
        if (l > largo) {
          largo = l;
          k = i;
        }
      }
      final a = c.puntos[k - 1], b = c.puntos[k];
      nombres.add((nombre: c.nombre, clase: c.clase, a: a, b: b, largo: largo, caja: Rect.fromPoints(a, b).inflate(1)));
    }
    nombres.sort((x, y) => x.clase != y.clase ? y.clase - x.clase : y.largo.compareTo(x.largo));
  }

  final List<Trazo> calles;
  final List<Trazo> plazas;
  final List<Trazo> aguas;
  final nombres = <({String nombre, int clase, Offset a, Offset b, double largo, Rect caja})>[];

  static Future<Calles>? _cargadas;

  static Future<Calles> cargar() => _cargadas ??= () async {
        final datos = await rootBundle.load('assets/calles.json');
        return Calles._(jsonDecode(utf8.decode(datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes))));
      }();
}
