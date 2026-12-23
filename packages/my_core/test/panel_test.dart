// Las cuentas del panel que no pasan por la base: a qué número se escribe, qué
// período toca pagar y si una devolución está trabada.

import 'package:flutter_test/flutter_test.dart';
import 'package:my_core/my_core.dart';

void main() {
  group('El teléfono para WhatsApp', () {
    test('sale igual como sea que lo hayan escrito', () {
      for (final t in [
        '2604123456',
        '0260 412-3456',
        '260 15 412-3456',
        '0260 15 4123456',
        '+54 260 412 3456',
        '+54 9 260 412 3456',
        '5492604123456',
      ]) {
        expect(Formato.whatsapp(t), '5492604123456', reason: t);
      }
    });

    test('con otra característica', () {
      expect(Formato.whatsapp('011 15 5555-1234'), '5491155551234');
      expect(Formato.whatsapp('2657 15 401234'), '5492657401234');
    });

    test('un número con un 15 que no es el prefijo no se toca', () {
      expect(Formato.whatsapp('2604151234'), '5492604151234');
    });

    test('incompleto no arma un link que no anda', () {
      expect(Formato.whatsapp('41234'), '');
      expect(Formato.whatsapp(''), '');
    });
  });

  group('A quién le toca cobrar', () {
    final miercoles = DateTime(2026, 12, 23);

    test('por semana: hasta el domingo pasado, y le vuelve a tocar el lunes', () {
      expect(CadaCuanto.semana.cierre(miercoles), DateTime(2026, 12, 20));
      expect(CadaCuanto.semana.proximoPago(miercoles), DateTime(2026, 12, 28));
      // El domingo la semana todavía no terminó.
      expect(CadaCuanto.semana.cierre(DateTime(2026, 12, 20)), DateTime(2026, 12, 13));
      expect(CadaCuanto.semana.cierre(DateTime(2026, 12, 21)), DateTime(2026, 12, 20));
    });

    test('por quincena: del 1 al 15 y del 16 a fin de mes', () {
      expect(CadaCuanto.quincena.cierre(miercoles), DateTime(2026, 12, 15));
      expect(CadaCuanto.quincena.proximoPago(miercoles), DateTime(2027, 1));
      expect(CadaCuanto.quincena.cierre(DateTime(2026, 12, 15)), DateTime(2026, 11, 30));
      expect(CadaCuanto.quincena.proximoPago(DateTime(2026, 12, 15)), DateTime(2026, 12, 16));
    });

    test('por mes: hasta el último día del anterior, también en febrero', () {
      expect(CadaCuanto.mes.cierre(miercoles), DateTime(2026, 11, 30));
      expect(CadaCuanto.mes.cierre(DateTime(2027, 3, 1)), DateTime(2027, 2, 28));
    });
  });

  test('un pago devuelto no es uno que no entró', () {
    PagoDePedido pago(String estado) => PagoDePedido(id: 'x', monto: 100, estado: estado);
    expect(pago('reembolsado').cobrado, isTrue);
    expect(pago('reembolsado').devueltoEntero, isTrue);
    expect(pago('pendiente').cobrado, isFalse);
  });

  test('una devolución está trabada si Mercado Pago dijo que no, o si hace rato que no sale', () {
    Devolucion d({String? error, required int hace, bool salio = false}) => Devolucion(
          id: 'd',
          pagoId: 'p',
          pedidoId: 'x',
          monto: 10,
          cargoLocal: 0,
          motivo: '',
          pedidaEn: DateTime.now().subtract(Duration(minutes: hace)),
          devueltaEn: salio ? DateTime.now() : null,
          error: error,
        );
    expect(d(hace: 1).trabada, isFalse);
    expect(d(hace: 1, error: 'sin saldo').trabada, isTrue);
    expect(d(hace: 30).trabada, isTrue);
    expect(d(hace: 30, salio: true).trabada, isFalse);
  });
}
