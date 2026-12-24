import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_core/my_core.dart';

import 'comun/cargando_page.dart';
import 'features/admin/admin_shell.dart';
import 'features/admin/ajustes_page.dart';
import 'features/admin/alta_cuenta_page.dart';
import 'features/admin/carteles_page.dart';
import 'features/admin/comercios_page.dart';
import 'features/admin/dashboard_page.dart';
import 'features/admin/liquidaciones_page.dart';
import 'features/admin/notificaciones_page.dart';
import 'features/admin/pedidos_page.dart';
import 'features/admin/promociones_admin_page.dart';
import 'features/admin/reclamos_page.dart';
import 'features/admin/repartidores_page.dart';
import 'features/admin/tarifas_page.dart';
import 'features/auth/cuenta_no_habilitada_page.dart';
import 'features/auth/login_page.dart';
import 'features/auth/registro_page.dart';
import 'features/cliente/carrito_page.dart';
import 'features/cliente/cliente_shell.dart';
import 'features/cliente/cuenta_cliente_page.dart';
import 'features/cliente/direcciones_page.dart';
import 'features/cliente/home_page.dart';
import 'features/cliente/local_page.dart';
import 'features/cliente/mis_mandados_page.dart';
import 'features/cliente/mis_pedidos_page.dart';
import 'features/cliente/mis_reclamos_page.dart';
import 'features/cliente/pedir_mandado_page.dart';
import 'features/cliente/pago_page.dart';
import 'features/cliente/plus_page.dart';
import 'features/cliente/pedido_seguimiento_page.dart';
import 'features/comercio/campanias_page.dart';
import 'features/comercio/comercio_shell.dart';
import 'features/comercio/crear_envio_page.dart';
import 'features/comercio/cuenta_local_page.dart';
import 'features/comercio/dinero_page.dart';
import 'features/comercio/historial_page.dart';
import 'features/comercio/horarios_page.dart';
import 'features/comercio/inicio_page.dart';
import 'features/comercio/menu_page.dart';
import 'features/comercio/mis_riders_page.dart';
import 'features/comercio/pedidos_local_page.dart';
import 'features/comercio/producto_form_page.dart';
import 'features/comercio/promociones_page.dart';
import 'features/comercio/reclamos_local_page.dart';
import 'features/comercio/seguimiento_page.dart';

/// Avisa a go_router cada vez que cambia la sesion, para que vuelva a decidir
/// a donde tiene que estar cada uno.
class _CambiosDeSesion extends ChangeNotifier {
  _CambiosDeSesion(Ref ref) {
    ref.listen(sesionActualProvider, (_, _) => notifyListeners());
  }
}

String _inicioDe(Sesion s) => switch (s.rol) {
      RolUsuario.admin => '/admin',
      RolUsuario.comercio => s.puedeOperar ? '/local' : '/no-habilitada',
      RolUsuario.cliente => '/cliente',
      // Los riders usan su propia app.
      RolUsuario.repartidor || null => '/no-habilitada',
    };

String? _prefijoDe(RolUsuario? rol) => switch (rol) {
      RolUsuario.admin => '/admin',
      RolUsuario.comercio => '/local',
      RolUsuario.cliente => '/cliente',
      _ => null,
    };

