// El inicio de la administración, sin base.
//
// Existe por dos errores concretos:
//
// - El panel leía sus consultas con `.value ?? const []`, así que una consulta
//   caída se veía igual que una sin datos: ceros y un cartel verde. Un error se
//   tiene que ver como error, y el verde solo salir cuando contestaron todas.
// - Había tres locales que no podían vender (sin horarios, sin productos) y
//   ocho papeles sin mirar, y el inicio decía que no había nada pendiente.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya/comun/credenciales.dart';
import 'package:modo_ya/features/admin/dashboard_page.dart';

import 'soporte.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Sin bajar tipografias por HTTPS: dejan temporizadores pendientes al cerrar.
  GoogleFonts.config.allowRuntimeFetching = false;
  // Lo mismo que hace main(): sin esto `Formato.hora` no sabe formatear en es_AR.
  initializeDateFormatting('es_AR');

  // El Scaffold lo pone el contenedor de cada rol, no la pantalla.
  Widget app(Widget pantalla) => MaterialApp(
    theme: MyTheme.claro,
    home: Scaffold(body: pantalla),
  );

  // Las consultas del panel, vacias salvo las que se pisen. Sin tipo de
  // retorno a proposito: `Override` no sale del paquete publico de Riverpod.
  consultas({
    Stream<List<Comercio>>? comercios,
    Stream<List<Repartidor>>? riders,
    Stream<List<Envio>>? envios,
    Stream<List<Preinscripcion>>? preinscripciones,
    Stream<List<Pedido>>? pedidos,
    Map<String, EstadoDeLocal> estados = const {},
    List<DevolucionTrabada> trabadas = const [],
    List<AbandonoDeEnvio> abandonos = const [],
  }) => [
    ...panelSinBase(estados: estados, trabadas: trabadas, abandonos: abandonos),
    todosLosPedidosProvider.overrideWith((ref) => pedidos ?? Stream.value(const [])),
    todosLosComerciosProvider.overrideWith((ref) => comercios ?? Stream.value(const [])),
    todosLosRepartidoresProvider.overrideWith((ref) => riders ?? Stream.value(const [])),
    enviosActivosProvider.overrideWith((ref) => envios ?? Stream.value(const [])),
    preinscripcionesProvider.overrideWith((ref) => preinscripciones ?? Stream.value(const [])),
  ];

  const verde = 'No hay nada para resolver.';

  group('Cuando una consulta falla', () {
    testWidgets('se ve el error y se puede reintentar, no que está todo bien', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: consultas(envios: Stream.error(const ErrorModoYa('Sin conexión.'))),
          child: app(const DashboardPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No pudimos cargar esto'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      expect(find.text(verde), findsNothing);
    });

    testWidgets('alcanza con que falle una', (tester) async {
      for (final override in [
        consultas(comercios: Stream.error(const ErrorModoYa('x'))),
        consultas(riders: Stream.error(const ErrorModoYa('x'))),
        consultas(envios: Stream.error(const ErrorModoYa('x'))),
        consultas(preinscripciones: Stream.error(const ErrorModoYa('x'))),
      ]) {
        await tester.pumpWidget(ProviderScope(key: UniqueKey(), overrides: override, child: app(const DashboardPage())));
        await tester.pumpAndSettle();

        expect(find.text('No pudimos cargar esto'), findsOneWidget);
      }
    });
  });

  const local = Comercio(
    id: 'c2',
    nombre: 'Heladería del Sur',
    rubro: 'Heladería',
    direccion: Direccion(calle: 'Saturnino Torres 300', lat: -35.47, lng: -69.58),
    telefono: '2604111222',
    aprobacion: EstadoAprobacion.aprobado,
  );

  for (final (formato, tamanio) in anchos) {
    testWidgets('sin nada pendiente lo dice, y cómo viene el día ($formato)', (tester) async {
      enPantalla(tester, tamanio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: consultas(
            comercios: Stream.value(const [local]),
            estados: const {'c2': EstadoDeLocal(conHorarios: true, productos: 8)},
          ),
          child: app(const DashboardPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(verde), findsOneWidget);
      expect(find.text(r'$184.300'), findsOneWidget);
      expect(find.text('vendido en 12 pedidos'), findsOneWidget);
    });

    testWidgets('un local que no puede vender está en la lista y se abre ahí ($formato)', (tester) async {
      await sinLaAtribucionDelMapa(() async {
        enPantalla(tester, tamanio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...consultas(
                comercios: Stream.value(const [local]),
                estados: const {'c2': EstadoDeLocal(conHorarios: false, productos: 0)},
              ),
              usuarioDeCuentaProvider.overrideWith((ref, _) async => 'heladeria.del.sur@modoya.app'),
            ],
            child: app(const DashboardPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(verde), findsNothing);
        expect(find.text('Le falta: horarios, productos'), findsOneWidget);

        final fila = find.text('Heladería del Sur todavía no puede vender');
        await tester.ensureVisible(fila);
        await tester.pumpAndSettle();
        await tester.tap(fila);
        await tester.pumpAndSettle();

        expect(find.text('Le falta para vender'), findsOneWidget);
        expect(find.widgetWithText(MyBoton, 'Avisarle qué le falta'), findsOneWidget);
        expect(find.widgetWithText(MyBoton, 'Llamar'), findsOneWidget);
        expect(find.text('Suspender cuenta'), findsOneWidget);
      });
    });
  }

  testWidgets('lo que salió mal y el que se bajó también están', (tester) async {
    enPantalla(tester, const Size(360, 800));
    await tester.pumpWidget(
      ProviderScope(
        overrides: consultas(
          trabadas: const [(pedidoId: 'p', envioId: null, codigo: 'MY-1', cliente: 'Leo', monto: 9800)],
          abandonos: [
            AbandonoDeEnvio.fromRow({
              'id': 'a',
              'envio_id': 'e',
              'repartidor_id': 'r',
              'rider': 'Bruno',
              'motivo': 'Se me pinchó la rueda',
              'creado_en': DateTime.now().toIso8601String(),
              'ya_cobrado': false,
            }),
          ],
        ),
        child: app(const DashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Una devolución no salió'), findsOneWidget);
    expect(find.text('Bruno se bajó de un envío'), findsOneWidget);
    expect(find.text('Se me pinchó la rueda'), findsOneWidget);
  });

  testWidgets('el que se anotó en la web se ve y se suma sin salir del inicio', (tester) async {
    enPantalla(tester, const Size(360, 800));
    await tester.pumpWidget(
      ProviderScope(
        overrides: consultas(
          preinscripciones: Stream.value([
            Preinscripcion(
              id: 'p1',
              tipo: TipoPreinscripcion.rider,
              nombre: 'Lucas Gómez',
              whatsapp: '2604999888',
              estado: EstadoPreinscripcion.pendiente,
              creadoEn: DateTime(2026, 10, 26),
              datos: const {'vehiculo': 'Moto'},
            ),
          ]),
        ),
        child: app(const DashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lucas Gómez quiere sumarse'));
    await tester.pumpAndSettle();

    expect(find.text('Lucas Gómez'), findsOneWidget);
    expect(find.widgetWithText(MyBoton, 'Sumarlo a MODO YA'), findsOneWidget);
    expect(find.widgetWithText(MyBoton, 'Ya lo contacté'), findsOneWidget);
  });
}
