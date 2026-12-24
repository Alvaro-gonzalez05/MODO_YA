import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../navegacion/camino.dart';
import '../navegacion/mapa_vivo.dart';
import '../navegacion/pantalla_con_mapa.dart';
import 'ubicacion.dart';

/// Respuesta del rider a una oferta.
enum RespuestaOferta { acepta, rechaza, vencio }

/// Pedido nuevo (B3): cuánto gana, qué tan lejos es y el recorrido entero. El
/// botón de aceptar se va vaciando: es el reloj. Si no responde a tiempo, el
/// envio pasa al siguiente rider.
///
/// Sin datos del cliente: todavia no acepto (la vista de la base tampoco los
/// trae).
class OfertaSheet extends ConsumerStatefulWidget {
  const OfertaSheet({super.key, required this.oferta, this.enViaje = false});

  final OfertaServicio oferta;

  /// Entró mientras maneja: va la hoja sola, encima del mapa que está
  /// siguiendo, para no taparle el recorrido.
  final bool enViaje;

  static Future<RespuestaOferta> mostrar(
    BuildContext context,
    OfertaServicio oferta, {
    bool enViaje = false,
  }) async {
    final r = await showGeneralDialog<RespuestaOferta>(
      context: context,
      // Sin el navigator raiz, el dock flotante queda encima de los botones.
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: enViaje ? Colors.black26 : Colors.transparent,
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => OfertaSheet(oferta: oferta, enViaje: enViaje),
      transitionBuilder: (_, anim, _, hijo) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: hijo,
      ),
    );
    return r ?? RespuestaOferta.vencio;
  }

  @override
  ConsumerState<OfertaSheet> createState() => _OfertaSheetState();
}

