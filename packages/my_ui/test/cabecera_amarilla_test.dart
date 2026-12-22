// La cabecera amarilla: el cliente la tiene solo en el celular, el local
// también en la compu, con el rótulo arriba y el interruptor de abrir adentro.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_ui/my_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> mostrar(WidgetTester tester, double ancho, {required bool local}) async {
    tester.view.physicalSize = Size(ancho, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const pagina = MyPagina(
      rotulo: 'Catálogo',
      titulo: 'Menú',
      enCabecera: Text('El interruptor'),
      children: [Text('El contenido')],
    );
    await tester.pumpWidget(MaterialApp(
      theme: MyTheme.claro,
      home: Scaffold(
        body: local
            ? const MyConCabeceraAmarilla(enCompu: true, conRotulo: true, child: pagina)
            : const MyConCabeceraAmarilla(child: pagina),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('el local la tiene en la compu, con el rótulo y el interruptor al costado', (tester) async {
    await mostrar(tester, 1280, local: true);

    expect(tester.takeException(), isNull);
    expect(find.byType(MyPantallaAmarilla), findsOneWidget);
    expect(find.text('CATÁLOGO'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('El interruptor')).dx,
      greaterThan(tester.getTopRight(find.text('Menú')).dx),
      reason: 'en la compu va a la derecha del título',
    );
  });

  testWidgets('en el celular el interruptor va debajo del título', (tester) async {
    await mostrar(tester, 360, local: true);

    expect(tester.getTopLeft(find.text('El interruptor')).dy, greaterThan(tester.getBottomLeft(find.text('Menú')).dy));
  });

  testWidgets('el cliente en la compu sigue sin cabecera amarilla', (tester) async {
    await mostrar(tester, 1280, local: false);

    expect(find.byType(MyPantallaAmarilla), findsNothing);
    // Sin cabecera amarilla, lo de la cabecera va primero en el contenido.
    expect(find.text('El interruptor'), findsOneWidget);
  });
}
