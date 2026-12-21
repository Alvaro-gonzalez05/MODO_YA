import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:modo_ya/features/cliente/carrito.dart';
import 'package:modo_ya/features/cliente/pedir_mandado_page.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'soporte.dart';

class _EnviosDePrueba extends EnviosRepository {
  int cotizaciones = 0;
  int pedidos = 0;
  String? queRetirar;
  String? destino;

  @override
  Future<({int total, double distanciaKm, int minutos})> cotizarMandado({
    required double origenLat,
    required double origenLng,
    required double destinoLat,
    required double destinoLng,
  }) async {
    cotizaciones++;
    return (total: 2500, distanciaKm: 2.4, minutos: 15);
  }

  @override
  Future<String> pedirMandado({
    required String origenCalle,
    required double origenLat,
    required double origenLng,
    required String destinoCalle,
    required double destinoLat,
    required double destinoLng,
    required String queRetirar,
    String? destinoReferencia,
  }) async {
    pedidos++;
    this.queRetirar = queRetirar;
    destino = destinoCalle;
    return 'envio-de-prueba';
  }
}

const _casa = DireccionCliente(id: 'casa', alias: 'Casa', calle: 'San Martín 500', lat: -35.47, lng: -69.59, referencia: 'Timbre 2');
const _trabajo = DireccionCliente(id: 'trabajo', alias: 'Trabajo', calle: 'Av. Roca 420', lat: -35.48, lng: -69.58);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> abrir(WidgetTester tester, EnviosRepository envios) => tester.pumpWidget(
        ProviderScope(
          overrides: [
            direccionActualProvider.overrideWithValue(_casa),
            direccionesProvider.overrideWith((_) => Stream.value(const [_casa, _trabajo])),
            enviosRepositoryProvider.overrideWithValue(envios),
          ],
          child: MaterialApp(theme: MyTheme.claro, home: const Scaffold(body: PedirMandadoPage())),
        ),
      );

  bool encendido(WidgetTester tester, String boton) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, boton)).onPressed != null;

  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto));
    await tester.pump();
    await tester.tap(find.text(texto));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('con direcciones guardadas se pide sin escribir ninguna', (tester) async {
    enPantalla(tester, const Size(360, 800));
    final envios = _EnviosDePrueba();
    await abrir(tester, envios);
    await tester.pumpAndSettle();

    expect(find.text('Paso 1 de 4'), findsOneWidget);
    expect(encendido(tester, 'Continuar'), isFalse, reason: 'todavía no dijo qué lleva');
    await tocar(tester, 'Llaves');
    await tester.enterText(find.byType(TextFormField), 'las de Marcela');
    await tocar(tester, 'Continuar');

    expect(find.text('¿De dónde lo retira?'), findsOneWidget);
    await tocar(tester, 'Trabajo');
    await tocar(tester, 'Continuar');

    expect(find.text('¿A dónde lo lleva?'), findsOneWidget);
    expect(find.text('Trabajo'), findsNothing, reason: 'ahí es donde lo retira');
    expect(envios.cotizaciones, 0);
    await tocar(tester, 'Ver cuánto sale');

    expect(find.text(Formato.pesos(2500)), findsOneWidget);
    expect(find.text('Llaves: las de Marcela'), findsOneWidget);
    expect(find.text('Av. Roca 420'), findsOneWidget);
    expect(find.text('San Martín 500'), findsOneWidget);
    expect(find.text('Timbre 2'), findsOneWidget);
    expect(envios.cotizaciones, 1);
    expect(envios.pedidos, 0, reason: 'falta confirmarlo');
    expect(tester.takeException(), isNull);
  });

  testWidgets('retirar y entregar en el mismo lugar no se puede', (tester) async {
    enPantalla(tester, const Size(360, 800));
    await abrir(tester, _EnviosDePrueba());
    await tester.pumpAndSettle();
    await tocar(tester, 'Un sobre');
    await tocar(tester, 'Continuar');
    // Casa venía elegida como destino: al usarla para retirar, se suelta.
    await tocar(tester, 'Casa');
    await tocar(tester, 'Continuar');
    expect(find.text('Elegí a dónde lo lleva.'), findsOneWidget);
    expect(encendido(tester, 'Ver cuánto sale'), isFalse);
  });

  testWidgets('otra dirección pide escribirla y marcarla, y volver no la pierde', (tester) async {
    enPantalla(tester, const Size(360, 800));
    await sinLaAtribucionDelMapa(() async {
      await abrir(tester, _EnviosDePrueba());
      await tester.pumpAndSettle();
      await tocar(tester, 'Otra cosa');
      expect(encendido(tester, 'Continuar'), isFalse, reason: 'hay que decir qué es');
      await tester.enterText(find.byType(TextFormField), 'Una torta');
      await tester.pumpAndSettle();
      await tocar(tester, 'Continuar');

      // Abre el mapa con el buscador; si se vuelve sin elegir, pide marcarla.
      await tocar(tester, 'Otra dirección');
      await tester.tap(find.byIcon(Symbols.close));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Villegas 315');
      await tester.pumpAndSettle();
      expect(find.text('Falta marcarla en el mapa.'), findsOneWidget);
      await tocar(tester, 'Marcar en el mapa');
      expect(find.text('Villegas 315'), findsOneWidget, reason: 'el buscador arranca con lo escrito');
      await tocar(tester, 'Usar este punto');
      await tocar(tester, 'Continuar');

      expect(find.text('Paso 3 de 4'), findsOneWidget);
      await tocar(tester, 'Atrás');
      expect(find.text('Villegas 315'), findsOneWidget);
      expect(encendido(tester, 'Continuar'), isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
