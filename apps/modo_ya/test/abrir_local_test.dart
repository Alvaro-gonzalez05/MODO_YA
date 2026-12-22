// Cuándo se le pide al local que abra, y la pantalla roja que se lo pide.
//
// Abrir es a mano desde 0082: estar en horario no alcanza. Carolina pidió que
// eso se vea a pantalla entera, para que no quede duda.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:modo_ya/features/comercio/widgets/abrir_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

Comercio _local({required bool acepta, required bool enHorario}) => Comercio(
      id: 'c',
      nombre: 'Local',
      rubro: 'Pizzeria',
      direccion: const Direccion(calle: 'Roca 100'),
      telefono: '2604',
      aprobacion: EstadoAprobacion.aprobado,
      aceptaPedidos: acepta,
      enHorario: enHorario,
    );

/// Anota la apertura en vez de pegarle a la base.
class _ComerciosFalso implements ComerciosRepository {
  bool? acepta;

  @override
  Future<void> actualizar(
    String comercioId, {
    String? nombre,
    String? telefono,
    String? calle,
    String? referencia,
    Rubro? rubro,
    int? demoraEstimadaMin,
    bool? aceptaPedidos,
  }) async =>
      acepta = aceptaPedidos;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final cerradoEnHorario = _local(acepta: false, enHorario: true);

  test('al entrar cerrado y en horario, se le pide que abra', () {
    expect(debeAbrir(cerradoEnHorario, null), isTrue);
  });

  test('fuera de horario no se le pide', () {
    expect(debeAbrir(_local(acepta: false, enHorario: false), null), isFalse);
  });

  test('abierto no se le pide', () {
    expect(debeAbrir(_local(acepta: true, enHorario: true), null), isFalse);
  });

  test('si lo pausó a mano no se le insiste', () {
    expect(debeAbrir(cerradoEnHorario, _local(acepta: true, enHorario: true)), isFalse);
  });

  test('si ya dijo "Ahora no", el refresco no lo vuelve a mostrar', () {
    expect(debeAbrir(cerradoEnHorario, cerradoEnHorario), isFalse);
  });

  test('cuando empieza el turno con la app abierta, se le pide', () {
    expect(debeAbrir(cerradoEnHorario, _local(acepta: false, enHorario: false)), isTrue);
  });

  for (final ancho in [360.0, 1280.0]) {
    testWidgets('a $ancho px: la pantalla roja abre el local y se va', (tester) async {
      tester.view.physicalSize = Size(ancho, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _ComerciosFalso();
      final hoy = DateTime.now().weekday % 7;

      await tester.pumpWidget(ProviderScope(
        overrides: [
          comercioActualProvider.overrideWith((ref) => Stream.value(cerradoEnHorario)),
          horariosProvider('c').overrideWith(
            (ref) => Stream.value([Horario(dia: hoy, abre: '19:00', cierra: '23:30')]),
          ),
          comerciosRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: MyTheme.claro,
          home: const AbrirLocalAlEntrar(child: Scaffold(body: Text('El panel'))),
        ),
      ));
      // Pumps a mano: el cartel se hamaca en bucle. Los últimos son para que
      // termine de bajar la pantalla y lleguen los horarios.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.takeException(), isNull);
      expect(find.text('Tu negocio está cerrado'), findsOneWidget);
      expect(find.text('Tu horario de hoy: 19:00 a 23:30'), findsOneWidget);

      await tester.tap(find.text('Tocá para abrir'));
      await tester.pump();
      expect(repo.acepta, isTrue);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('¡Tu negocio está abierto!'), findsOneWidget);

      // Persiana, cartel y la pantalla que sube.
      // Ya abierto, el cartel deja de hamacarse: ahí sí se puede esperar quieto.
      // El segundo pump es la pausa para ver el cartel verde: pumpAndSettle
      // solo no deja correr un Future.delayed.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('¡Tu negocio está abierto!'), findsNothing);
      expect(find.text('El panel'), findsOneWidget);
    });
  }
}
