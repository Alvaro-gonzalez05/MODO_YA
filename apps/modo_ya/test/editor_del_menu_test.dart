// El menú del local (el editor, no el que ve el cliente), sin base.
//
// Existe por el rediseño: arriba dice cuántos productos no tienen foto, y cada
// uno sin foto tiene un "Agregá foto" en su lugar. Antes la foto quedaba
// escondida dentro de "editar producto" y casi ningún local la cargaba.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya/features/comercio/menu_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Producto producto(String id, String nombre, {String? foto, bool hay = true}) => Producto(
        id: id,
        comercioId: 'c1',
        seccionId: 's1',
        nombre: nombre,
        precio: 9800,
        fotoUrl: foto,
        disponible: hay,
      );

  final menu = Menu(
    secciones: const [SeccionMenu(id: 's1', comercioId: 'c1', nombre: 'Pizzas')],
    productos: [
      producto('p1', 'Muzzarella grande', foto: 'https://ejemplo.test/muzza.jpg'),
      producto('p2', 'Napolitana con tomate fresco y albahaca de la huerta'),
      producto('p3', 'Fugazzeta rellena', hay: false),
    ],
  );

  Future<void> mostrar(WidgetTester tester, double ancho, Menu m) async {
    tester.view.physicalSize = Size(ancho, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        sesionProvider.overrideWithValue(
          const Sesion(usuarioId: 'u1', rol: RolUsuario.comercio, nombre: 'El Local', comercioId: 'c1'),
        ),
        menuDeComercioProvider('c1').overrideWith((ref) => Stream.value(m)),
      ],
      child: MaterialApp(theme: MyTheme.claro, home: const Scaffold(body: MenuPage())),
    ));
    await tester.pumpAndSettle();
  }

  for (final ancho in [360.0, 1280.0]) {
    testWidgets('a $ancho px: dice cuántos no tienen foto y ofrece agregarla', (tester) async {
      await mostrar(tester, ancho, menu);

      expect(tester.takeException(), isNull);
      expect(find.text('2 productos sin foto'), findsOneWidget);
      // En el celular la miniatura es chica y el texto va en dos renglones.
      expect(find.textContaining('foto', findRichText: true).evaluate().length, greaterThanOrEqualTo(3));
      expect(find.byIcon(Symbols.add_a_photo), findsNWidgets(2));
    });
  }

  testWidgets('en la compu van de a tres por fila', (tester) async {
    await mostrar(tester, 1280, menu);

    final y = [for (final n in ['Muzzarella grande', 'Fugazzeta rellena']) tester.getTopLeft(find.text(n)).dy];
    expect(y[0], y[1], reason: 'el primero y el tercero en la misma fila');
  });

  testWidgets('con todo el menú con foto, lo festeja', (tester) async {
    await mostrar(
      tester,
      360,
      Menu(secciones: menu.secciones, productos: [producto('p1', 'Muzzarella grande', foto: 'https://ejemplo.test/m.jpg')]),
    );

    expect(find.text('¡Todo el menú tiene foto!'), findsOneWidget);
    expect(find.byIcon(Symbols.add_a_photo), findsNothing);
  });
}
