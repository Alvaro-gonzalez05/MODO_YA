import 'dart:async';
import 'dart:math';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:my_ui/my_ui.dart';

import 'camino.dart';

/// Lleva al rider hasta un punto: pide el camino, lo sigue con el GPS, avisa
/// los giros y, si se sale, pide otro.
class Guia extends ChangeNotifier {
  Guia({
    required this.destino,
    required this.nombre,
    required this.gps,
    LatLng? desde,
    this._decir,
    this._pedir = MyMapa.ruta,
  }) {
    if (desde != null) {
      _aca = desde;
      yo = aMetros(desde);
      _buscar();
    }
    gps.addListener(_leer);
    _leer();
    // Sin señal al salir, o quieto en la puerta del local: el GPS puede no
    // volver a hablar, así que el que insiste es el reloj.
    _reintento = Timer.periodic(const Duration(seconds: 15), (_) {
      if (camino == null) _buscar();
    });
  }

  final LatLng destino;

  /// Cómo se nombra el destino al hablar.
  final String nombre;
  final ValueListenable<Position?> gps;
  final Future<void> Function(String)? _decir;
  final Future<MyRuta> Function({required LatLng desde, required LatLng hasta}) _pedir;
  late final Timer _reintento;

  Camino? camino;
  Offset? yo;
  double rumbo = 0;
  double velocidad = 0;

  /// Metros recorridos de [camino].
  double avance = 0;

  /// Va por el camino marcado (y no por otra calle).
  bool enCamino = false;

  /// El servidor de rutas no contestó.
  bool sinRuta = false;

  LatLng? _aca;
  Position? _ultima;
  var _afuera = 0;
  var _buscando = false;
  var _cerrada = false;
  DateTime? _pedidoEn;
  String? _dicho;

  double get falta => camino == null ? double.infinity : camino!.largo - avance;

  /// Ya está en la cuadra: es momento de ofrecerle "Ya llegué".
  bool get cerca => (enCamino && falta < 80) || (yo != null && (yo! - aMetros(destino)).distance < 60);

  Future<void> _buscar() async {
    final desde = _aca;
    if (desde == null || _buscando || _cerrada) return;
    _buscando = true;
    _pedidoEn = DateTime.now();
    final r = await _pedir(desde: desde, hasta: destino);
    _buscando = false;
    if (_cerrada) return;
    if (r.esRecta) {
      // Si ya tenía un camino, sigue con ese: mejor el viejo que ninguno.
      sinRuta = camino == null;
    } else {
      camino = Camino(r);
      sinRuta = false;
      enCamino = true;
      avance = 0;
      _afuera = 0;
      _dicho = null;
      _ubicar();
    }
    notifyListeners();
  }

  void _leer() {
    final p = gps.value;
    if (p == null || identical(p, _ultima)) return;
    _ultima = p;
    _aca = LatLng(p.latitude, p.longitude);
    yo = aMetros(_aca!);
    velocidad = p.speed.isFinite && p.speed > 1 ? p.speed : 0;
    // Parado, el rumbo del GPS gira solo.
    if (velocidad > 1.5 && p.heading.isFinite) rumbo = p.heading * pi / 180;
    if (camino == null) {
      _buscar();
    } else {
      _ubicar();
    }
    notifyListeners();
  }

  void _ubicar() {
    final c = camino!;
    final (:s, :lejos) = c.pegar(yo!, avance);
    if (lejos <= 35) {
      enCamino = true;
      _afuera = 0;
      // Un pasito para atrás es el GPS y no la moto.
      if (s > avance || avance - s > 20) avance = s;
      _avisar();
      return;
    }
    // Con mala puntería (entre edificios, recién prendido) no se puede decir
    // que se salió: recalcular ahí es marearlo.
    if ((_ultima?.accuracy ?? 0) > 40) return;
    if (++_afuera < 3) return;
    enCamino = false;
    final hace = _pedidoEn == null ? null : DateTime.now().difference(_pedidoEn!);
    if (hace == null || hace > const Duration(seconds: 8)) _buscar();
  }

  void _avisar() {
    final c = camino!;
    if (!c.diceLosGiros && falta > 70) return;
    final g = c.proximoGiro(avance);
    final faltan = g.en - avance;
    final clave = '${g.en.round()} ${faltan < 70}';
    if (clave == _dicho) return;
    _dicho = clave;
    _decir?.call(fraseDeGiro(g, faltan, destino: nombre));
  }

  @override
  void dispose() {
    _cerrada = true;
    _reintento.cancel();
    gps.removeListener(_leer);
    super.dispose();
  }
}
