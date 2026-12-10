import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/entorno.dart';

/// Acceso a Supabase.
abstract final class Backend {
  static Future<void> inicializar() async {
    Entorno.validar();
    await Supabase.initialize(
      url: Entorno.supabaseUrl,
      publishableKey: Entorno.supabaseKey,
    );
  }

  static SupabaseClient get db => Supabase.instance.client;
}

/// Error listo para mostrarle al usuario.
class ErrorModoYa implements Exception {
  const ErrorModoYa(this.mensaje, {this.codigo});

  final String mensaje;

  /// SQLSTATE o codigo de Auth, para decidir en la UI sin leer el texto.
  final String? codigo;

  @override
  String toString() => mensaje;
}

/// Traduce cualquier excepcion del backend a un mensaje en castellano.
///
/// Los errores de negocio llegan con SQLSTATE propios (MY0xx, ver
/// supabase/README.md); el texto del mensaje ya viene redactado para el usuario
/// desde la base, asi que se usa tal cual.
ErrorModoYa traducirError(Object e) {
  if (e is ErrorModoYa) return e;

  if (e is PostgrestException) {
    final codigo = e.code;
    if (codigo != null && (codigo.startsWith('MY') || codigo == '42501')) {
      return ErrorModoYa(e.message, codigo: codigo);
    }
    if (codigo == 'PGRST301' || codigo == 'PGRST303') {
      return ErrorModoYa('Tu sesión venció. Volvé a entrar.', codigo: codigo);
    }
    if (codigo == '23505') {
      return ErrorModoYa('Ya existe un registro con esos datos.', codigo: codigo);
    }
    return ErrorModoYa('No pudimos completar la operación (${e.message}).', codigo: codigo);
  }

  if (e is AuthException) {
    final (c, texto) = _detalleDeAuth(e);
    final m = texto.toLowerCase();
    final mensaje = switch (c) {
      'invalid_credentials' => 'Email o contraseña incorrectos.',
      'email_not_confirmed' => 'Tenés que confirmar tu email antes de entrar.',
      'user_already_exists' || 'email_exists' => 'Ya hay una cuenta con ese email.',
      'weak_password' => 'La contraseña es muy débil. Usá al menos 8 caracteres.',
      'over_email_send_rate_limit' =>
        'No pudimos mandar el mail de confirmación. Probalo de nuevo más tarde.',
      'email_address_invalid' => 'Ese email no es válido.',
      'signup_disabled' => 'El registro de cuentas está deshabilitado.',
      // El servidor no pudo mandar el mail: casi siempre la casilla no existe
      // (un dominio inventado para probar) y el correo rebota al salir.
      _ when m.contains('sending confirmation email') || m.contains('error sending') =>
        'No pudimos mandarte el mail de confirmación a ese email. '
            'Fijate que esté bien escrito y probá de nuevo.',
      _ when m.contains('invalid login') => 'Email o contraseña incorrectos.',
      // Decía "no pudimos iniciar sesión" también al registrarse o al cambiar
      // la contraseña, que no es lo que el usuario estaba haciendo.
      _ => 'No pudimos completar la operación ($texto).',
    };
    return ErrorModoYa(mensaje, codigo: c);
  }

  if (e is FunctionException) {
    final detalles = e.details;
    if (detalles is Map && detalles['error'] is Map) {
      final err = detalles['error'] as Map;
      return ErrorModoYa('${err['mensaje']}', codigo: '${err['codigo']}');
    }
    // `pagar-pedido` contesta los rechazos de negocio (409) como
    // `{error: "texto"}`: sin esto el cliente leía "HTTP 409" en vez del motivo.
    if (detalles is Map && detalles['error'] is String) {
      return ErrorModoYa(detalles['error'] as String, codigo: '${e.status}');
    }
    return ErrorModoYa('No pudimos completar la operación (HTTP ${e.status}).');
  }

  if (e is StorageException) {
    return ErrorModoYa('No pudimos subir el archivo (${e.message}).', codigo: e.statusCode);
  }

  // Sin dart:io, que no existe en la compilacion web: se reconoce por nombre.
  final tipo = e.runtimeType.toString();
  if (e is TimeoutException || tipo.contains('SocketException') || tipo.contains('ClientException')) {
    return const ErrorModoYa('Sin conexión. Revisá internet y volvé a intentar.');
  }

  return ErrorModoYa('Algo salió mal: $e');
}

