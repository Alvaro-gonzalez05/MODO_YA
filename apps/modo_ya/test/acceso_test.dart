import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:modo_ya/comun/presentacion_arranque.dart';
import 'package:modo_ya/features/auth/login_page.dart';
import 'package:modo_ya/features/auth/registro_page.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'soporte.dart';

class _AuthRegistroPrueba extends AuthRepository {
  ({String nombre, String telefono, String email, String password})? registro;

  @override
  Future<bool> registrarCliente({
    required String nombre,
    required String telefono,
    required String email,
    required String password,
  }) async {
    registro = (
      nombre: nombre,
      telefono: telefono,
      email: email,
      password: password,
    );
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> mostrar(
    WidgetTester tester,
    Widget pantalla,
    Size tamano, {
    AuthRepository? auth,
  }) async {
    enPantalla(tester, tamano);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (auth != null) authRepositoryProvider.overrideWithValue(auth),
        ],
        child: MaterialApp(theme: MyTheme.claro, home: pantalla),
      ),
    );
    await tester.pumpAndSettle();
  }

  ScrollPosition posicionFormulario(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  testWidgets('el login entra completo en un celular', (tester) async {
    // Ahem, la tipografía de los tests, ocupa más ancho que la real y hace
    // saltar de línea el texto informativo y el enlace de recuperación.
    await mostrar(tester, const LoginPage(), const Size(360, 800));
    expect(tester.takeException(), isNull);
    expect(posicionFormulario(tester).maxScrollExtent, 0);
    expect(
      find.text('Crear una cuenta para pedir').hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets(
    'el registro valida cada paso, conserva los datos y entra completo',
    (tester) async {
      final auth = _AuthRegistroPrueba();
      await mostrar(
        tester,
        const RegistroPage(),
        const Size(360, 800),
        auth: auth,
      );
      expect(tester.takeException(), isNull);
      expect(posicionFormulario(tester).maxScrollExtent, 0);
      expect(find.text('Continuar').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Paso 1 de 2'), findsOneWidget);
      expect(auth.registro, isNull);

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'Ana Pérez');
      await tester.enterText(campos.at(1), '2604123456');
      await tester.enterText(campos.at(2), 'ana@example.com');
      await tester.ensureVisible(find.text('Continuar'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Paso 2 de 2'), findsOneWidget);
      expect(posicionFormulario(tester).maxScrollExtent, 0);
      expect(find.text('Crear cuenta').hitTestable(), findsOneWidget);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(campos.at(0)).controller?.text,
        'Ana Pérez',
      );
      expect(
        tester.widget<TextFormField>(campos.at(2)).controller?.text,
        'ana@example.com',
      );
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.enterText(campos.at(0), 'clave-prueba');
      await tester.enterText(campos.at(1), 'no-coincide');
      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('No coincide'), findsOneWidget);
      expect(auth.registro, isNull);

      await tester.enterText(campos.at(1), 'clave-prueba');
      await tester.ensureVisible(find.text('Crear cuenta'));
      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      expect(auth.registro, (
        nombre: 'Ana Pérez',
        telefono: '2604123456',
        email: 'ana@example.com',
        password: 'clave-prueba',
      ));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('con el teclado abierto se puede desplazar el formulario', (
    tester,
  ) async {
    await mostrar(tester, const LoginPage(), const Size(360, 640));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(posicionFormulario(tester).maxScrollExtent, greaterThan(0));
  });

  testWidgets('la presentación no se repite al cambiar de pantalla', (
    tester,
  ) async {
    Widget app(String pantalla) => MaterialApp(
      theme: MyTheme.claro,
      home: PresentacionArranque(child: Scaffold(body: Text(pantalla))),
    );

    await tester.pumpWidget(app('Entrar'));
    expect(find.byKey(PresentacionArranque.capa), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 480));
    await tester.pumpAndSettle();
    expect(find.byKey(PresentacionArranque.capa), findsNothing);

    await tester.pumpWidget(app('Inicio'));
    await tester.pumpAndSettle();
    expect(find.byKey(PresentacionArranque.capa), findsNothing);
    expect(find.text('Inicio'), findsOneWidget);
  });
}
