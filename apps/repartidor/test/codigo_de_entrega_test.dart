// El código de entrega, sin base.
//
// El rider lo carga con una mano: se confirma solo al cuarto número y, si no
// es, se borra para probar de nuevo. Nunca antes del cuarto: había un botón
// "Confirmar" que con menos no hacía nada y no lo decía.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'package:modo_ya_repartidor/features/servicio_page.dart';

class _EnviosFalso implements EnviosRepository {
  final probados = <String>[];

  @override
  Future<void> confirmarEntrega(String envioId, String codigo) async {
    probados.add(codigo);
    if (codigo != '1234') throw 'El código no es ese.';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final envio = Envio(
    id: 'e1',
    codigo: 'MY-E-001',
    comercioId: 'c1',
    comercioNombre: 'El Local',
    origen: const Direccion(calle: 'Roca 900'),
    destino: const Direccion(calle: 'San Martín 100'),
    cliente: const DatosCliente(nombre: 'Clienta', telefono: '2604555000'),
    cotizacion: const Cotizacion(distanciaKm: 1.2, gananciaRepartidor: 3000, comision: 1200),
    quienPaga: QuienPaga.cliente,
    // En camino es el único estado en el que se ofrece confirmar la entrega.
    estado: EstadoEnvio.enCamino,
    creadoEn: DateTime(2026, 10, 21, 20, 30),
    repartidorId: 'r1',
    repartidorNombre: 'Rider',
  );

  testWidgets('se confirma solo al cuarto número y, si está mal, se borra', (tester) async {
    final repo = _EnviosFalso();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        // Sin Supabase inicializado: la sesión se resuelve vacía.
        sesionActualProvider.overrideWith((ref) async => null),
        envioProvider(envio.id).overrideWith((ref) => Stream.value(envio)),
        enviosDelRepartidorProvider.overrideWith((ref) => Stream.value([envio])),
        enviosRepositoryProvider.overrideWith((ref) => repo),
      ],
      child: MaterialApp(theme: MyTheme.claro, home: ServicioEnCursoPage(envioId: envio.id)),
    ));
    // Pumps a mano y no pumpAndSettle: hay cosas que nunca se quedan quietas.
    Future<void> esperar() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    Future<void> marcar(String numeros) async {
      for (final n in numeros.split('')) {
        await tester.tap(find.widgetWithText(TextButton, n));
        await tester.pump();
      }
    }

    await esperar();
    await tester.tap(find.text('Ya llegué'));
    await esperar();
    expect(find.text('Pedile el código a Clienta'), findsOneWidget);

    await marcar('123');
    expect(repo.probados, isEmpty, reason: 'con tres no se manda nada');
    await marcar('9');
    await esperar();
    await esperar();
    expect(repo.probados, ['1239']);

    await marcar('1234');
    await esperar();
    expect(repo.probados, ['1239', '1234'], reason: 'el malo se borró solo');
  });
}
