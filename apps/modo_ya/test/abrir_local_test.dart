import 'package:flutter_test/flutter_test.dart';
import 'package:modo_ya/features/comercio/widgets/abrir_local.dart';
import 'package:my_core/my_core.dart';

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

void main() {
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
}