/// Codigo y mensaje de un error de Auth, ya desenvuelto.
///
/// Ante un 5xx gotrue no mira el cuerpo: tira `AuthRetryableFetchException`
/// con el JSON crudo del servidor como mensaje y sin codigo. Sin esto, el
/// usuario leia `{"code":"unexpected_failure","message":"..."}` en pantalla y
/// ningun caso del switch podia reconocer el error.
(String, String) _detalleDeAuth(AuthException e) {
  final codigo = e.code ?? '';
  final texto = e.message;
  if (codigo.isNotEmpty || !texto.trimLeft().startsWith('{')) return (codigo, texto);
  try {
    final cuerpo = jsonDecode(texto);
    if (cuerpo is Map) {
      return (
        '${cuerpo['code'] ?? cuerpo['error_code'] ?? ''}',
        '${cuerpo['msg'] ?? cuerpo['message'] ?? cuerpo['error_description'] ?? texto}',
      );
    }
  } catch (_) {
    // No era JSON: queda el texto tal cual.
  }
  return (codigo, texto);
}

/// Ejecuta una llamada al backend traduciendo el error.
Future<T> intentar<T>(Future<T> Function() accion) async {
  try {
    return await accion();
  } catch (e) {
    throw traducirError(e);
  }
}

/// Stream "en vivo": lee una vez y vuelve a leer cada vez que cambia alguna de
/// las [tablas].
///
/// Se escucha el cambio en la tabla y se relee la VISTA, en vez de usar el
/// payload del evento, por dos razones: las vistas traen lat/lng y nombres
/// resueltos que el payload crudo no tiene, y Realtime no emite eventos sobre
/// vistas. Postgres Changes respeta RLS, asi que cada uno recibe solo lo suyo.
///
/// Los cambios que llegan juntos se agrupan (250 ms) para no releer diez veces
/// cuando una sola operacion toca varias filas.
///
/// [refrescarCada] vuelve a leer aunque la base no cambie: sirve para lo que
/// depende de la hora (un local abre a las 20:00 sin que nadie toque nada).
Stream<T> enVivo<T>({
  required String canal,
  required List<String> tablas,
  required Future<T> Function() leer,
  Duration? refrescarCada,
}) {
  late final StreamController<T> ctrl;
  RealtimeChannel? canalRt;
  Timer? agrupador;
  Timer? reloj;
  var cerrado = false;

  Future<void> refrescar() async {
    try {
      final valor = await leer();
      if (!cerrado) ctrl.add(valor);
    } catch (e, st) {
      if (!cerrado) ctrl.addError(traducirError(e), st);
    }
  }

  ctrl = StreamController<T>(
    onListen: () {
      refrescar();
      final db = Backend.db;
      var c = db.channel('$canal-${DateTime.now().microsecondsSinceEpoch}');
      for (final t in tablas) {
        c = c.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: t,
          callback: (_) {
            agrupador?.cancel();
            agrupador = Timer(const Duration(milliseconds: 250), refrescar);
          },
        );
      }
      canalRt = c..subscribe();
      if (refrescarCada != null) reloj = Timer.periodic(refrescarCada, (_) => refrescar());
    },
    onCancel: () async {
      cerrado = true;
      agrupador?.cancel();
      reloj?.cancel();
      final c = canalRt;
      if (c != null) await Backend.db.removeChannel(c);
      await ctrl.close();
    },
  );

  return ctrl.stream;
}
