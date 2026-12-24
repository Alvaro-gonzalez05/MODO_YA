import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'oferta_sheet.dart';

/// Contenedor de la app del cadete con el dock flotante.
///
/// Atiende las ofertas en cualquier pantalla: la del envío en curso va encima
/// de esta, así que también le llegan manejando. Mientras haya una abierta
/// suena en loop, hasta que la acepta, la rechaza o vence.
class RepartidorShell extends ConsumerStatefulWidget {
  const RepartidorShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<RepartidorShell> createState() => _RepartidorShellState();
}

class _RepartidorShellState extends ConsumerState<RepartidorShell> {
  static const _items = [
    MyDockItem(icon: Symbols.sports_motorsports, label: 'Inicio'),
    MyDockItem(icon: Symbols.payments, label: 'Ganancias'),
    MyDockItem(icon: Symbols.account_circle, label: 'Perfil'),
  ];

  /// Ofertas ya mostradas, para no abrir dos veces la misma.
  final _vistas = <String>{};
  var _mostrando = false;

  Future<void> _atender(OfertaServicio oferta) async {
    if (_mostrando || _vistas.contains(oferta.id) || oferta.vencida) return;
    _mostrando = true;
    _vistas.add(oferta.id);

    final router = GoRouter.of(context);
    final enViaje = router.routerDelegate.currentConfiguration.last.matchedLocation.startsWith('/servicio/');
    final respuesta = await OfertaSheet.mostrar(context, oferta, enViaje: enViaje);
    _mostrando = false;
    if (!mounted) return;

    // Si se vencio no se llama a nada: la base ya la cierra sola y la pasa al
    // siguiente rider.
    if (respuesta == RespuestaOferta.vencio) {
      mostrarAviso(context, 'Se lo pasamos a otro rider');
      return;
    }
    try {
      await ref.read(enviosRepositoryProvider).responderOferta(oferta.id, acepta: respuesta == RespuestaOferta.acepta);
      if (respuesta != RespuestaOferta.acepta || !mounted) return;
      // Manejando no se lo saca de lo que está haciendo: el otro lo espera.
      if (enViaje) {
        mostrarAviso(context, 'Sumado a tu recorrido');
      } else {
        router.push('/servicio/${oferta.envio.id}');
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hayOferta = ref.watch(ofertasProvider).value?.isNotEmpty ?? false;
    ref.listen(ofertasProvider, (_, ahora) {
      final primera = ahora.value?.firstOrNull;
      if (primera != null) _atender(primera);
    });

    return MyAlarma(
      activa: hayOferta,
      sonido: MySonido.ofertaRider,
      child: MyDockScaffold(
        items: _items,
        conEtiquetas: true,
        currentIndex: widget.navigationShell.currentIndex,
        onSelect: (i) => widget.navigationShell.goBranch(
          i,
          initialLocation: i == widget.navigationShell.currentIndex,
        ),
        body: MyConCabeceraAmarilla(enCompu: true, child: widget.navigationShell),
      ),
    );
  }
}
