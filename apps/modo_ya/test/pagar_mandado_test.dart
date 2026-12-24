import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:modo_ya/features/cliente/mis_mandados_page.dart';
import 'package:modo_ya/features/cliente/pago_page.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'soporte.dart';

/// El mandado se paga con tarjeta antes de salir a buscar rider (0088).
class _PagosDePrueba extends PagosRepository {
  _PagosDePrueba(this.resultado);

  ResultadoPago resultado;
  String estado = 'sin_pago';
  final cobros = <(String, bool)>[];

  @override
  Future<String> estadoDelPago(String pedidoId) async => estado;

  @override
  Future<ResultadoPago> pagarConTarjetaGuardada({
    required String id,
    bool esMandado = false,
    required TarjetaGuardada tarjeta,
    required String codigo,
    int cuotas = 1,
  }) async {
    cobros.add((id, esMandado));
    if (resultado.enRevision) estado = 'en_revision';
    return resultado;
  }
}

Envio _mandado(EstadoEnvio estado, {String? motivo}) => Envio(
      id: 'm1',
      codigo: 'MY-9',
      comercioId: '',
      comercioNombre: '',
      origen: const Direccion(calle: 'Av. Roca 420', referencia: 'Llaves: las de Marcela'),
      destino: const Direccion(calle: 'San Martín 500'),
      cliente: const DatosCliente(nombre: 'Marcela', telefono: '2604000001'),
      cotizacion: const Cotizacion(distanciaKm: 1, gananciaRepartidor: 3000, comision: 550),
      quienPaga: QuienPaga.cliente,
      estado: estado,
      creadoEn: DateTime(2026, 12, 24, 10),
      motivoCancelacion: motivo,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  initializeDateFormatting('es_AR');

  Future<void> abrir(WidgetTester tester, _PagosDePrueba pagos, Envio mandado) async {
    enPantalla(tester, const Size(360, 800));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        misMandadosProvider.overrideWith((_) => Stream.value([mandado])),
        envioProvider.overrideWith((_, _) => Stream.value(mandado)),
        pagosRepositoryProvider.overrideWithValue(pagos),
        tarjetasGuardadasProvider.overrideWith(
          (_) => Stream.value(const [
            TarjetaGuardada(id: 't', mpCardId: 'c', marca: 'visa', ultimos4: '4218', venceMes: 12, venceAnio: 2030),
          ]),
        ),
      ],
      child: MaterialApp.router(
        theme: MyTheme.claro,
        routerConfig: GoRouter(
          initialLocation: '/cliente/mandados',
          routes: [
            GoRoute(
              path: '/cliente/mandados',
              builder: (_, _) => const Scaffold(body: MisMandadosPage()),
              routes: [
                GoRoute(
                  path: 'pagar/:id',
                  builder: (_, st) => Scaffold(body: PagoPage(id: st.pathParameters['id']!, esMandado: true)),
                ),
              ],
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> pagar(WidgetTester tester) async {
    await tester.tap(find.text('Pagar ${Formato.pesos(3550)}'));
    await tester.pumpAndSettle();
    expect(find.text('Llaves: las de Marcela'), findsOneWidget);
    await tester.tap(find.textContaining('4218').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '123');
    await tocarSinEsperar(tester, find.text('Pagar ${Formato.pesos(3550)}'));
  }

  testWidgets('sin pagar no dice que está buscando rider, y se paga desde ahí', (tester) async {
    final pagos = _PagosDePrueba(const ResultadoPago(aprobado: true, estado: 'acreditado'));
    await abrir(tester, pagos, _mandado(EstadoEnvio.cotizado));
    expect(find.text('Falta pagarlo'), findsOneWidget);
    expect(find.text('Buscando rider'), findsNothing);

    await pagar(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(pagos.cobros, [('m1', true)]);
    expect(find.text('Buscando un rider'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(MisMandadosPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('si la tarjeta rebota dice por qué y no sale nadie', (tester) async {
    final pagos = _PagosDePrueba(
      const ResultadoPago(aprobado: false, estado: 'rechazado', detalle: 'La tarjeta no tiene fondos suficientes.'),
    );
    await abrir(tester, pagos, _mandado(EstadoEnvio.cotizado));
    await pagar(tester);
    await tester.pumpAndSettle();
    expect(find.text('La tarjeta no tiene fondos suficientes.'), findsOneWidget);
    expect(find.text('Buscando un rider'), findsNothing);
  });

  testWidgets('con el banco revisando no vuelve a pedir la tarjeta', (tester) async {
    final pagos = _PagosDePrueba(const ResultadoPago(aprobado: false, estado: 'pendiente'));
    await abrir(tester, pagos, _mandado(EstadoEnvio.cotizado));
    await pagar(tester);
    await tester.pumpAndSettle();
    expect(find.text('El banco está revisando tu pago'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('el que no consiguió rider dice que la plata vuelve', (tester) async {
    const motivo = 'No conseguimos un rider. Te devolvemos la plata a la tarjeta.';
    await abrir(
      tester,
      _PagosDePrueba(const ResultadoPago(aprobado: true)),
      _mandado(EstadoEnvio.cancelado, motivo: motivo),
    );
    expect(find.text(motivo), findsOneWidget);
  });
}