class _OfertaSheetState extends ConsumerState<OfertaSheet> {
  late Timer _timer;
  late Duration _restante = widget.oferta.restante;
  late final int _totalMs = _restante.inMilliseconds.clamp(1, 600000);
  Offset? _yo;
  List<Camino> _caminos = const [];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      final r = widget.oferta.restante;
      setState(() => _restante = r);
      if (r == Duration.zero) _cerrar(RespuestaOferta.vencio);
    });
    if (!widget.enViaje) _trazar();
  }

  /// El recorrido entero: de donde está al retiro y del retiro a la entrega.
  Future<void> _trazar() async {
    final Envio(:origen, :destino) = widget.oferta.envio;
    if (!origen.tieneCoordenadas || !destino.tieneCoordenadas) return;
    final o = LatLng(origen.lat!, origen.lng!);
    final l = ref.read(ubicacionRiderProvider);
    final yo = l is LecturaOk ? LatLng(l.lat, l.lng) : null;
    _yo = yo == null ? null : aMetros(yo);
    final rutas = await Future.wait([
      if (yo != null) MyMapa.ruta(desde: yo, hasta: o),
      MyMapa.ruta(desde: o, hasta: LatLng(destino.lat!, destino.lng!)),
    ]);
    if (mounted) setState(() => _caminos = [for (final r in rutas) Camino(r)]);
  }

  /// Cierra la hoja una sola vez. El reloj se frena antes: si siguiera
  /// andando mientras la hoja se va, al llegar a cero volveria a cerrar y se
  /// llevaria puestas las pantallas de abajo (la app quedaba en negro si el
  /// rider aceptaba en los ultimos segundos).
  void _cerrar(RespuestaOferta respuesta) {
    if (!_timer.isActive) return;
    _timer.cancel();
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop(respuesta);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.oferta;
    final envio = o.envio;
    final enCurso = ref.watch(enviosEnCursoProvider).value ?? const <Envio>[];
    // Si ya va para ese mismo local (0056), la oferta lo dice: es un pedido que
    // se suma al viaje, no un viaje nuevo. En vivo: al abrir la app la oferta
    // puede llegar antes que la lista de envios en curso.
    final sumaA = envio.esMandado
        ? null
        : enCurso.where((e) => !e.esMandado && e.comercioId == envio.comercioId).firstOrNull;
    // Los otros envíos que ya lleva (0077: con uno encima le puede llegar
    // otro, de cualquier local). Que lo sepa antes de aceptar.
    final lleva = enCurso.length;
    final km = o.distanciaAlRetiroKm + envio.cotizacion.distanciaKm;
    final gris = MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant);

    return PantallaConMapa(
      mapa: widget.enViaje
          ? null
          : (tapado) => MapaVivo(
                vista: VistaMapa.todo,
                yo: _yo,
                caminos: _caminos,
                trazar: true,
                arriba: MediaQuery.paddingOf(context).top + 50,
                abajo: tapado,
                pines: [
                  if (envio.origen.tieneCoordenadas)
                    PinDeMapa(
                      punto: aMetros(LatLng(envio.origen.lat!, envio.origen.lng!)),
                      icono: envio.esMandado ? Symbols.inventory_2 : Symbols.storefront,
                      texto: envio.esMandado ? 'Retiro' : envio.comercioNombre,
                    ),
                  if (envio.destino.tieneCoordenadas)
                    PinDeMapa(
                      punto: aMetros(LatLng(envio.destino.lat!, envio.destino.lng!)),
                      icono: Symbols.home,
                      texto: 'Entrega',
                      oscuro: true,
                    ),
                ],
              ),
      hoja: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: MyBadge(lleva > 0 ? 'Otro pedido' : 'Pedido nuevo', icon: Symbols.notifications_active),
                ),
              ),
              const SizedBox(width: MySpacing.sm),
              Text(envio.codigo, style: gris),
            ],
          ),
          const SizedBox(height: MySpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    Formato.pesos(envio.cotizacion.gananciaRepartidor),
                    style: MyType.displayLg.copyWith(fontSize: 54, height: 1, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: MySpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Formato.km(km), style: MyType.headlineMd.copyWith(fontSize: 20)),
                  Text('unos ${envio.cotizacion.minutosEstimados} min', style: gris),
                ],
              ),
            ],
          ),
          // Antes de aceptar tiene que saber si va a manejar plata.
          if (envio.hayQueCobrar) AvisoDeHoja(icono: Symbols.payments, texto: envio.textoCobro),
          if (sumaA != null)
            AvisoDeHoja(
              icono: Symbols.package_2,
              texto: 'Es de ${envio.comercioNombre}, igual que tu ${sumaA.codigo}: lo retirás en el mismo viaje.',
            )
          else if (lleva > 0)
            AvisoDeHoja(
              icono: Symbols.local_shipping,
              texto: 'Ya llevás $lleva ${lleva == 1 ? 'envío' : 'envíos'}: si aceptás, este se suma a tu recorrido.',
            ),
          const SizedBox(height: MySpacing.md),
          _Parada(
            icono: envio.esMandado ? Symbols.inventory_2 : Symbols.storefront,
            titulo: envio.nombreRetiro,
            // En un mandado, qué retirar es lo que decide si le sirve.
            bajada: [
              envio.origen.calle,
              if (envio.esMandado && envio.origen.referencia != null) envio.origen.referencia!,
            ].join(' · '),
            km: o.distanciaAlRetiroKm,
          ),
          const SizedBox(height: MySpacing.sm),
          _Parada(
            icono: Symbols.home,
            titulo: envio.destino.calle,
            bajada: 'Entrega',
            km: envio.cotizacion.distanciaKm,
            oscuro: true,
          ),
        ],
      ),
      // Fijos abajo: el detalle se puede bajar, pero aceptar o rechazar tiene
      // que estar a mano sin buscarlo mientras corre el reloj.
      pie: Row(
        children: [
          IconButton(
            tooltip: 'Rechazar',
            onPressed: () => _cerrar(RespuestaOferta.rechaza),
            style: IconButton.styleFrom(
              fixedSize: const Size(66, 66),
              backgroundColor: MyColors.surfaceContainerHigh,
              foregroundColor: MyColors.onSurface,
            ),
            icon: const Icon(Symbols.close, size: 28),
          ),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: _Aceptar(
              texto: lleva > 0 ? 'Sumar' : 'Aceptar',
              segundos: _restante.inSeconds,
              queda: (_restante.inMilliseconds / _totalMs).clamp(0.0, 1.0),
              onTap: () => _cerrar(RespuestaOferta.acepta),
            ),
          ),
        ],
      ),
    );
  }
}

class _Parada extends StatelessWidget {
  const _Parada({
    required this.icono,
    required this.titulo,
    required this.bajada,
    required this.km,
    this.oscuro = false,
  });

  final IconData icono;
  final String titulo;
  final String bajada;
  final double km;
  final bool oscuro;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: oscuro ? MyColors.onPrimary : MyColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: MyColors.primary),
            ),
            child: Icon(icono, size: 22, fill: 1, color: oscuro ? MyColors.primary : MyColors.onPrimary),
          ),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: MyType.headlineSm.copyWith(fontSize: 17, height: 1.2),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  bajada,
                  style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: MySpacing.xs),
          Text(Formato.km(km), style: MyType.headlineSm.copyWith(fontSize: 16)),
        ],
      );
}

/// Aceptar, que además es el reloj: el amarillo se vacía y en los últimos
/// segundos se pone naranja.
class _Aceptar extends StatelessWidget {
  const _Aceptar({required this.texto, required this.segundos, required this.queda, required this.onTap});

  final String texto;
  final int segundos;
  final double queda;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = segundos <= 8 ? const Color(0xFFFF9447) : MyColors.primary;
    return Material(
      color: Color.lerp(color, Colors.white, 0.6),
      borderRadius: BorderRadius.circular(MyRadius.full),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 66,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 200),
                    widthFactor: queda,
                    heightFactor: 1,
                    child: ColoredBox(color: color),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        texto,
                        style: MyType.headlineMd.copyWith(color: MyColors.onPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text('$segundos s', style: MyType.headlineSm.copyWith(color: MyColors.onPrimary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