CustomTransitionPage<void> _paginaAcceso(GoRouterState state, Widget pantalla, {required bool avance}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: pantalla,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, _, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curva = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curva,
        child: SlideTransition(
          position: Tween<Offset>(begin: Offset(avance ? 0.045 : -0.045, 0), end: Offset.zero).animate(curva),
          child: child,
        ),
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final cambios = _CambiosDeSesion(ref);
  ref.onDispose(cambios.dispose);

  return GoRouter(
    initialLocation: '/cargando',
    refreshListenable: cambios,
    redirect: (context, state) {
      final sesion = ref.read(sesionActualProvider);
      final aca = state.matchedLocation;
      final esPublica = aca == '/entrar' || aca == '/registro';

      // Todavia no se sabe quien es (o fallo la carga): pantalla de espera,
      // que ademas muestra el error con opcion de reintentar.
      if (!sesion.hasValue) return aca == '/cargando' ? null : '/cargando';

      final s = sesion.value;
      if (s == null) return esPublica ? null : '/entrar';

      final inicio = _inicioDe(s);
      if (esPublica || aca == '/cargando') return inicio;
      if (inicio == '/no-habilitada') return aca == inicio ? null : inicio;

      // Nadie entra a las pantallas de otro rol, aunque escriba la ruta.
      final prefijo = _prefijoDe(s.rol);
      if (prefijo == null || !aca.startsWith(prefijo)) return inicio;
      return null;
    },
    routes: [
      GoRoute(path: '/cargando', builder: (_, _) => const CargandoPage()),
      GoRoute(path: '/entrar', pageBuilder: (_, state) => _paginaAcceso(state, const LoginPage(), avance: false)),
      GoRoute(path: '/registro', pageBuilder: (_, state) => _paginaAcceso(state, const RegistroPage(), avance: true)),
      GoRoute(path: '/no-habilitada', builder: (_, _) => const CuentaNoHabilitadaPage()),

      // ---- Cliente --------------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (_, state, shell) => ClienteShell(
          navigationShell: shell,
          enRaiz: ClienteShell.raices.contains(state.uri.path),
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/cliente',
              builder: (_, _) => const HomeClientePage(),
              routes: [
                GoRoute(path: 'local/:id', builder: (_, st) => LocalPage(comercioId: st.pathParameters['id']!)),
                GoRoute(path: 'carrito', builder: (_, _) => const CarritoPage()),
                GoRoute(path: 'pagar/:id', builder: (_, st) => PagoPage(id: st.pathParameters['id']!)),
                GoRoute(path: 'plus', builder: (_, _) => const PlusPage()),
                GoRoute(path: 'direcciones', builder: (_, _) => const DireccionesPage()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/cliente/pedidos',
              builder: (_, _) => const MisPedidosPage(),
              routes: [
                GoRoute(path: ':id', builder: (_, st) => PedidoSeguimientoPage(pedidoId: st.pathParameters['id']!)),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/cliente/mandados',
              builder: (_, _) => const MisMandadosPage(),
              routes: [
                GoRoute(path: 'nuevo', builder: (_, _) => const PedirMandadoPage()),
                GoRoute(
                  path: 'pagar/:id',
                  builder: (_, st) => PagoPage(id: st.pathParameters['id']!, esMandado: true),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/cliente/cuenta',
              builder: (_, _) => const CuentaClientePage(),
              routes: [
                GoRoute(path: 'reclamos', builder: (_, _) => const MisReclamosClientePage()),
              ],
            ),
          ]),
        ],
      ),

      // ---- Local ----------------------------------------------------------
      // Las pantallas de detalle van anidadas en su pestaña: en la PC siguen
      // con la barra lateral, y en el celular el dock se oculta. El orden de
      // las ramas es el de los destinos de `ComercioShell`.
      StatefulShellRoute.indexedStack(
        builder: (_, state, shell) => ComercioShell(
          navigationShell: shell,
          enRaiz: ComercioShell.raices.contains(state.uri.path),
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/local', builder: (_, _) => const InicioComercioPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/local/pedidos', builder: (_, _) => const PedidosLocalPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/local/menu',
              builder: (_, _) => const MenuPage(),
              routes: [
                GoRoute(path: 'producto', builder: (_, st) => ProductoFormPage(producto: st.extra as Producto?)),
                GoRoute(path: 'promociones', builder: (_, _) => const PromocionesPage()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/local/dinero', builder: (_, _) => const DineroLocalPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/local/campanias', builder: (_, _) => const CampaniasPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/local/envios',
              builder: (_, _) => const HistorialPage(),
              routes: [
                GoRoute(path: 'nuevo', builder: (_, _) => const CrearEnvioPage()),
                GoRoute(path: ':id', builder: (_, st) => SeguimientoPage(envioId: st.pathParameters['id']!)),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/local/cuenta',
              builder: (_, _) => const CuentaLocalPage(),
              routes: [
                GoRoute(path: 'horarios', builder: (_, _) => const HorariosPage()),
                GoRoute(path: 'riders', builder: (_, _) => const MisRidersPage()),
                GoRoute(path: 'reclamos', builder: (_, _) => const ReclamosLocalPage()),
              ],
            ),
          ]),
        ],
      ),

      // ---- Administracion -------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (_, state, shell) => AdminShell(
          navigationShell: shell,
          enRaiz: AdminShell.raices.contains(state.uri.path),
        ),
        // Mismo orden que los destinos de AdminShell.
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/admin', builder: (_, _) => const DashboardPage()),
            // A donde llevan los avisos de un reclamo. En la app se abren desde
            // el botón de la cabecera, encima de lo que se esté mirando.
            GoRoute(path: '/admin/reclamos', builder: (_, _) => const AdminReclamosPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/admin/pedidos', builder: (_, _) => const AdminPedidosPage()),
            // Los envíos están con los pedidos. La ruta queda por los avisos
            // que ya se mandaron.
            GoRoute(path: '/admin/envios', redirect: (_, _) => '/admin/pedidos'),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/admin/locales',
              builder: (_, _) => const AdminComerciosPage(),
              routes: [
                GoRoute(
                  path: 'nuevo',
                  builder: (_, st) => AltaCuentaPage(esLocal: true, desde: st.extra as Preinscripcion?),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/admin/riders',
              builder: (_, _) => const AdminRepartidoresPage(),
              routes: [
                GoRoute(
                  path: 'nuevo',
                  builder: (_, st) => AltaCuentaPage(esLocal: false, desde: st.extra as Preinscripcion?),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/admin/liquidaciones', builder: (_, _) => const LiquidacionesPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/admin/ajustes', builder: (_, _) => const AjustesPage()),
            GoRoute(path: '/admin/tarifas', builder: (_, _) => const AdminTarifasPage()),
            GoRoute(path: '/admin/carteles', builder: (_, _) => const AdminCartelesPage()),
            GoRoute(path: '/admin/notificaciones', builder: (_, _) => const AdminNotificacionesPage()),
            GoRoute(path: '/admin/promociones', builder: (_, _) => const AdminPromocionesPage()),
          ]),
        ],
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text('No existe la pantalla ${state.uri}')),
    ),
  );
});
