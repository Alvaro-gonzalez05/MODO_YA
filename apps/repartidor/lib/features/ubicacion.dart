import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

/// Resultado de pedir la ubicacion.
sealed class Lectura {
  const Lectura();
}

class LecturaOk extends Lectura {
  const LecturaOk(this.lat, this.lng, {this.simulada = false});
  final double lat;
  final double lng;
  final bool simulada;
}

class LecturaError extends Lectura {
  const LecturaError(this.mensaje);
  final String mensaje;
}

class LecturaPermisoBloqueado extends LecturaError {
  const LecturaPermisoBloqueado()
      : super('Sin permiso de ubicación no te podemos ofrecer envíos cercanos.');
}

/// Hay permiso de ubicación pero solo "mientras se usa la app": con la
/// pantalla apagada deja de mandar. **No alcanza para conectarse**: el motor le
/// ofrecería envíos con una posición que se congela apenas guarda el celular.
class LecturaSinSegundoPlano extends LecturaOk {
  const LecturaSinSegundoPlano(super.lat, super.lng);
}

/// Simular la ubicacion solo se permite en desarrollo o en una build de prueba
/// compilada con --dart-define=MY_SIMULAR_UBICACION=true.
const permitirSimularUbicacion = kDebugMode || bool.fromEnvironment('MY_SIMULAR_UBICACION');

/// Ubicacion del rider mientras esta conectado.
///
/// Escucha el GPS y manda la posicion a la base (como mucho cada 10 s, y al
/// menos cada 30 s aunque no se mueva). Es lo que usa el motor de asignacion
/// para elegir al rider mas cercano.
///
/// En Android corre en un foreground service: sigue mandando con la pantalla
/// apagada o la app minimizada, con una notificacion fija mientras esta
/// conectado. En iOS, con las actualizaciones en segundo plano y el indicador
/// azul de la barra. En los dos pide "Permitir todo el tiempo", y sin eso el
/// rider no se puede conectar.
class UbicacionRider extends Notifier<Lectura?> {
  Timer? _timer;
  StreamSubscription<Position>? _gps;
  Position? _ultima;
  DateTime? _ultimoEnvio;
  var _segundoPlano = false;
  var _compartiendo = false;
  var _navegando = false;

  /// Cada lectura del GPS apenas llega, para mover el mapa. A la base se manda
  /// bastante más espaciado: ver [empezar].
  final posicion = ValueNotifier<Position?>(null);

  /// Solo en desarrollo: si la PC no tiene GPS (o Windows tiene la ubicacion
  /// apagada), se usa el centro de Malargue para poder probar el flujo entero.
  var simular = false;

  @override
  Lectura? build() {
    ref.onDispose(() {
      _navegando = false;
      parar();
    });
    return null;
  }

