// Liquidaciones de la administración a los tres anchos, sin base.
//
// Existe por dos cosas que se rompían en el celular y la tableta:
//
// - La tabla de seis o siete columnas de plata se dibujaba igual en una
//   tableta, con 80 px por columna, y la fila de una liquidación cerrada
//   (icono, textos, saldo y "Marcar pagada" en un solo renglón) no entraba en
//   360 px.
// - Cerrar una liquidación o cargarle algo se hacía desde la fila, lejos del
//   renglón por renglón. Ahora tocar la fila abre la hoja y las acciones
//   están adentro.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya/features/admin/liquidaciones_page.dart';

import 'soporte.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  initializeDateFormatting('es_AR');

  const local = PendienteComercio(
    comercioId: 'c1',
    comercio: 'Pizzería Don Luis de la Avenida San Martín',
    pedidos: 42,
    ventas: 1250000,
    cargos: 185000,
    total: 1065000,
  );
  const rider = PendienteRider(
    repartidorId: 'r1',
    rider: 'Juan Pérez',
    envios: 31,
    ganancias: 108500,
    efectivo: 42000,
    cargos: 4000,
    total: 62500,
  );
  final cerrada = Liquidacion(
    id: 'l1',
    nombre: 'Heladería del Sur',
    desde: DateTime(2026, 10, 13),
    hasta: DateTime(2026, 10, 19),
    aFavor: 980000,
    enContra: 120000,
    ajustes: 0,
    total: 860000,
    pagada: false,
    esComercio: true,
  );

  Future<_LiquidacionesFalso> mostrar(
    WidgetTester tester,
    Size tamanio, {
    Map<String, CadaCuanto> acuerdos = const {},
  }) async {
    enPantalla(tester, tamanio);
    final repo = _LiquidacionesFalso();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...panelSinBase(historial: [cerrada], acuerdos: acuerdos),
        liquidacionesRepositoryProvider.overrideWithValue(repo),
        todosLosComerciosProvider.overrideWith((ref) => Stream.value(const [])),
        todosLosRepartidoresProvider.overrideWith((ref) => Stream.value(const [])),
        pendientesComerciosProvider.overrideWith((ref, _) => Stream.value(const [local])),
        pendientesRidersProvider.overrideWith((ref, _) => Stream.value(const [rider])),
        detalleDeComercioProvider.overrideWith((ref, _) async => const []),
        cargosDelPeriodoComercioProvider.overrideWith((ref, _) async => const []),
        renglonesCerradosProvider.overrideWith((ref, _) async => const []),
        detalleDeRiderProvider.overrideWith((ref, _) async => const []),
        cargosDelPeriodoRiderProvider.overrideWith((ref, _) async => const []),
      ],
      child: MaterialApp(theme: MyTheme.claro, home: const Scaffold(body: LiquidacionesPage())),
    ));
    await tester.pumpAndSettle();
    return repo;
  }

  Future<void> tocar(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  for (final (formato, tamanio) in anchos) {
    group('En $formato', () {
      testWidgets('dice cuánto hay que pagar ahora, y a quiénes', (tester) async {
        await mostrar(tester, tamanio);

        // El local, el rider y la que quedó cerrada sin pagar.
        expect(find.text(r'$1.987.500'), findsOneWidget);
        expect(find.text('A 3 personas.'), findsOneWidget);
        expect(find.text('Toca ahora (3)'), findsOneWidget);
      });

      testWidgets('"Ya le pagué" cierra la cuenta desde el primer día sin pagar', (tester) async {
        final repo = await mostrar(tester, tamanio);

        await tocar(tester, find.text(local.comercio).first);
        expect(find.widgetWithText(MyBoton, 'Ver PDF'), findsOneWidget);
        expect(find.widgetWithText(MyBoton, 'Bajar PDF'), findsOneWidget);

        await tocarSinEsperar(tester, find.widgetWithText(MyBotonAccion, 'Ya le pagué'));
        expect(find.text(r'¿Ya le pagaste $1.065.000?'), findsOneWidget);
        await tester.tap(find.text('Sí, ya le pagué'));
        await tester.pumpAndSettle();

        final (id, desde, hasta) = repo.pagado!;
        expect(id, 'c1');
        // El pedido más viejo es del 3: una semana que quedó sin pagar entra.
        expect(desde, DateTime(2026, 11, 3));
        expect(hasta.weekday, DateTime.sunday);
      });

      testWidgets('una cerrada sin pagar entra con su botón y su PDF', (tester) async {
        await mostrar(tester, tamanio);
        await tocar(tester, find.text('Heladería del Sur'));

        expect(find.widgetWithText(MyBoton, 'Ya le pagué'), findsOneWidget);
        expect(find.widgetWithText(MyBoton, 'Ver PDF'), findsOneWidget);
      });
    });
  }
}

/// Los pedidos y cargos de una cuenta, y lo que se marcó como pagado.
class _LiquidacionesFalso implements LiquidacionesRepository {
  (String, DateTime, DateTime)? pagado;

  @override
  Future<List<RenglonDeComercio>> detalleDeComercio(String id, DateTime desde, DateTime hasta) async => [
        for (final d in [10, 3, 17])
          RenglonDeComercio(
            pedidoId: '$d',
            codigo: 'MY-$d',
            entregado: DateTime(2026, 11, d, 21, 30),
            cliente: 'Ana',
            productos: 1000,
          ),
      ];

  @override
  Future<List<RenglonDeCargo>> cargosDelComercio(String id, DateTime desde, DateTime hasta) async => const [];

  @override
  Future<void> pagarComercio(String comercioId, DateTime desde, DateTime hasta) async =>
      pagado = (comercioId, desde, hasta);

  @override
  Stream<List<CargoComercio>> watchCargos(String comercioId) => Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
