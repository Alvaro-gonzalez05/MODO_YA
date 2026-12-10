import 'package:flutter_test/flutter_test.dart';
import 'package:my_core/my_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

void main() {
  test('el 409 de pagar-pedido muestra el motivo y no "HTTP 409"', () {
    const motivo = 'Justo ahora no quedan riders conectados para llevar tu pedido.';
    final e = traducirError(const FunctionException(status: 409, details: {'error': motivo}));
    expect(e.mensaje, motivo);
  });

  test('el formato {error: {mensaje, codigo}} sigue igual', () {
    final e = traducirError(const FunctionException(
      status: 400,
      details: {'error': {'mensaje': 'Mal', 'codigo': 'X1'}},
    ));
    expect(e.mensaje, 'Mal');
    expect(e.codigo, 'X1');
  });
}
