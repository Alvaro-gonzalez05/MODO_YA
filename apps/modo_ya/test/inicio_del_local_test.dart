// El inicio del local, sin base.
//
// Desde el rediseño tiene dos listas y nada más: Nuevos (para aceptar) y En
// curso (lo que está en la cocina). Lo que ya salió se sigue en Pedidos, y lo
// que va a cobrar, en Dinero.
//
// Existe por tres cosas:
//
// - Mientras llegaba la primera lectura, decía que no había nada: un local con
//   tres pedidos esperando veía "Sin pedidos nuevos" y no hacía nada.
// - "Listo" tiene que andar también con un pedido aceptado con la base vieja,
//   que quedó en `aceptado` y no puede saltar derecho a listo.
// - El rider sale solo unos minutos antes de la hora estimada (0084): la
//   tarjeta tiene que decir cuándo, y después dónde está.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya/features/comercio/inicio_page.dart';

/// Anota lo que se le pide en vez de pegarle a la base.
class _PedidosFalso implements PedidosRepository {
  final avances = <(String, EstadoPedido)>[];

  @override
  Future<void> avanzar(String id, EstadoPedido nuevo) async => avances.add((id, nuevo));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  initializeDateFormatting('es_AR');

  final ahora = DateTime.now();

  Pedido pedido(String id, EstadoPedido estado, {DateTime? listoEstimado}) => Pedido(
        id: id,
        codigo: 'MY-$id',
        estado: estado,
        clienteNombre: 'Ana',
        comercioId: 'c1',
        comercioNombre: 'El Local',
        entrega: const Direccion(calle: 'San Martín 100'),
        subtotal: 12000,
        costoEnvio: 4200,
        total: 16200,
        creadoEn: ahora.subtract(const Duration(minutes: 3)),
        pagadoEn: ahora.subtract(const Duration(minutes: 3)),
        aceptadoEn: estado == EstadoPedido.pagado ? null : ahora.subtract(const Duration(minutes: 2)),
        listoEstimadoEn: listoEstimado,
        envioId: estado == EstadoPedido.pagado ? null : 'e$id',
        items: const [PedidoItem(nombreProducto: 'Lomito', cantidad: 1, precioUnitario: 12000, subtotal: 12000)],
      );

  Envio envio(String pedidoId, EstadoEnvio estado) => Envio(
        id: 'e$pedidoId',
        codigo: 'EN-$pedidoId',
        pedidoId: pedidoId,
        comercioId: 'c1',
        comercioNombre: 'El Local',
        origen: const Direccion(calle: 'Rivadavia 20'),
        destino: const Direccion(calle: 'San Martín 100'),
        cliente: const DatosCliente(nombre: 'Ana', telefono: '2604 111222'),
        cotizacion: const Cotizacion(distanciaKm: 2.4, gananciaRepartidor: 3000, comision: 700),
        quienPaga: QuienPaga.cliente,
        estado: estado,
        repartidorNombre: estado == EstadoEnvio.cotizado ? null : 'Juan',
        creadoEn: ahora,
      );

