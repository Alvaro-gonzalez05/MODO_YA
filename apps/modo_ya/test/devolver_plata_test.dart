// La administración devuelve plata desde un reclamo.
//
// Es lo único del panel que mueve plata de la cuenta de MODO YA y no se puede
// deshacer: no puede salir sin decir cuánto, a quién y quién lo paga.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya/features/admin/devolver.dart';
import 'package:modo_ya/features/admin/reclamos_page.dart';

import 'soporte.dart';

class _PanelFalso implements PanelRepository {
  ({String pedido, int monto, String motivo, bool local, String? reclamo})? pedida;

  @override
  Future<void> devolver({
    required String pedidoId,
    required int monto,
    required String motivo,
    required bool laPagaElLocal,
    String? reclamoId,
  }) async =>
      pedida = (pedido: pedidoId, monto: monto, motivo: motivo, local: laPagaElLocal, reclamo: reclamoId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  initializeDateFormatting('es_AR');

  final pedido = Pedido(
    id: 'p1',
    codigo: 'MY-0228',
    estado: EstadoPedido.entregado,
    clienteNombre: 'Caro',
    comercioId: 'c1',
    comercioNombre: 'La Esquina',
    entrega: const Direccion(calle: 'San Martín 100'),
    subtotal: 15000,
    costoEnvio: 3550,
    total: 18550,
    creadoEn: DateTime.now(),
    items: const [
      PedidoItem(nombreProducto: 'Pollo entero', cantidad: 1, precioUnitario: 12000, subtotal: 12000),
      PedidoItem(nombreProducto: 'Gaseosa', cantidad: 1, precioUnitario: 3000, subtotal: 3000),
    ],
  );
  final reclamo = Reclamo(
    id: 'r1',
    motivo: 'Me faltó la gaseosa',
    estado: EstadoReclamo.abierto,
    rolOrigen: RolUsuario.cliente,
    creadoEn: DateTime.now(),
    pedidoId: 'p1',
    pedidoCodigo: 'MY-0228',
    abiertoPorNombre: 'Caro',
  );
  const pago = PagoDePedido(id: 'pg', monto: 18550, estado: 'acreditado');

  Devolucion devolucion(int monto) => Devolucion(
        id: 'd$monto',
        pagoId: 'pg',
        pedidoId: 'p1',
        monto: monto,
        cargoLocal: 0,
        motivo: 'x',
        pedidaEn: DateTime.now(),
      );

  test('cuánto queda por devolver', () {
    expect(quedaPorDevolver(pago, const []), 18550);
    expect(quedaPorDevolver(pago, [devolucion(3000)]), 15550);
    // Devuelto desde el panel de Mercado Pago, sin pasar por acá.
    expect(quedaPorDevolver(const PagoDePedido(id: 'x', monto: 100, estado: 'acreditado', devuelto: 40), const []), 60);
    // Las dos cuentas hablan de la misma plata: no se suman.
    expect(
      quedaPorDevolver(const PagoDePedido(id: 'x', monto: 18550, estado: 'acreditado', devuelto: 3000), [devolucion(3000)]),
      15550,
    );
    expect(quedaPorDevolver(const PagoDePedido(id: 'x', monto: 100, estado: 'pendiente'), const []), 0);
    expect(quedaPorDevolver(const PagoDePedido(id: 'x', monto: 100, estado: 'reembolsado', devuelto: 100), const []), 0);
    expect(
      quedaPorDevolver(PagoDePedido(id: 'x', monto: 100, estado: 'acreditado', devolucionPedidaEn: DateTime.now()), const []),
      0,
    );
  });

  Future<_PanelFalso> abrir(WidgetTester tester, Size tamanio) async {
    enPantalla(tester, tamanio);
    final repo = _PanelFalso();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...panelSinBase(reclamos: [reclamo], pago: pago),
        panelRepositoryProvider.overrideWithValue(repo),
        todosLosPedidosProvider.overrideWith((ref) => Stream.value([pedido])),
        todosLosComerciosProvider.overrideWith((ref) => Stream.value(const [])),
        todosLosRepartidoresProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: MaterialApp(theme: MyTheme.claro, home: const Scaffold(body: AdminReclamosPage())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me faltó la gaseosa'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyBoton, 'Devolverle plata'));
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
    testWidgets('lo que faltó, y lo paga el local ($formato)', (tester) async {
      final repo = await abrir(tester, tamanio);

      await tocar(tester, find.text(r'Gaseosa · $3.000'));
      await tocar(tester, find.text('La Esquina').last);
      await tocarSinEsperar(tester, find.widgetWithText(MyBotonAccion, r'Devolver $3.000'));

      // Antes de moverla, se dice cuánto, a quién y quién lo paga.
      expect(find.textContaining('Vuelven a la tarjeta de Caro'), findsOneWidget);
      expect(find.textContaining(r'A La Esquina se le descuentan $3.000'), findsOneWidget);
      expect(repo.pedida, isNull);

      await tester.tap(find.widgetWithText(FilledButton, 'Devolver').last);
      await tester.pumpAndSettle();

      expect(repo.pedida, (pedido: 'p1', monto: 3000, motivo: 'Me faltó la gaseosa', local: true, reclamo: 'r1'));
      // Y queda armada la respuesta, para mandarla o cambiarla.
      expect(find.textContaining('Te devolvimos la plata'), findsOneWidget);
    });
  }

  testWidgets('sin decir quién lo paga no sale, ni más de lo que pagó', (tester) async {
    final repo = await abrir(tester, const Size(360, 800));

    await tocar(tester, find.text('Todo'));
    await tocar(tester, find.widgetWithText(MyBotonAccion, r'Devolver $18.550'));
    expect(find.text('Elegí quién lo paga.'), findsOneWidget);

    await tocar(tester, find.text('MODO YA').last);
    await tester.enterText(find.widgetWithText(TextFormField, '18.550'), '99999');
    await tester.pumpAndSettle();
    await tocar(tester, find.byType(MyBotonAccion).last);
    expect(find.text(r'Se puede devolver hasta $18.550'), findsOneWidget);
    expect(repo.pedida, isNull);
  });

  testWidgets('una parte en porcentaje', (tester) async {
    final repo = await abrir(tester, const Size(360, 800));

    await tocar(tester, find.text('50%'));
    await tocar(tester, find.text('MODO YA').last);
    await tocarSinEsperar(tester, find.widgetWithText(MyBotonAccion, r'Devolver $9.275'));
    expect(find.textContaining('Los pone MODO YA'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Devolver').last);
    await tester.pumpAndSettle();

    expect(repo.pedida?.monto, 9275);
    expect(repo.pedida?.local, isFalse);
  });
}
