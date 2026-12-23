// El PDF de una liquidación se arma, con lo que se ve en pantalla.
//
// Existe porque el botón "Ver PDF" abre el papel dibujado: si el documento no
// se puede armar, la administración ve una pantalla en blanco justo cuando
// quiere explicarle un descuento a un local.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
// `intl` llega por my_core; sumarlo acá solo para una prueba no vale la pena.
// ignore: depend_on_referenced_packages
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('la cuenta de un local sale en PDF, también con muchos pedidos', () async {
    await initializeDateFormatting('es_AR');
    final hoja = hojaDeComercio(
      resumen: const PendienteComercio(
        comercioId: 'c1',
        comercio: 'Pizzería La Nona',
        pedidos: 120,
        ventas: 1200000,
        cargos: 216000,
        total: 984000,
      ),
      pedidos: [
        for (var i = 0; i < 120; i++)
          RenglonDeComercio(
            pedidoId: '$i',
            codigo: 'MY-$i',
            entregado: DateTime(2026, 12, 14 + i % 7, 21),
            cliente: 'Ana Ñandú',
            productos: 10000,
          ),
      ],
      cargos: [
        RenglonDeCargo(fecha: DateTime(2026, 12, 20), concepto: 'comision', detalle: '10% de lo vendido', monto: 120000),
        RenglonDeCargo(
          fecha: DateTime(2026, 12, 18),
          concepto: 'ajuste',
          detalle: 'Devolución al cliente por el pedido MY-3: faltó la gaseosa',
          monto: 3000,
        ),
      ],
      desde: DateTime(2026, 12, 14),
      hasta: DateTime(2026, 12, 20),
    );

    // Con las letras que trae el paquete: las de Google se bajan de internet.
    final bytes = await hojaEnPdf(hoja, base: pw.Font.helvetica(), negrita: pw.Font.helveticaBold());

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    // 120 pedidos no entran en una hoja: tiene que seguir en otra.
    expect(RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length, greaterThan(1));
  });
}
