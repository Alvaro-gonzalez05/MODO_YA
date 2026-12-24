import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/menu_usuario.dart';
import '../../comun/notificaciones.dart';
import 'carrito.dart';

/// Contenedor del cliente: barra lateral en la PC, dock en el celular. Las
/// pantallas de detalle (local, carrito, seguimiento) esconden el dock.
class ClienteShell extends ConsumerWidget {
  const ClienteShell({super.key, required this.navigationShell, required this.enRaiz});

  final StatefulNavigationShell navigationShell;
  final bool enRaiz;

  static const raices = {'/cliente', '/cliente/pedidos', '/cliente/mandados', '/cliente/cuenta'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Timbre cuando un pedido pasa a "en camino": el rider sale para su casa.
    // Se escucha aca para que suene en cualquier pantalla.
    ref.listen(pedidosDelClienteProvider, (antes, ahora) {
      final previos = {for (final p in antes?.value ?? const <Pedido>[]) p.id: p.estado};
      if (antes?.value == null) return;
      final salio = (ahora.value ?? const <Pedido>[]).any(
        (p) => p.estado == EstadoPedido.enCamino && previos[p.id] != null && previos[p.id] != EstadoPedido.enCamino,
      );
      if (salio) MySonidos.tocar(MySonido.riderEnCamino);
    });

    final sesion = ref.watch(sesionProvider);
    final direccion = ref.watch(direccionActualProvider);
    final pedidos = ref.watch(pedidosDelClienteProvider).value ?? const <Pedido>[];
    final enCurso = pedidos.where((p) => !p.estado.esFinal && p.estado != EstadoPedido.carrito).toList();
    final activos = enCurso.length;

    final mandados = ref.watch(misMandadosProvider).value ?? const <Envio>[];
    final mandadosEnCurso = mandados.where((m) => !m.estado.esFinal).toList();

    // La barra lleva a ver por dónde viene: donde eso ya se está viendo,
    // sobra. Si hay mas de uno en curso mostramos el ultimo: es el que la
    // persona acaba de hacer y del que esta pendiente. El pedido le gana al
    // mandado porque la comida se enfría.
    final ruta = GoRouterState.of(context).uri.path;
    final _EnCurso? aMostrar = enCurso.isNotEmpty
        ? (ruta.startsWith('/cliente/pedidos') ? null : _EnCurso.pedido(enCurso.last))
        : mandadosEnCurso.isNotEmpty
            ? (ruta.startsWith('/cliente/mandados') ? null : _EnCurso.mandado(mandadosEnCurso.first))
            : null;

    return MyConCabeceraAmarilla(
      child: MyAppShell(
        seccion: 'Delivery',
        destinos: [
          const MyDestino(icon: Symbols.home, label: 'Inicio'),
          MyDestino(icon: Symbols.receipt_long, label: 'Pedidos', contador: activos),
          MyDestino(icon: Symbols.sports_motorsports, label: 'Mandados', contador: mandadosEnCurso.length),
          const MyDestino(icon: Symbols.account_circle, label: 'Cuenta'),
        ],
        indice: navigationShell.currentIndex,
        onSelect: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        usuarioNombre: sesion.nombre,
        usuarioDetalle: sesion.email,
        accionesUsuario: accionesDeUsuario(context, ref),
        estado: MyPastillaEstado(
          texto: direccion == null ? 'Sin dirección de entrega' : 'Entregar en ${direccion.calle}',
          color: direccion == null ? MyColors.outline : MyColors.primary,
        ),
        version: versionVisible,
        mostrarDock: enRaiz,
        dockConEtiquetas: true,
        // En el celular la campanita va en la cabecera del inicio; en la PC esa
        // cabecera no existe y sin esto no habria manera de ver las novedades.
        accionBarra: const MiCampanita(),
        // El pedido en curso no se pierde de vista al navegar: la barra queda
        // fija abajo y lleva al seguimiento de un toque. Va dentro de una
        // columna y no apilada, para que nunca tape el final del contenido.
        body: aMostrar == null
            ? navigationShell
            : Column(
                children: [
                  Expanded(child: navigationShell),
                  _BarraEnCurso(que: aMostrar, conDock: enRaiz),
                ],
              ),
      ),
    );
  }
}

