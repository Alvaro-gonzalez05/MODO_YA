// La lista de pedidos del local en todos los anchos, y el detalle que se abre
// al tocar uno.
//
// Desde el rediseño es una lista del día con filtros, no un tablero: lo que hay
// que atender está en el inicio. Existe porque antes los nombres y las
// direcciones largas desbordaban en los anchos de tableta, y porque tocar un
// pedido mandaba a otra pestaña en vez de mostrarlo.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya/features/comercio/pedidos_local_page.dart';

/// Anota lo que se le pide en vez de pegarle a la base.
class _PedidosFalso implements PedidosRepository {
  String? aceptado;
  (String, String)? rechazado;

  @override
  Future<void> aceptar(String id) async => aceptado = id;

  @override
  Future<void> rechazar(String id, String motivo) async => rechazado = (id, motivo);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  initializeDateFormatting('es_AR');

  final ahora = DateTime.now();

  Pedido pedido(String id, EstadoPedido estado, {String? nota, DateTime? creado}) => Pedido(
        id: id,
        codigo: 'MY-$id',
        estado: estado,
        // Nombres y direcciones largos a propósito: es lo que desborda.
        clienteNombre: 'María Fernanda de los Ángeles Gutiérrez',
        clienteTelefono: '2604 555-1290',
        comercioId: 'c1',
        comercioNombre: 'El Local',
        entrega: const Direccion(calle: 'Avenida General San Martín 1450', referencia: 'Portón verde al lado del kiosco'),
        subtotal: 1250000,
        costoEnvio: 4200,
        total: 1254200,
        creadoEn: creado ?? ahora.subtract(const Duration(minutes: 7)),
        pagadoEn: ahora.subtract(const Duration(minutes: 6)),
        metodoPago: MetodoPago.mercadoPago,
        envioId: 'e$id',
        nota: nota,
        items: const [
          PedidoItem(
            nombreProducto: 'Pizza muzzarella grande con aceitunas y morrones asados',
            cantidad: 2,
            precioUnitario: 500000,
            subtotal: 1000000,
            opciones: ['Tamaño: Grande', 'Agregados: Extra queso, Jamón cocido'],
            nota: 'sin cebolla por favor',
          ),
          PedidoItem(nombreProducto: 'Coca-Cola 1,5 L', cantidad: 1, precioUnitario: 250000, subtotal: 250000),
        ],
      );

  final todos = [
    pedido('0001', EstadoPedido.pagado, nota: 'Tocar timbre de arriba, el de abajo no anda desde hace un mes'),
    pedido('0002', EstadoPedido.aceptado),
    pedido('0003', EstadoPedido.enPreparacion),
    pedido('0004', EstadoPedido.listo),
    pedido('0005', EstadoPedido.enCamino),
    pedido('0006', EstadoPedido.entregado),
    pedido('0007', EstadoPedido.rechazado),
    // De ayer y cerrado: ya no es del día.
    pedido('0008', EstadoPedido.entregado, creado: ahora.subtract(const Duration(days: 1))),
  ];

  Future<void> mostrar(
    WidgetTester tester, {
    required double ancho,
    List<Pedido>? lista,
    PedidosRepository? repo,
  }) async {
    tester.view.physicalSize = Size(ancho, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        pedidosDelComercioProvider.overrideWith((ref) => Stream.value(lista ?? todos)),
        enviosDelComercioProvider.overrideWith((ref) => Stream.value(const [])),
        if (repo != null) pedidosRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(theme: MyTheme.claro, home: const Scaffold(body: PedidosLocalPage())),
    ));
    await tester.pumpAndSettle();
  }

  group('La lista no desborda', () {
    // Un desborde de Flutter es una excepción: si algún renglón no entra, el
    // test se cae solo.
    for (final ancho in [360.0, 768.0, 964.0, 1280.0]) {
      testWidgets('a $ancho px', (tester) async {
        await mostrar(tester, ancho: ancho);

        expect(tester.takeException(), isNull);
        expect(find.textContaining('MY-0001'), findsOneWidget);
      });
    }

    testWidgets('están todos los de hoy, y los de ayer cerrados no', (tester) async {
      await mostrar(tester, ancho: 360);

      for (var i = 1; i <= 7; i++) {
        expect(find.textContaining('MY-000$i'), findsOneWidget);
      }
      expect(find.textContaining('MY-0008'), findsNothing);
    });

    testWidgets('en la compu es una tabla', (tester) async {
      await mostrar(tester, ancho: 1280);

      for (final columna in ['PEDIDO', 'HORA', 'PRODUCTOS', 'TOTAL', 'ESTADO']) {
        expect(find.text(columna), findsOneWidget);
      }
    });
  });

  testWidgets('los filtros separan la cocina de la calle', (tester) async {
    await mostrar(tester, ancho: 360);

    // Aceptado y en preparación son lo mismo para la cocina.
    await tester.tap(find.text('En cocina (2)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('MY-0002'), findsOneWidget);
    expect(find.textContaining('MY-0003'), findsOneWidget);
    expect(find.textContaining('MY-0004'), findsNothing);

    // Listo y en camino: ya salió de la cocina.
    await tester.tap(find.text('En la calle (2)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('MY-0004'), findsOneWidget);
    expect(find.textContaining('MY-0005'), findsOneWidget);
    expect(find.textContaining('MY-0003'), findsNothing);
  });

  group('Tocar un pedido abre el detalle', () {
    testWidgets('en el celular, con todo lo que pidió y sus botones', (tester) async {
      final repo = _PedidosFalso();
      await mostrar(tester, ancho: 360, lista: [todos.first], repo: repo);

      await tester.tap(find.textContaining('MY-0001'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Pedido MY-0001'), findsOneWidget);
      expect(find.textContaining('QUÉ PIDIÓ'), findsOneWidget);
      // Las opciones van enteras en el detalle, una por renglón.
      expect(find.text('Agregados: Extra queso, Jamón cocido'), findsOneWidget);
      expect(find.text('2604 555-1290'), findsOneWidget);
      expect(find.text('Pagado con tarjeta en la app'), findsOneWidget);
      expect(find.textContaining('Respondé antes de las'), findsOneWidget);

      await tester.tap(find.text('Aceptar pedido'));
      await tester.pumpAndSettle();
      expect(repo.aceptado, '0001');
    });

    testWidgets('rechazar avisa de la penalidad y manda el motivo', (tester) async {
      final repo = _PedidosFalso();
      await mostrar(tester, ancho: 1280, lista: [todos.first], repo: repo);

      await tester.tap(find.textContaining('MY-0001'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rechazar').last);
      await tester.pumpAndSettle();

      expect(find.textContaining('penalidad en la liquidación'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Nos quedamos sin muzzarella');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Rechazar').last);
      await tester.pumpAndSettle();

      expect(repo.rechazado, ('0001', 'Nos quedamos sin muzzarella'));
    });

    testWidgets('un pedido en cocina tiene un solo paso: Listo', (tester) async {
      await mostrar(tester, ancho: 360, lista: [todos[1]]);

      await tester.tap(find.textContaining('MY-0002'));
      await tester.pumpAndSettle();

      expect(find.text('Listo'), findsOneWidget);
      expect(find.text('Empezar a preparar'), findsNothing);
      expect(find.text('Aceptar pedido'), findsNothing);
    });
  });
}
