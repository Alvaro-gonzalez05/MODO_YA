// La navegación, sin GPS ni servidor: que siga el camino, avise los giros a
// tiempo y pida otro cuando el rider se sale.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya_repartidor/navegacion/camino.dart';
import 'package:modo_ya_repartidor/navegacion/guia.dart';

void main() {
  final c = MyMapa.centroMalargue;
  // Una cuadra larga al norte y otra al este: una sola esquina, a la derecha.
  LatLng en(double norte, double este) => LatLng(c.latitude + norte / 111132, c.longitude + este / 90660);
  final ruta = MyRuta(
    puntos: [en(0, 0), en(400, 0), en(400, 300)],
    duracion: const Duration(minutes: 2),
    giros: const [MyGiro(indice: 1, tipo: 'derecha', calle: 'Av. San Martín')],
  );

  Position gps(LatLng p, {double rumbo = 0, double precision = 5}) => Position(
        latitude: p.latitude,
        longitude: p.longitude,
        timestamp: DateTime(2026, 12, 24),
        accuracy: precision,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: rumbo,
        headingAccuracy: 0,
        speed: 8,
        speedAccuracy: 0,
      );

  test('el camino sabe cuánto falta y dónde hay que doblar', () {
    final camino = Camino(ruta);
    expect(camino.largo, closeTo(700, 5));
    expect(camino.proximoGiro(0).tipo, 'derecha');
    expect(camino.proximoGiro(0).en, closeTo(400, 2));
    expect(camino.proximoGiro(410).tipo, 'llegada');
    expect(camino.pegar(aMetros(en(200, 12)), 180).s, closeTo(200, 3));
    expect(camino.pegar(aMetros(en(200, 12)), 180).lejos, closeTo(12, 1));
    expect(camino.faltan(350).inSeconds, closeTo(60, 2));
  });

  test('avisa el giro de lejos y otra vez en la esquina, una sola vez cada uno', () async {
    final posicion = ValueNotifier<Position?>(gps(en(0, 0)));
    final dicho = <String>[];
    final guia = Guia(
      destino: en(400, 300),
      nombre: 'lo de Ana',
      gps: posicion,
      decir: (t) async => dicho.add(t),
      pedir: ({required desde, required hasta}) async => ruta,
    );
    addTearDown(guia.dispose);
    await Future<void>.delayed(Duration.zero);

    for (var m = 20.0; m <= 390; m += 10) {
      posicion.value = gps(en(m, 0));
    }
    for (var m = 10.0; m <= 300; m += 10) {
      posicion.value = gps(en(400, m), rumbo: 90);
    }

    expect(dicho, [
      'En 400 metros, doblá a la derecha en avenida San Martín',
      'Doblá a la derecha en avenida San Martín',
      'En 300 metros, llegás a lo de Ana',
      'Llegás a lo de Ana',
    ]);
    expect(guia.cerca, isTrue);
  });

  test('si se sale pide otro camino, pero no por un salto suelto del GPS', () async {
    final posicion = ValueNotifier<Position?>(gps(en(0, 0)));
    var pedidos = 0;
    final guia = Guia(
      destino: en(400, 300),
      nombre: 'x',
      gps: posicion,
      pedir: ({required desde, required hasta}) async {
        pedidos++;
        return ruta;
      },
    );
    addTearDown(guia.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(pedidos, 1);

    posicion.value = gps(en(100, -90));
    posicion.value = gps(en(110, 0));
    expect(guia.enCamino, isTrue, reason: 'fue un salto');

    // Con mala puntería tampoco.
    for (var i = 0; i < 5; i++) {
      posicion.value = gps(en(120, -90.0 - i), precision: 80);
    }
    expect(guia.enCamino, isTrue);

    for (var i = 0; i < 3; i++) {
      posicion.value = gps(en(120, -90.0 - i));
    }
    expect(guia.enCamino, isFalse);
  });

  test('sin servidor de rutas lo dice y no inventa un camino', () async {
    final guia = Guia(
      destino: en(400, 300),
      nombre: 'x',
      gps: ValueNotifier<Position?>(gps(en(0, 0))),
      pedir: ({required desde, required hasta}) async => MyRuta(puntos: [desde, hasta], esRecta: true),
    );
    addTearDown(guia.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(guia.camino, isNull);
    expect(guia.sinRuta, isTrue);
  });
}
