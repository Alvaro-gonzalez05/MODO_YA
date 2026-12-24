// El rider que llega al local antes de que la cocina termine.
//
// Desde 0084 el rider sale a buscar el pedido unos minutos antes de que esté
// listo, y la base no lo deja marcarlo retirado hasta que el local toque
// "Listo". No hay nada que deslizar hasta entonces, en vez de dar error.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya_repartidor/features/deslizar.dart';
import 'package:modo_ya_repartidor/features/servicio_page.dart';

final _pasos = <String>[];

class _EnviosFalso implements EnviosRepository {
  @override
  Future<void> avanzar(String envioId, EstadoEnvio a) async => _pasos.add('$envioId ${a.name}');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
        enviosDelRepartidorProvider.overrideWith((ref) => Stream.value([envio])),
        enviosRepositoryProvider.overrideWith((ref) => _EnviosFalso()),
      ],
      child: MaterialApp.router(theme: MyTheme.claro, routerConfig: router),
    ));
    // Pumps a mano: el mapa del servicio nunca se queda quieto.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('con la cocina sin terminar, no se puede retirar', (tester) async {
    await abrir(tester, enElLocal(pedidoId: 'p1'));

    expect(find.text('Lo están terminando'), findsOneWidget);
    expect(find.text('Te avisamos apenas salga'), findsOneWidget);
    expect(find.byType(Deslizar), findsNothing);
  });

  testWidgets('cuando el local lo marca listo, lo desliza y sale', (tester) async {
    _pasos.clear();
    await abrir(tester, enElLocal(pedidoId: 'p1', listoEn: DateTime(2026, 12, 22, 20, 50)));

    expect(find.text('¡Está listo!'), findsOneWidget);
    expect(find.text('Ya lo tengo'), findsOneWidget);

    // Un roce no alcanza: hay que llevarlo hasta el final.
    final desde = tester.getTopLeft(find.byType(Deslizar)) + const Offset(30, 30);
    await tester.dragFrom(desde, const Offset(90, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_pasos, isEmpty);

    await tester.dragFrom(desde, const Offset(700, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_pasos, ['e1 retirado', 'e1 enCamino']);
  });

  testWidgets('un envío de cadetería no espera a ninguna cocina', (tester) async {
    await abrir(tester, enElLocal());

    expect(find.text('Lo están terminando'), findsNothing);
    expect(find.byType(Deslizar), findsOneWidget);
  });
}