  Future<_PedidosFalso> mostrar(
    WidgetTester tester, {
    required Stream<List<Pedido>> pedidos,
    List<Envio> envios = const [],
    double ancho = 360,
  }) async {
    tester.view.physicalSize = Size(ancho, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _PedidosFalso();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        sesionProvider.overrideWithValue(
          const Sesion(usuarioId: 'u1', rol: RolUsuario.comercio, nombre: 'El Local', comercioId: 'c1'),
        ),
        comercioActualProvider.overrideWith((ref) => Stream.value(null)),
        pedidosDelComercioProvider.overrideWith((ref) => pedidos),
        enviosDelComercioProvider.overrideWith((ref) => Stream.value(envios)),
        pedidosRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(theme: MyTheme.claro, home: const Scaffold(body: InicioComercioPage())),
    ));
    return repo;
  }

  testWidgets('mientras cargan los pedidos no dice que no hay', (tester) async {
    final pedidos = StreamController<List<Pedido>>();
    addTearDown(pedidos.close);

    await mostrar(tester, pedidos: pedidos.stream);
    // pump y no pumpAndSettle: el indicador de carga late en bucle.
    await tester.pump();
    expect(find.textContaining('Sin pedidos nuevos'), findsNothing);

    pedidos.add([pedido('0001', EstadoPedido.pagado)]);
    await tester.pump();
    await tester.pump();
    expect(find.text('MY-0001 · Ana'), findsOneWidget);
    expect(find.text('Aceptar pedido'), findsOneWidget);
  });

  for (final ancho in [360.0, 1280.0]) {
    testWidgets('a $ancho px: solo Nuevos y En curso, sin desbordes', (tester) async {
      await mostrar(
        tester,
        ancho: ancho,
        pedidos: Stream.value([
          pedido('0001', EstadoPedido.pagado),
          pedido('0002', EstadoPedido.enPreparacion, listoEstimado: ahora.add(const Duration(minutes: 20))),
          pedido('0003', EstadoPedido.listo),
          pedido('0004', EstadoPedido.enCamino),
          pedido('0005', EstadoPedido.entregado),
        ]),
        envios: [envio('0002', EstadoEnvio.cotizado)],
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Nuevos'), findsOneWidget);
      expect(find.text('En curso'), findsOneWidget);
      expect(find.text('MY-0001 · Ana'), findsOneWidget);
      expect(find.text('MY-0002 · Ana'), findsOneWidget);
      // Lo que ya salió de la cocina se sigue en Pedidos.
      for (final codigo in ['MY-0003', 'MY-0004', 'MY-0005']) {
        expect(find.textContaining(codigo), findsNothing);
      }
      // Lo que va a cobrar es de Dinero.
      expect(find.textContaining('Vas a cobrar'), findsNothing);
      expect(find.text('Pedir un rider'), findsOneWidget);
    });
  }

  testWidgets('dice a qué hora sale el rider, y después dónde está', (tester) async {
    final listo = ahora.add(const Duration(minutes: 20));
    final sale = listo.subtract(const Duration(minutes: Pedido.minutosAntesDeBuscarRider));

    await mostrar(
      tester,
      pedidos: Stream.value([
        pedido('0001', EstadoPedido.enPreparacion, listoEstimado: listo),
        pedido('0002', EstadoPedido.enPreparacion, listoEstimado: ahora.add(const Duration(minutes: 8))),
        pedido('0003', EstadoPedido.enPreparacion, listoEstimado: ahora.add(const Duration(minutes: 5))),
        pedido('0004', EstadoPedido.enPreparacion, listoEstimado: ahora.subtract(const Duration(minutes: 1))),
      ]),
      envios: [
        envio('0001', EstadoEnvio.cotizado),
        envio('0002', EstadoEnvio.buscandoRepartidor),
        envio('0003', EstadoEnvio.asignado),
        envio('0004', EstadoEnvio.enLocal),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('El rider sale a buscarlo a las ${Formato.hora(sale)}'), findsOneWidget);
    expect(find.text('Listo en ~20 min'), findsOneWidget);
    expect(find.text('Buscando rider…'), findsOneWidget);
    expect(find.text('Juan va a tu local'), findsOneWidget);
    expect(find.text('Juan ya está en tu local esperando'), findsOneWidget);
    expect(find.text('Ya pasó el tiempo estimado'), findsOneWidget);
  });

  testWidgets('"Listo" lo marca listo, también uno que quedó en aceptado', (tester) async {
    final repo = await mostrar(
      tester,
      pedidos: Stream.value([
        pedido('0001', EstadoPedido.enPreparacion, listoEstimado: ahora.add(const Duration(minutes: 5))),
        pedido('0002', EstadoPedido.aceptado),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Listo').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Listo').last);
    await tester.tap(find.text('Listo').last);
    await tester.pumpAndSettle();

    // El que no tiene hora estimada va primero: es de antes y lleva más.
    expect(repo.avances, [
      ('0002', EstadoPedido.enPreparacion),
      ('0002', EstadoPedido.listo),
      ('0001', EstadoPedido.listo),
    ]);
  });
}