  bool get _esAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _esIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Pide el permiso y, en el celular, el de segundo plano. Devuelve un error
  /// para mostrar o null si se puede seguir.
  Future<LecturaError?> _pedirPermiso() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LecturaError('La ubicación del dispositivo está apagada.');
    }
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) permiso = await Geolocator.requestPermission();
    if (permiso == LocationPermission.deniedForever && (_esAndroid || _esIos)) {
      return const LecturaPermisoBloqueado();
    }
    if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
      return const LecturaError('Sin permiso de ubicación no te podemos ofrecer envíos cercanos.');
    }
    // Pedirlo otra vez con "mientras se usa" ya concedido abre, en Android, la
    // pantalla del sistema para elegir "Permitir todo el tiempo", y en iOS el
    // cartel de "Cambiar a Permitir siempre" (si el Info.plist lo declara).
    if ((_esAndroid || _esIos) && permiso == LocationPermission.whileInUse) {
      permiso = await Geolocator.requestPermission();
    }
    // En la PC y la web no hay segundo plano que pedir: se usan para probar.
    _segundoPlano = !(_esAndroid || _esIos) || permiso == LocationPermission.always;
    return null;
  }

  /// Abre los ajustes de la app para cambiar el permiso a "todo el tiempo".
  Future<void> abrirAjustes() => Geolocator.openAppSettings();

  /// Si ya tiene "Permitir todo el tiempo", sin pedir nada. En la PC y la web
  /// no hay segundo plano: cuenta como que sí.
  Future<bool> tieneTodoElTiempo() async {
    if (!(_esAndroid || _esIos) || (simular && permitirSimularUbicacion)) return true;
    try {
      return await Geolocator.checkPermission() == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  LecturaOk _lectura(double lat, double lng) =>
      _segundoPlano ? LecturaOk(lat, lng) : LecturaSinSegundoPlano(lat, lng);

  /// Navegando hace falta cada paso; esperando, con saber la cuadra alcanza y
  /// la batería dura el turno.
  int get _metros => _navegando ? 0 : 15;

  LocationSettings get _ajustes => _esAndroid
      ? AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: _metros,
          intervalDuration: Duration(seconds: _navegando ? 1 : 10),
          foregroundNotificationConfig: !_compartiendo ? null : const ForegroundNotificationConfig(
            notificationTitle: 'MODO YA Rider: conectado',
            notificationText: 'Mandando tu ubicación para ofrecerte envíos cercanos',
            notificationChannelName: 'Ubicación mientras estás conectado',
            enableWakeLock: true,
            setOngoing: true,
          ),
        )
      : _esIos
          ? AppleSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: _metros,
              activityType: ActivityType.automotiveNavigation,
              // iOS pausa las actualizaciones cuando cree que el celular está
              // quieto: un rider esperando en la puerta del local dejaría de
              // aparecer en el mapa justo cuando más se lo necesita.
              pauseLocationUpdatesAutomatically: false,
              allowBackgroundLocationUpdates: true,
              showBackgroundLocationIndicator: true,
            )
          : LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: _metros);

  Future<Lectura> leer() async {
    if (simular && permitirSimularUbicacion) {
      return LecturaOk(MyMapa.centroMalargue.latitude, MyMapa.centroMalargue.longitude, simulada: true);
    }
    try {
      final error = await _pedirPermiso();
      if (error != null) return error;
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      _recibir(p);
      return _lectura(p.latitude, p.longitude);
    } catch (e) {
      return LecturaError('No pudimos leer tu ubicación ($e).');
    }
  }

  /// Lee, manda a la base y actualiza el estado. Devuelve la lectura.
  Future<Lectura> enviar() async {
    final l = await leer();
    if (l is LecturaOk) await _mandar(l);
    if (state is! LecturaError || l is! LecturaOk) state = l;
    return state ?? l;
  }

  Future<void> _mandar(LecturaOk l) async {
    try {
      await ref.read(repartidoresRepositoryProvider).actualizarUbicacion(l.lat, l.lng);
      _ultimoEnvio = DateTime.now();
      state = l;
    } catch (e) {
      state = LecturaError('$e');
    }
  }

  /// Empieza a escuchar el GPS (en Android, con el servicio en segundo plano).
  void empezar() {
    _timer?.cancel();
    _compartiendo = true;
    if (simular && permitirSimularUbicacion) {
      _timer = Timer.periodic(const Duration(seconds: 15), (_) => enviar());
      return;
    }
    _escuchar();
    // Aunque no se mueva, cada 30 s confirma que sigue ahí.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await _revisarPermiso();
      final p = _ultima;
      if (p != null) _mandar(_lectura(p.latitude, p.longitude));
    });
  }

  void _recibir(Position p) {
    _ultima = p;
    posicion.value = p;
  }

  /// Abre el GPS con los ajustes del momento, o lo cierra si ya nadie lo usa.
  ///
  /// De a uno: geolocator guarda un solo stream y, sin esperar a que cierre el
  /// anterior, devuelve ese mismo con los ajustes viejos.
  void _escuchar() => _turno = _turno.then((_) => _reabrir());
  var _turno = Future<void>.value();

  Future<void> _reabrir() async {
    await _gps?.cancel();
    _gps = null;
    if (!(_compartiendo || _navegando) || (simular && permitirSimularUbicacion)) return;
    _gps = Geolocator.getPositionStream(locationSettings: _ajustes).listen(
      (p) {
        _recibir(p);
        final hace = _ultimoEnvio == null ? null : DateTime.now().difference(_ultimoEnvio!);
        if (!_compartiendo || (hace != null && hace < const Duration(seconds: 10))) return;
        // Se anota antes de que conteste la base: navegando hay una lectura por
        // segundo y, con mala señal, se amontonaban los envíos.
        _ultimoEnvio = DateTime.now();
        _mandar(_lectura(p.latitude, p.longitude));
      },
      onError: (Object e) => state = LecturaError('No pudimos leer tu ubicación ($e).'),
    );
  }

  /// El mapa de la navegación lo prende al entrar y lo apaga al salir. No
  /// cambia lo que se comparte: el que no está conectado navega igual, y su
  /// ubicación no sale del celular.
  void navegar(bool si) {
    if (_navegando == si) return;
    _navegando = si;
    _escuchar();
  }

  /// Si le saca el permiso de "todo el tiempo" desde los ajustes estando
  /// conectado, el stream del GPS no avisa nada: sigue andando mientras la app
  /// esté adelante. Se mira acá, sin volver a pedir, y la lectura pasa a
  /// [LecturaSinSegundoPlano] para que el inicio lo desconecte.
  Future<void> _revisarPermiso() async {
    if (!(_esAndroid || _esIos)) return;
    try {
      _segundoPlano = await Geolocator.checkPermission() == LocationPermission.always;
    } catch (_) {
      // Sin respuesta del sistema se deja como estaba: desconectarlo por un
      // error de lectura sería peor que esperar a la próxima vuelta.
    }
  }

  void parar() {
    _timer?.cancel();
    _timer = null;
    _compartiendo = false;
    _escuchar();
  }

  bool get activo => _compartiendo;
}

final ubicacionRiderProvider = NotifierProvider<UbicacionRider, Lectura?>(UbicacionRider.new);
