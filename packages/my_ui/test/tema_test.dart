import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_ui/my_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('sigue el tema del sistema y respeta una elección manual', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await MyTema.cargar();

    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: MyTheme.claro,
            darkTheme: MyTheme.oscuro,
            themeMode: ref.watch(temaProvider),
            home: Builder(
              builder: (context) => Text(Theme.of(context).brightness.name),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final contenedor = ProviderScope.containerOf(
      tester.element(find.byType(Consumer)),
    );
    final tema = contenedor.read(temaProvider.notifier);

    expect(contenedor.read(temaProvider), ThemeMode.system);
    expect(MyColors.esOscuro, isTrue);
    expect(find.text('dark'), findsOneWidget);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(MyColors.esOscuro, isFalse);
    expect(find.text('light'), findsOneWidget);

    tema.cambiar(ThemeMode.dark);
    await tester.pumpAndSettle();
    expect(MyColors.esOscuro, isTrue);
    expect(find.text('dark'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('modo_tema'),
      'oscuro',
    );

    tema.cambiar(ThemeMode.system);
    await tester.pumpAndSettle();
    expect(MyColors.esOscuro, isFalse);
    expect(find.text('light'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('modo_tema'),
      'sistema',
    );
  });
}
