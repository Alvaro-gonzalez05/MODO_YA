import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:modo_ya/features/cliente/carrito.dart';
import 'package:modo_ya/features/cliente/carrito_page.dart';
import 'package:modo_ya/features/cliente/comidas.dart';
import 'package:modo_ya/features/cliente/home_page.dart';
import 'package:modo_ya/features/cliente/local_page.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'soporte.dart';

const _secciones = [
  SeccionMenu(id: 's1', comercioId: 'c1', nombre: 'Lomos'),
  SeccionMenu(id: 's2', comercioId: 'c1', nombre: 'pizzas a la piedra'),
];
const _lomo = Producto(id: 'p1', comercioId: 'c1', seccionId: 's1', nombre: 'lomo a la parrilla', precio: 20000);
const _pizza = Producto(id: 'p2', comercioId: 'c1', seccionId: 's2', nombre: 'Pizza caprese', precio: 17000);

Comercio _local({bool abierto = true}) => Comercio(
      id: 'c1',
      nombre: 'LA MENDOCINA',
      rubro: 'Parrilla',
      direccion: const Direccion(calle: 'Rufino Ortega 735', lat: -35.47, lng: -69.59),
      telefono: '',
      aprobacion: EstadoAprobacion.aprobado,
      abierto: abierto,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<ProviderContainer> abrir(WidgetTester tester, Widget pantalla, {bool abierto = true, bool quieto = false}) async {
    enPantalla(tester, const Size(360, 800));
    final caja = ProviderContainer(overrides: [
      direccionesProvider.overrideWith((_) => Stream.value(const <DireccionCliente>[])),
      comercioPorIdProvider('c1').overrideWith((_) => Stream.value(_local(abierto: abierto))),
      menuPublicoProvider('c1').overrideWith(
        (_) => Stream.value(const Menu(secciones: _secciones, productos: [_lomo, _pizza])),
      ),
      rubrosProvider.overrideWith((_) => Stream.value(const <Rubro>[])),
      vidrieraProvider(null).overrideWith((_) => Stream.value([_local(abierto: abierto)])),
      cartelesActivosProvider.overrideWith((_) => Stream.value(const [Cartel(id: 'x', titulo: 'El cartel de hoy')])),
      noLeidasProvider.overrideWithValue(0),
      localesQueVendenProvider(comidas[1]).overrideWith((_) => {'c1'}),
      localesQueVendenProvider(comidas[3]).overrideWith((_) => <String>{}),
    ]);
    addTearDown(caja.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: caja,
        child: MaterialApp(
          theme: MyTheme.claro,
          home: MediaQuery(
            data: MediaQueryData(size: const Size(360, 800), disableAnimations: quieto),
            child: MyConCabeceraAmarilla(child: Scaffold(body: pantalla)),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return caja;
  }

  testWidgets('el + agrega sin abrir nada y la barra suma cuando cae el plato', (tester) async {
    final caja = await abrir(tester, const LocalPage(comercioId: 'c1'));
    expect(find.text('Lomo a la parrilla'), findsOneWidget);
    expect(find.text('Pizzas a la piedra'), findsWidgets);

    await tester.tap(find.byTooltip('Agregar lomo a la parrilla'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(caja.read(carritoProvider).cantidad, 1);
    expect(find.text('Ver pedido'), findsOneWidget);
    expect(find.text(Formato.pesos(20000)), findsOneWidget, reason: 'solo el de la tarjeta: sigue en el aire');

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(Formato.pesos(20000)), findsNWidgets(2), reason: 'ya cayó en la bolsa');

    await tester.tap(find.byTooltip('Quitar lomo a la parrilla'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    expect(caja.read(carritoProvider).vacio, isTrue);
    expect(find.text('Ver pedido'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('con el local cerrado se mira el plato pero no se agrega', (tester) async {
    await abrir(tester, const LocalPage(comercioId: 'c1'), abierto: false);
    expect(find.byTooltip('Agregar lomo a la parrilla'), findsNothing);
    await tester.tap(find.text('Lomo a la parrilla'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('El local está cerrado'), findsOneWidget);
    expect(find.textContaining('Agregar '), findsNothing);
  });

  testWidgets('en el carrito, el tacho borra el plato después de que se va', (tester) async {
    final caja = await abrir(tester, const CarritoPage());
    caja.read(carritoProvider.notifier)
      ..agregar(_local(), const ItemCarrito(producto: _lomo, cantidad: 1))
      ..agregar(_local(), const ItemCarrito(producto: _pizza, cantidad: 1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byTooltip('Quitar').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(caja.read(carritoProvider).items.length, 2, reason: 'todavía se está yendo');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expect(caja.read(carritoProvider).items.single.producto.id, 'p2');

    // Deslizar con el dedo hace lo mismo; apenas moverlo, no.
    await tester.drag(find.text('Pizza caprese'), const Offset(-40, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(caja.read(carritoProvider).items.length, 1);
    await tester.drag(find.text('Pizza caprese'), const Offset(-260, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Tu carrito está vacío'), findsOneWidget);
    expect(find.text('Ver locales'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el inicio encuentra pizzas en una parrilla y no esconde el cartel', (tester) async {
    final caja = await abrir(tester, const HomeClientePage(), quieto: true);
    caja.read(carritoProvider.notifier).agregar(_local(), const ItemCarrito(producto: _lomo, cantidad: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('El cartel de hoy'), findsOneWidget);
    expect(find.textContaining('Tu pedido en'), findsOneWidget);

    await tester.ensureVisible(find.text('Pizzas'));
    await tester.tap(find.text('Pizzas'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('LA MENDOCINA', skipOffstage: false), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Sushi'), 60, scrollable: find.byType(Scrollable).at(2));
    await tester.tap(find.text('Sushi'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('LA MENDOCINA', skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