/// Lo que muestra la barra fija: un pedido o un mandado que está en marcha.
class _EnCurso {
  const _EnCurso(this.icono, this.rotulo, this.detalle, this.ruta);

  /// Textos cortos a propósito: en la barra entra un renglón. El detalle
  /// completo está en la pantalla a la que lleva.
  factory _EnCurso.pedido(Pedido p) {
    final (rotulo, icono) = switch (p.estado) {
      EstadoPedido.pendientePago => ('Falta pagarlo', Symbols.credit_card),
      EstadoPedido.pagado => ('Esperando al local', Symbols.hourglass_top),
      EstadoPedido.aceptado => ('Pedido aceptado', Symbols.check_circle),
      EstadoPedido.enPreparacion => ('En preparación', Symbols.skillet),
      EstadoPedido.listo => ('Buscando rider', Symbols.search),
      EstadoPedido.enCamino => ('En camino', Symbols.sports_motorsports),
      _ => ('En curso', Symbols.receipt_long),
    };
    final minutos = p.minutosEstimados;
    return _EnCurso(
      icono,
      rotulo,
      minutos == null ? p.comercioNombre : '${p.comercioNombre} · ~$minutos min',
      '/cliente/pedidos/${p.id}',
    );
  }

  factory _EnCurso.mandado(Envio e) => _EnCurso(
        Symbols.sports_motorsports,
        'Tu mandado en curso',
        e.esperaElPago
            ? 'Falta pagarlo'
            : e.repartidorNombre == null
                ? 'Buscando rider…'
                : 'Lo lleva ${e.repartidorNombre}',
        '/cliente/mandados',
      );

  final IconData icono;
  final String rotulo;
  final String detalle;
  final String ruta;
}

/// Barra fija con lo que está en curso, al pie de todas las pantallas del
/// cliente. Es el mismo gesto que hacen Uber Eats o PedidosYa: mientras hay
/// algo en camino, siempre hay un acceso a mano para ver por dónde va.
class _BarraEnCurso extends StatelessWidget {
  const _BarraEnCurso({required this.que, required this.conDock});

  final _EnCurso que;

  /// En el celular el dock es una pildora que **flota encima** del contenido
  /// (MyAppShell lo arma con un Stack, no con un bottomNavigationBar). Sin
  /// dejarle su lugar, la barra queda abajo de todo y el dock la tapa.
  final bool conDock;

  @override
  Widget build(BuildContext context) {
    // 68 es el alto del dock y dockOffset lo que lo separa del borde. En la
    // compu no hay dock, así que no hay nada que esquivar.
    final altoDelDock = conDock && context.esMovil
        ? 68.0 + MySpacing.dockOffset + MediaQuery.paddingOf(context).bottom
        : 0.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(MySpacing.screenEdge, MySpacing.xs, MySpacing.screenEdge, altoDelDock + MySpacing.xs),
      child: SafeArea(
        top: false,
        bottom: altoDelDock == 0,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: MyApareceEn(
              desplazamiento: 30,
              child: Material(
                color: MyColors.dock,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(MyRadius.card),
                  side: MyColors.esOscuro
                      ? BorderSide(color: MyColors.primary.withValues(alpha: 0.3))
                      : BorderSide.none,
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.go(que.ruta),
                  child: Padding(
                    padding: const EdgeInsets.all(MySpacing.sm),
                    child: Row(
                      children: [
                        MyIconoCaja(que.icono, tamano: 40, circular: true),
                        const SizedBox(width: MySpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                que.rotulo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MyType.labelLg.copyWith(color: MyColors.inverseOnSurface),
                              ),
                              Text(
                                que.detalle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MyType.bodySm.copyWith(
                                  color: MyColors.inverseOnSurface.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: MySpacing.sm),
                        Icon(Symbols.chevron_right, size: 22, color: MyColors.primary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
