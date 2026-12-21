import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'comun/escritorio/escritorio.dart';
import 'comun/presentacion_arranque.dart';
import 'router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_AR');
  // Modo claro u oscuro elegido por el usuario, antes de dibujar nada.
  await MyTema.cargar();

  // Solo para pruebas automatizadas en web: expone el arbol de accesibilidad
  // como elementos del DOM para poder leer y tocar la app desde un navegador.
  // Se activa con --dart-define=MY_SEMANTICA=true; ninguna build real lo lleva.
  if (const bool.fromEnvironment('MY_SEMANTICA')) {
    SemanticsBinding.instance.ensureSemantics();
  }

  // En release, un widget que revienta se dibuja como un hueco vacio y el
  // problema pasa desapercibido. Preferimos verlo.
  ErrorWidget.builder = (detalle) => Material(
        color: MyColors.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            detalle.exceptionAsString(),
            style: TextStyle(fontSize: 11, color: MyColors.onErrorContainer),
          ),
        ),
      );

  // Firebase, para las notificaciones con la app cerrada. Es opcional: si
  // falla, la app arranca igual y los avisos se ven en la campanita.
  await MyPush.iniciar();
  await Escritorio.iniciar();

  try {
    await Backend.inicializar();
  } catch (e) {
    runApp(_ErrorDeArranque(error: e));
    return;
  }

  runApp(const ProviderScope(child: AppModoYa()));
}

/// App MODO YA: la usan clientes, locales y la administracion. Que pantallas
/// ve cada uno lo decide el rol de la cuenta.
///
/// Los riders tienen su propia app (apps/repartidor): necesitan ubicacion en
/// segundo plano, un permiso que las tiendas revisan mucho y que no tiene
/// sentido pedirle a un cliente.
/// En la compu, la X minimiza para quien tiene que oír los pedidos (el local y
/// la administración) y cierra para el cliente. Atado a la sesión: cambia al
/// entrar y al salir.
final _segundoPlanoProvider = Provider<void>((ref) {
  ref.listen(sesionActualProvider, (_, sesion) {
    final rol = sesion.value?.rol;
    Escritorio.quedarEnSegundoPlano(rol == RolUsuario.comercio || rol == RolUsuario.admin);
  }, fireImmediately: true);
});

/// La pantalla que pidió abrir una notificación tocada antes de que cargara la
/// sesión.
String? _rutaPendiente;

class AppModoYa extends ConsumerWidget {
  const AppModoYa({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Anota el celular para las notificaciones mientras haya sesión.
    ref.watch(pushProvider);
    ref.watch(_segundoPlanoProvider);

    final router = ref.watch(routerProvider);

    // Tocar una notificación abre la pantalla que corresponde. El pedido manda
    // sobre el destino: si el aviso salió porque quedó un pedido sin pagar, lo
    // único que sirve es abrir el pago de ese pedido.
    ref.listen(pushDestinoProvider, (_, valor) {
      final datos = valor.value;
      if (datos == null) return;
      final pedido = datos['pedido_id'];
      // Los avisos del pedido (0080) traen la pantalla armada en `ruta`: el
      // pedido nuevo del local, el seguimiento del cliente. No traen
      // `pedido_id` a propósito, porque eso abre el pago.
      final directa = datos['ruta'];
      final ruta = directa != null && directa.startsWith('/')
          ? directa
          : pedido != null && pedido.isNotEmpty
          ? '/cliente/pagar/$pedido'
          : switch (datos['destino']) {
              'inicio' => '/cliente',
              'mis_pedidos' => '/cliente/pedidos',
              'plus' => '/cliente/plus',
              'local' when (datos['destino_id'] ?? '').isNotEmpty =>
                '/cliente/local/${datos['destino_id']}',
              _ => null,
            };
      if (ruta == null) return;
      // Con la app cerrada del todo, el toque llega antes de saber quién es: el
      // router todavía está en /cargando y lo pisaría con el inicio. Se guarda
      // y se abre cuando la sesión termina de cargar.
      if (ref.read(sesionActualProvider).value == null) {
        _rutaPendiente = ruta;
      } else {
        router.go(ruta);
      }
    });
    ref.listen(sesionActualProvider, (_, sesion) {
      final ruta = _rutaPendiente;
      if (ruta == null || sesion.value == null) return;
      _rutaPendiente = null;
      // Después de que el router resuelva su propia redirección al inicio.
      Future.microtask(() => router.go(ruta));
    });

    return MaterialApp.router(
      title: 'MODO YA',
      debugShowCheckedModeBanner: false,
      theme: MyTheme.claro,
      darkTheme: MyTheme.oscuro,
      themeMode: ref.watch(temaProvider),
      routerConfig: router,
      // Aviso de version nueva, encima de todas las pantallas.
      builder: (context, child) => MyAvisoActualizacion(
        app: 'modo_ya',
        versionActual: Entorno.version,
        urlManifiesto: Entorno.urlActualizaciones,
        child: PresentacionArranque(child: child ?? const SizedBox.shrink()),
      ),
      locale: const Locale('es', 'AR'),
      supportedLocales: const [Locale('es', 'AR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}

class _ErrorDeArranque extends StatelessWidget {
  const _ErrorDeArranque({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: MyTheme.actual,
      home: Scaffold(
        body: MyEmptyState(
          title: 'La app no está configurada',
          message: '$error',
        ),
      ),
    );
  }
}
