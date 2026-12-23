import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/menu_usuario.dart';
import 'avisos.dart';

/// Contenedor del panel de administración: cinco secciones y los ajustes.
///
/// Eran diez, y en el celular la mitad quedaba escondida en "Más". Pedidos y
/// Envíos son una sola; tarifas, carteles, mensajes y promociones están en
/// Ajustes; y los reclamos y los avisos son botones de la cabecera, a mano
/// desde cualquier lado.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.navigationShell, required this.enRaiz});

  final StatefulNavigationShell navigationShell;

  /// false en pantallas de detalle (alta de cuenta): en el celular se oculta el dock.
  final bool enRaiz;

  static const raices = {
    '/admin', '/admin/pedidos', '/admin/locales', '/admin/riders', '/admin/liquidaciones', '/admin/ajustes',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    final conectados = (ref.watch(todosLosRepartidoresProvider).value ?? const <Repartidor>[])
        .where((r) => r.conectado)
        .length;
    // Papeles sin mirar: es un rider que no puede empezar.
    final documentos = ref.watch(documentosSinRevisarProvider);

    return MyAppShell(
      seccion: 'Admin',
      // El mismo orden que las ramas de `router.dart`: si se mueve uno acá, se
      // mueve allá.
      destinos: [
        const MyDestino(icon: Symbols.home, label: 'Inicio'),
        const MyDestino(icon: Symbols.receipt_long, label: 'Pedidos'),
        const MyDestino(icon: Symbols.storefront, label: 'Locales'),
        MyDestino(icon: Symbols.sports_motorsports, label: 'Riders', contador: documentos),
        const MyDestino(icon: Symbols.payments, label: 'Plata'),
        // En el celular se llega por la tuerca de la cabecera.
        const MyDestino(icon: Symbols.settings, label: 'Ajustes', enDock: false),
      ],
      dockConEtiquetas: true,
      indice: navigationShell.currentIndex,
      onSelect: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
      usuarioNombre: sesion.nombre,
      usuarioDetalle: 'Administración',
      accionesUsuario: accionesDeUsuario(context, ref),
      estado: MyPastillaEstado(
        texto: conectados == 1 ? '1 rider conectado' : '$conectados riders conectados',
        color: conectados > 0 ? MyColors.success : MyColors.outline,
      ),
      version: versionVisible,
      mostrarDock: enRaiz,
      // La misma cabecera amarilla que el cliente y el local, con los reclamos y
      // los avisos adentro.
      body: MyConCabeceraAmarilla(
        enCompu: true,
        conRotulo: true,
        botones: const BotonesDelPanel(),
        child: navigationShell,
      ),
    );
  }
}
