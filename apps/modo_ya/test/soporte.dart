// Ayudas para las pruebas de pantallas a distintos anchos.
//
// No termina en `_test.dart` a propósito: no es una prueba, la usan las otras.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_core/my_core.dart';

/// Los tres anchos en los que tiene que andar cada pantalla de la
/// administración: celular, tableta y compu.
const anchos = [('celular', Size(360, 800)), ('tableta', Size(768, 1024)), ('compu', Size(1280, 900))];

/// Pone la ventana de la prueba en [tamanio] y la deja como estaba al final.
void enPantalla(WidgetTester tester, Size tamanio) {
  tester.view.physicalSize = tamanio;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Corre [cuerpo] dejando pasar un solo desborde: el de la atribución de
/// flutter_map ("© OpenStreetMap…") en un mapa angosto.
///
/// En las pruebas cada letra mide lo mismo que el alto de la fuente (no se
/// bajan las tipografías), así que ese renglón sale casi el doble de largo que
/// en un celular de verdad. No es nuestro y no se puede tocar desde acá; todo
/// otro desborde, incluido el de nuestras tarjetas alrededor del mapa, sigue
/// haciendo fallar la prueba.
///
/// Se restaura en un `finally` y no en `addTearDown`: el binding revisa que
/// `FlutterError.onError` haya vuelto a su lugar antes de correr los tearDown.
Future<void> sinLaAtribucionDelMapa(Future<void> Function() cuerpo) async {
  final anterior = FlutterError.onError;
  FlutterError.onError = (detalle) {
    final texto = detalle.toString();
    if (texto.contains('overflowed') && texto.contains('attribution_layer')) return;
    anterior?.call(detalle);
  };
  try {
    await cuerpo();
  } finally {
    FlutterError.onError = anterior;
  }
}

/// Toca un botón que se queda girando mientras hace lo suyo (`MyBotonAccion`
/// con un cartel de confirmar encima): con pumpAndSettle no termina nunca.
Future<void> tocarSinEsperar(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Lo que el panel de la administración lee de la base además de lo que pisa
/// cada prueba, vacío salvo lo que se pase.
List<Override> panelSinBase({
  List<Envio> envios = const [],
  List<Reclamo> reclamos = const [],
  PagoDePedido? pago,
  List<Devolucion> devoluciones = const [],
  List<DevolucionTrabada> trabadas = const [],
  Map<String, EstadoDeLocal> estados = const {},
  Map<String, CadaCuanto> acuerdos = const {},
  List<AbandonoDeEnvio> abandonos = const [],
  List<Liquidacion> historial = const [],
  List<AvisoDelPanel> avisos = const [],
}) =>
    [
      sesionProvider.overrideWithValue(
        const Sesion(usuarioId: 'a1', rol: RolUsuario.admin, nombre: 'Carolina Prueba'),
      ),
      todosLosEnviosProvider.overrideWith((ref) => Stream.value(envios)),
      envioProvider.overrideWith((ref, id) => Stream.value(envios.where((e) => e.id == id).firstOrNull)),
      reclamosProvider.overrideWith((ref) => Stream.value(reclamos)),
      pagoDePedidoProvider.overrideWith((ref, _) => Stream.value(pago)),
      devolucionesDePedidoProvider.overrideWith((ref, _) => Stream.value(devoluciones)),
      devolucionesTrabadasProvider.overrideWith((ref) => Stream.value(trabadas)),
      estadoDeLocalesProvider.overrideWith((ref) => Stream.value(estados)),
      acuerdosDePagoProvider.overrideWith((ref) => Stream.value(acuerdos)),
      abandonosProvider.overrideWith((ref, _) => Stream.value(abandonos)),
      historialLiquidacionesProvider.overrideWith((ref) => Stream.value(historial)),
      avisosDelPanelProvider.overrideWith((ref) => Stream.value(avisos)),
      avisosApagadosProvider.overrideWith((ref) async => const <String>{}),
      motivosDeRidersProvider.overrideWith((ref) async => const <String, String>{}),
      hoyEnPlataProvider.overrideWith((ref) => Stream.value((pedidos: 12, vendido: 184300, paraModoYa: 25030))),
      solicitudesRiderProvider.overrideWith((ref) => Stream.value(const [])),
      documentacionProvider.overrideWith((ref) => Stream.value(const [])),
      documentosExigidosProvider.overrideWith((ref) async => const []),
    ];
