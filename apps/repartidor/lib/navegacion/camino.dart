import 'dart:math';
import 'dart:ui';

import 'package:my_ui/my_ui.dart';

/// Las cuentas de la navegación, sin nada de pantalla.
///
/// Todo va en metros desde el centro del pueblo, con x al este e y al **sur**
/// (como la pantalla y como assets/calles.json): en 15 km la curvatura de la
/// Tierra no se nota y se ahorra trigonometría en cada cuadro.
const _ky = 111132.0;
final _kx = 111320 * cos(MyMapa.centroMalargue.latitude * pi / 180);

Offset aMetros(LatLng p) => Offset(
      (p.longitude - MyMapa.centroMalargue.longitude) * _kx,
      (MyMapa.centroMalargue.latitude - p.latitude) * _ky,
    );

/// Un giro con la distancia, en metros desde la salida, a la que hay que darlo.
typedef GiroEn = ({double en, String tipo, String? calle});

class Camino {
  Camino(MyRuta ruta)
      : puntos = [for (final p in ruta.puntos) aMetros(p)],
        duracion = ruta.duracion {
    for (var i = 1; i < puntos.length; i++) {
      _hasta.add(_hasta.last + (puntos[i] - puntos[i - 1]).distance);
    }
    giros = [
      for (final g in ruta.giros)
        if (g.tipo != 'llegada' && g.indice < puntos.length) (en: _hasta[g.indice], tipo: g.tipo, calle: g.calle),
      (en: largo, tipo: 'llegada', calle: null),
    ];
  }

  final List<Offset> puntos;
  final Duration? duracion;

  /// Termina siempre en la llegada.
  late final List<GiroEn> giros;

  final _hasta = <double>[0];
  double get largo => _hasta.last;

  /// El servidor no siempre dice los giros: sin ellos solo se dibuja el camino.
  bool get diceLosGiros => giros.length > 1;

  int _tramoDe(double s) {
    var i = 1;
    while (i < _hasta.length - 1 && _hasta[i] < s) {
      i++;
    }
    return i;
  }

  Offset en(double s) {
    final m = s.clamp(0.0, largo);
    final i = _tramoDe(m);
    final d = _hasta[i] - _hasta[i - 1];
    return Offset.lerp(puntos[i - 1], puntos[i], d == 0 ? 0 : (m - _hasta[i - 1]) / d)!;
  }

  /// Hacia dónde va el camino en [s], en radianes desde el norte y en el
  /// sentido del reloj. Mira un poco para adelante, así el mapa empieza a
  /// girar antes de la esquina.
  double rumbo(double s) {
    final d = en(s + 9) - en(s - 5);
    return atan2(d.dx, -d.dy);
  }

  List<Offset> tramo(double desde, double hasta) => [
        en(desde),
        for (var i = 0; i < puntos.length; i++)
          if (_hasta[i] > desde && _hasta[i] < hasta) puntos[i],
        en(hasta),
      ];

  GiroEn proximoGiro(double s) => giros.firstWhere((g) => g.en > s + 1, orElse: () => giros.last);

  /// En qué parte del camino está [p] y a cuántos metros de él.
  ///
  /// Busca primero cerca de donde venía: un camino que pasa dos veces por la
  /// misma calle, o ida y vuelta por la avenida, haría saltar la posición.
  ({double s, double lejos}) pegar(Offset p, double venia) {
    final cerca = _pegarEntre(p, venia - 40, venia + 400);
    return cerca.lejos <= 40 ? cerca : _pegarEntre(p, 0, largo);
  }

  ({double s, double lejos}) _pegarEntre(Offset p, double desde, double hasta) {
    var mejor = (s: _adentro(desde), lejos: double.infinity);
    for (var i = 1; i < puntos.length; i++) {
      if (_hasta[i] < desde || _hasta[i - 1] > hasta) continue;
      final a = puntos[i - 1];
      final ab = puntos[i] - a;
      final l2 = ab.distanceSquared;
      final k = l2 == 0 ? 0.0 : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / l2).clamp(0.0, 1.0);
      final lejos = (a + ab * k - p).distance;
      if (lejos < mejor.lejos) mejor = (s: _hasta[i - 1] + sqrt(l2) * k, lejos: lejos);
    }
    return mejor;
  }

  double _adentro(double s) => s.clamp(0.0, largo);

  /// Lo que falta desde [s]. Sin la duración del servidor, a 25 km/h.
  Duration faltan(double s) {
    final metros = largo - _adentro(s);
    final total = duracion;
    return total == null || largo == 0
        ? Duration(seconds: (metros / 7).round())
        : total * (metros / largo);
  }
}

/// "350 m", "1,2 km". De a diez metros: el GPS no da para más y el número
/// bailando distrae.
String distanciaCorta(double metros) => metros >= 1000
    ? '${(metros / 1000).toStringAsFixed(1).replaceAll('.', ',')} km'
    : metros < 15
        ? 'Ahora'
        : '${(metros / 10).round() * 10} m';

/// Cómo se dice cada giro.
String textoDeGiro(String tipo) => switch (tipo) {
      'izquierda' => 'Doblá a la izquierda',
      'derecha' => 'Doblá a la derecha',
      'leve_izquierda' => 'Seguí por la izquierda',
      'leve_derecha' => 'Seguí por la derecha',
      'cerrada_izquierda' => 'Doblá bien cerrado a la izquierda',
      'cerrada_derecha' => 'Doblá bien cerrado a la derecha',
      'vuelta' => 'Pegá la vuelta',
      'rotonda' => 'Tomá la rotonda',
      'llegada' => 'Llegás',
      _ => 'Seguí derecho',
    };

/// Lo que dice la voz: de lejos avisa a cuánto, y encima de la esquina no.
String fraseDeGiro(GiroEn g, double falta, {required String destino}) {
  final que = g.tipo == 'llegada'
      ? 'Llegás a $destino'
      : '${textoDeGiro(g.tipo)}${g.calle == null ? '' : ' en ${g.calle!.replaceAll('Av.', 'avenida').replaceAll('Gral.', 'general').replaceAll('Cte.', 'comandante')}'}';
  if (falta < 70) return que;
  final metros = (falta / 50).round() * 50;
  final cuanto = metros >= 1000
      ? '${(metros / 1000).toStringAsFixed(1).replaceAll('.0', '').replaceAll('.', ',')} ${metros < 1050 ? 'kilómetro' : 'kilómetros'}'
      : '$metros metros';
  return 'En $cuanto, ${que[0].toLowerCase()}${que.substring(1)}';
}
