// El rider que llega al local antes de que la cocina termine.
//
// Desde 0084 el rider sale a buscar el pedido unos minutos antes de que esté
// listo, y la base no lo deja marcarlo retirado hasta que el local toque
// "Listo". El botón tiene que esperar en vez de dar error.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya_repartidor/features/servicio_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Envio enElLocal({String? pedidoId, DateTime? listoEn}) => Envio(
        id: 'e1',
        codigo: 'MY-E-001',
        pedidoId: pedidoId,
        comercioId: 'c1',
        comercioNombre: 'El Local',
        origen: const Direccion(calle: 'Roca 900'),
        destino: const Direccion(calle: 'San Martín 100'),
        cliente: const DatosCliente(nombre: 'Clienta', telefono: '2604555000'),
        cotizacion: const Cotizacion(distanciaKm: 1.2, gananciaRepartidor: 3000, comision: 1200),
        quienPaga: QuienPaga.cliente,
        estado: EstadoEnvio.enLocal,
        creadoEn: DateTime(2026, 12, 22, 20, 30),
        repartidorId: 'r1',
        repartidorNombre: 'Rider',
        listoEn: listoEn,
      );

  Future<void> abrir(WidgetTester tester, Envio envio) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => ServicioEnCursoPage(envioId: envio.id))],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sesionActualProvider.overrideWith((ref) async => null),
        envioProvider(envio.id).overrideWith((ref) => Stream.value(envio)),
      ],
      child: MaterialApp.router(theme: MyTheme.claro, routerConfig: router),
    ));
    // Pumps a mano: el mapa del servicio nunca se queda quieto.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  MyBotonAccion boton(WidgetTester tester) => tester.widget<MyBotonAccion>(find.byType(MyBotonAccion));

  testWidgets('con la cocina sin terminar, el botón espera', (tester) async {
    await abrir(tester, enElLocal(pedidoId: 'p1'));

    expect(find.text('Esperando que lo marquen listo'), findsOneWidget);
    expect(boton(tester).onPressed, isNull);
    expect(find.textContaining('Te avisamos apenas el local lo marque listo'), findsOneWidget);
  });

  testWidgets('cuando el local lo marca listo, lo puede retirar', (tester) async {
    await abrir(tester, enElLocal(pedidoId: 'p1', listoEn: DateTime(2026, 12, 22, 20, 50)));

    expect(find.text('Retiré el pedido'), findsOneWidget);
    expect(boton(tester).onPressed, isNotNull);
  });

  testWidgets('un envío de cadetería no espera a ninguna cocina', (tester) async {
    await abrir(tester, enElLocal());

    expect(find.text('Retiré el pedido'), findsOneWidget);
  });
}
