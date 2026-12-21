import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_ui/my_ui.dart';

// Sin clave de Geoapify (así se compilan las pruebas) el buscador usa Photon.
void main() {
  Map<String, Object> lugar(String calle, String? numero, double lat, double lng) => {
        'geometry': {
          'coordinates': [lng, lat],
        },
        'properties': {'street': calle, 'housenumber': ?numero},
      };

  test('busca solo en la zona de reparto y no repite la misma dirección', () async {
    late Uri pedida;
    final lugares = await http.runWithClient(
      () => MyBuscadorDeDirecciones.buscar('san martín 1240'),
      () => MockClient((r) async {
        pedida = r.url;
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'features': [
              lugar('Avenida San Martín (Sur)', '1240', -35.4795, -69.5853),
              lugar('Avenida San Martín (Sur)', '1240', -35.4796, -69.5854),
              lugar('Tomasa de San Martín', null, -35.4748, -69.5755),
            ],
          })),
          200,
        );
      }),
    );
    expect(pedida.queryParameters['bbox'], isNotNull, reason: 'fuera de Malargüe no se busca');
    expect(lugares.map((l) => l.calle), ['Avenida San Martín (Sur) 1240', 'Tomasa de San Martín']);
    expect(lugares.first.punto.latitude, closeTo(-35.4795, 1e-6));
  });

  test('con menos de tres letras ni pregunta, y si el servicio falla no rompe', () async {
    var preguntas = 0;
    final cliente = MockClient((_) async {
      preguntas++;
      return http.Response('caído', 503);
    });
    expect(await http.runWithClient(() => MyBuscadorDeDirecciones.buscar('sa'), () => cliente), isEmpty);
    expect(preguntas, 0);
    expect(await http.runWithClient(() => MyBuscadorDeDirecciones.buscar('san martín'), () => cliente), isEmpty);
    expect(await http.runWithClient(() => MyBuscadorDeDirecciones.calleEn(MyMapa.centroMalargue), () => cliente), isNull);
  });
}
