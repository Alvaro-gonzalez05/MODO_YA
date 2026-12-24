import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../navegacion/camino.dart';
import '../navegacion/guia.dart';
import '../navegacion/mapa_vivo.dart';
import '../navegacion/pantalla_con_mapa.dart';
import '../navegacion/voz.dart';
import 'codigo_de_entrega.dart';
import 'deslizar.dart';
import 'entregado.dart';
import 'ubicacion.dart';

/// Servicio en curso (B4 a B7): lo lleva hasta el local, espera la comida, lo
/// lleva hasta el cliente y confirma con el código.
class ServicioEnCursoPage extends ConsumerWidget {
  const ServicioEnCursoPage({super.key, required this.envioId});

  final String envioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final envio = ref.watch(envioProvider(envioId));

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: MyAsync(
        valor: envio,
        datos: (e) => switch (e?.estado) {
          null => _SinServicio(titulo: 'Servicio no encontrado', mensaje: 'Puede que lo hayan cancelado.'),
          EstadoEnvio.cancelado => _SinServicio(
              titulo: 'Servicio cancelado',
              mensaje: e!.motivoCancelacion ?? 'El envío se canceló.',
            ),
          EstadoEnvio.entregado => Entregado(envio: e!),
          _ => _EnViaje(envio: e!),
        },
      ),
    );
  }
}

class _SinServicio extends StatelessWidget {
  const _SinServicio({required this.titulo, required this.mensaje});

  final String titulo;
  final String mensaje;

  @override
  Widget build(BuildContext context) => Center(
        child: MyEmptyState(
          icon: Symbols.cancel,
          title: titulo,
          message: mensaje,
          action: FilledButton(onPressed: () => context.go('/'), child: const Text('Volver al inicio')),
        ),
      );
}

class _EnViaje extends ConsumerStatefulWidget {
  const _EnViaje({required this.envio});

  final Envio envio;

  @override
  ConsumerState<_EnViaje> createState() => _EnViajeState();
}

class _EnViajeState extends ConsumerState<_EnViaje> {
  final _voz = Voz();
  late final UbicacionRider _ubicacion = ref.read(ubicacionRiderProvider.notifier);
  Guia? _guia;
  var _abierto = false;
  var _todo = false;

  /// Ya está en la puerta del cliente y le pide el código.
  var _enLaPuerta = false;

  Envio get envio => widget.envio;

  bool get _vaAlRetiro => envio.estado.index < EstadoEnvio.retirado.index;
  Direccion get _adonde => _vaAlRetiro ? envio.origen : envio.destino;

  /// Los dos tramos en los que maneja; en el resto está parado.
  bool get _maneja => envio.estado == EstadoEnvio.asignado || envio.estado == EstadoEnvio.enCamino;

  @override
  void initState() {
    super.initState();
    _armarGuia();
  }

  @override
  void didUpdateWidget(_EnViaje viejo) {
    super.didUpdateWidget(viejo);
    if (viejo.envio.id == envio.id && viejo.envio.estado == envio.estado) return;
    _abierto = _todo = _enLaPuerta = false;
    _armarGuia();
  }

  @override
  void dispose() {
    _soltarGuia();
    super.dispose();
  }

  void _soltarGuia() {
    final g = _guia;
    if (g == null) return;
    _guia = null;
    g.dispose();
    _voz.callar();
    _ubicacion.navegar(false);
    _pantallaPrendida(false);
  }

  void _armarGuia() {
    _soltarGuia();
    final a = _adonde;
    if (!_maneja || !a.tieneCoordenadas) return;
    _ubicacion.navegar(true);
    _pantallaPrendida(true);
    final p = _ubicacion.posicion.value;
    final l = ref.read(ubicacionRiderProvider);
    _guia = Guia(
      destino: LatLng(a.lat!, a.lng!),
      nombre: _vaAlRetiro && !envio.esMandado ? envio.comercioNombre : a.calle,
      gps: _ubicacion.posicion,
      desde: p != null
          ? LatLng(p.latitude, p.longitude)
          : l is LecturaOk
              ? LatLng(l.lat, l.lng)
              : null,
      decir: _voz.decir,
    );
  }

  /// Con la pantalla apagada no se puede seguir un mapa.
  void _pantallaPrendida(bool si) => WakelockPlus.toggle(enable: si).catchError((Object _) {});

  Future<void> _hacer(Future<void> Function() que) async {
    try {
      await que();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  EnviosRepository get _envios => ref.read(enviosRepositoryProvider);

  List<Envio> get _otros =>
      (ref.read(enviosEnCursoProvider).value ?? const <Envio>[]).where((e) => e.id != envio.id).toList();

  /// Los otros que retira en este mismo local (0056): llega y sale una vez.
  List<Envio> get _delMismoLocal => _otros
      .where((e) =>
          !envio.esMandado && e.comercioId == envio.comercioId && e.estado.index < EstadoEnvio.retirado.index)
      .toList();

  Future<void> _llegar() => _hacer(() async {
        if (!_vaAlRetiro) {
          setState(() => _enLaPuerta = true);
          _voz.callar();
          return;
        }
        await _envios.avanzar(envio.id, EstadoEnvio.enLocal);
        for (final o in _delMismoLocal.where((e) => e.estado == EstadoEnvio.asignado)) {
          await _envios.avanzar(o.id, EstadoEnvio.enLocal);
        }
      });

  Future<void> _yaLoTengo(List<Envio> juntos) => _hacer(() async {
        // Primero los otros: apenas se marca este, la pantalla cambia.
        for (final o in juntos) {
          // Se lo sumaron cuando ya estaba en el local.
          if (o.estado == EstadoEnvio.asignado) await _envios.avanzar(o.id, EstadoEnvio.enLocal);
          await _envios.avanzar(o.id, EstadoEnvio.retirado);
        }
        await _envios.avanzar(envio.id, EstadoEnvio.retirado);
        await _envios.avanzar(envio.id, EstadoEnvio.enCamino);
      });

  Future<void> _llamar() async {
    final numero = envio.cliente.telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    final ok = await launchUrl(Uri(scheme: 'tel', path: numero));
    if (!ok && mounted) mostrarError(context, 'No pudimos abrir el teléfono. Es el ${envio.cliente.telefono}.');
  }

  /// Google Maps, por si lo prefiere: sabe del tránsito y de calles cortadas.
  /// Sin coordenadas, busca la dirección.
  Future<void> _abrirGoogleMaps() async {
    final a = _adonde;
    final adonde = a.tieneCoordenadas ? '${a.lat},${a.lng}' : '${a.calle}, Malargüe, Mendoza';
    final url = Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': adonde, 'travelmode': 'driving'});
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) mostrarError(context, 'No pudimos abrir el mapa.');
  }

  Future<void> _bajarse() async {
    final motivo = await pedirTexto(
      context,
      titulo: '¿Te bajás de este envío?',
      // El motivo es lo único que después lee la administración para decidir
      // si le cobra el cargo o no, así que se le avisa antes de escribirlo.
      ayuda: 'Vuelve a la búsqueda y lo toma otro rider. Según el motivo, la '
          'administración te puede cobrar un cargo.',
      label: 'Por qué te bajás',
      aceptar: 'Me bajo',
    );
    if (motivo == null) return;
    await _hacer(() async {
      await _envios.abandonar(envio.id, motivo);
      if (!mounted) return;
      await mostrarExito(
        context,
        titulo: 'Te bajaste del envío',
        mensaje: 'Ya salió a buscar otro rider.',
        icono: Symbols.person_off,
      );
      if (mounted) context.go('/');
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(enviosEnCursoProvider);
    final guia = _guia;
    return PopScope(
      canPop: !_enLaPuerta,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) setState(() => _enLaPuerta = false);
      },
      child: guia == null
          ? _pantalla(null)
          : ListenableBuilder(listenable: guia, builder: (_, _) => _pantalla(guia)),
    );
  }

  Widget _pantalla(Guia? guia) {
    final navega = _maneja && !_enLaPuerta;
    final arriba = MediaQuery.paddingOf(context).top;
    final a = _adonde;
    final camino = guia?.camino;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: navega || MyColors.esOscuro ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PantallaConMapa(
        mapa: (tapado) => MapaVivo(
          vista: envio.estado == EstadoEnvio.enLocal || _enLaPuerta
              ? VistaMapa.yo
              : _todo || camino == null
                  ? VistaMapa.todo
                  : VistaMapa.navegar,
          zoom: 1.5,
          yo: navega ? guia?.yo : _parado,
          rumbo: guia?.rumbo ?? 0,
          caminos: [if (navega && camino != null) camino],
          avance: guia?.avance ?? 0,
          velocidad: guia?.velocidad ?? 0,
          enCamino: navega && (guia?.enCamino ?? false),
          arriba: navega ? arriba + 130 : arriba + 40,
          abajo: tapado,
          pines: [
            // Ya está ahí: la flecha taparía el pin.
            if (a.tieneCoordenadas && (navega || envio.estado == EstadoEnvio.retirado))
              PinDeMapa(
                punto: aMetros(LatLng(a.lat!, a.lng!)),
                icono: !_vaAlRetiro
                    ? Symbols.home
                    : envio.esMandado
                        ? Symbols.inventory_2
                        : Symbols.storefront,
                texto: _vaAlRetiro && !envio.esMandado ? envio.comercioNombre : a.calle,
                oscuro: !_vaAlRetiro,
              ),
          ],
        ),
        encima: (tapado) => [
          if (navega) Positioned(top: 0, left: 0, right: 0, child: _Cartel(guia: guia, destino: _nombreDestino)),
          Positioned(
            left: 12,
            bottom: tapado + 24,
            child: BotonDeMapa(
              icono: Symbols.arrow_back,
              nombre: 'Volver',
              onTap: () => _enLaPuerta
                  ? setState(() => _enLaPuerta = false)
                  : context.canPop()
                      ? context.pop()
                      : context.go('/'),
            ),
          ),
          if (navega && camino != null)
            Positioned(
              right: 12,
              bottom: tapado + 16,
              child: Column(
                children: [
                  ValueListenableBuilder(
                    valueListenable: Voz.callada,
                    builder: (_, callada, _) => BotonDeMapa(
                      icono: callada ? Symbols.volume_off : Symbols.volume_up,
                      nombre: callada ? 'Prender la voz' : 'Apagar la voz',
                      marcado: callada,
                      onTap: () {
                        Voz.callada.value = !callada;
                        if (!callada) _voz.callar();
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  BotonDeMapa(
                    icono: _todo ? Symbols.navigation : Symbols.route,
                    nombre: _todo ? 'Volver a la moto' : 'Ver todo el recorrido',
                    onTap: () => setState(() => _todo = !_todo),
                  ),
                ],
              ),
            ),
        ],
        hoja: _hoja(guia),
        pie: _pie(guia),
      ),
    );
  }

  /// Dónde está cuando no maneja: en el local hasta que sale, y después en la
  /// puerta del cliente.
  Offset? get _parado {
    final d = _enLaPuerta ? envio.destino : envio.origen;
    return d.tieneCoordenadas ? aMetros(LatLng(d.lat!, d.lng!)) : null;
  }

  String get _nombreDestino => _vaAlRetiro && !envio.esMandado ? envio.comercioNombre : _adonde.calle;

  // --- La hoja ---------------------------------------------------------------

  Widget _hoja(Guia? guia) {
    if (_enLaPuerta) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TituloDeHoja(
                  'Pedile el código a ${envio.cliente.nombre.split(' ').first}',
                  bajada: [
                    envio.destino.calle,
                    ?envio.destino.referencia,
                    ?envio.cliente.indicaciones,
                  ].join(' · '),
                ),
              ),
              const SizedBox(width: MySpacing.xs),
              _llamarCliente,
            ],
          ),
          if (envio.hayQueCobrar) AvisoDeHoja(icono: Symbols.payments, texto: envio.textoCobro),
          CodigoDeEntrega(
            confirmar: (codigo) async {
              try {
                await _envios.confirmarEntrega(envio.id, codigo);
                return true;
              } catch (e) {
                if (mounted) mostrarError(context, e);
                return false;
              }
            },
          ),
        ],
      );
    }
    return switch (envio.estado) {
      EstadoEnvio.enLocal => _enElLocal(),
      _ => _enLaCalle(guia),
    };
  }

  Widget _enElLocal() {
    final juntos = _delMismoLocal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(alignment: Alignment.centerLeft, child: MyBadge('Llegaste', icon: Symbols.storefront)),
        const SizedBox(height: MySpacing.xs),
        Row(
          children: [
            Expanded(
              child: TituloDeHoja(
                envio.esMandado ? envio.origen.calle : envio.comercioNombre,
                bajada: envio.esMandado
                    ? 'Retirá: ${envio.origen.referencia ?? 'lo que te indique el cliente'}.'
                    // Por el nombre y no por el código: el local ve el del
                    // pedido (P-…) y el rider el del envío (MY-…).
                    : 'Pedí lo de ${[envio, ...juntos].map((e) => e.cliente.nombre).join(' y lo de ')}',
              ),
            ),
            // En un mandado no hay local que lo atienda: si no encuentra qué
            // retirar, al único que puede llamar es al cliente.
            if (envio.esMandado) _llamarCliente,
          ],
        ),
        if (envio.pedidoId != null) _Cocina(listo: !envio.esperaALaCocina),
        for (final j in juntos)
          if (j.esperaALaCocina && !envio.esperaALaCocina)
            AvisoDeHoja(icono: Symbols.skillet, texto: 'Lo de ${j.cliente.nombre} todavía no está listo.'),
        for (final o in _otros.where((o) => !juntos.contains(o))) _otroEnvio(o),
      ],
    );
  }

  Widget _enLaCalle(Guia? guia) {
    final camino = guia?.camino;
    final cliente = envio.cliente;
    final gris = MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant);
    final juntos = _vaAlRetiro ? _delMismoLocal.length : 0;
    final indicaciones = _vaAlRetiro
        ? (envio.esMandado ? envio.origen.referencia : null)
        : [?envio.destino.referencia, ?cliente.indicaciones].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (camino != null)
                    Text.rich(
                      TextSpan(
                        text: guia!.falta < 15
                            ? 'Llegaste'
                            : '${max(1, (camino.faltan(guia.avance).inSeconds / 60).round())} min  ',
                        children: [
                          if (guia.falta >= 15)
                            TextSpan(text: distanciaCorta(guia.falta), style: gris.copyWith(fontSize: 16)),
                        ],
                      ),
                      style: MyType.headlineLg.copyWith(height: 1.15),
                    )
                  else
                    Text(
                      _vaAlRetiro ? 'Andá a retirarlo' : 'Llevalo a la entrega',
                      style: MyType.headlineMd,
                    ),
                  Text.rich(
                    TextSpan(
                      text: _vaAlRetiro ? 'Vas a ' : 'Le llevás a ',
                      children: [
                        TextSpan(
                          text: _vaAlRetiro
                              ? (envio.esMandado ? envio.origen.calle : envio.comercioNombre)
                              : cliente.nombre,
                          style: MyType.labelLg.copyWith(fontSize: 15, color: MyColors.onSurface),
                        ),
                        if (_vaAlRetiro && !envio.esMandado) TextSpan(text: ', ${envio.origen.calle}'),
                        if (!_vaAlRetiro) TextSpan(text: ', ${envio.destino.calle}'),
                        if (juntos > 0) TextSpan(text: ' · ${juntos + 1} pedidos'),
                      ],
                    ),
                    style: gris,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (!_vaAlRetiro || envio.esMandado) ...[const SizedBox(width: MySpacing.xs), _llamarCliente],
            if (guia != null) ...[
              const SizedBox(width: MySpacing.xs),
              IconButton(
                tooltip: _abierto ? 'Ver menos' : 'Más opciones',
                onPressed: () => setState(() => _abierto = !_abierto),
                style: IconButton.styleFrom(
                  fixedSize: const Size(50, 50),
                  backgroundColor: MyColors.surfaceContainerHigh,
                  foregroundColor: MyColors.onSurface,
                ),
                icon: Icon(_abierto ? Symbols.expand_more : Symbols.expand_less),
              ),
            ],
          ],
        ),
        if (camino != null) ...[
          const SizedBox(height: MySpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(MyRadius.full),
            child: LinearProgressIndicator(
              value: camino.largo == 0 ? 1 : guia!.avance / camino.largo,
              minHeight: 6,
              color: MyColors.primary,
              backgroundColor: MyColors.surfaceContainerHigh,
            ),
          ),
        ],
        // Bien visible, para que no se le pase al entregar.
        if (envio.hayQueCobrar && !_vaAlRetiro) AvisoDeHoja(icono: Symbols.payments, texto: envio.textoCobro),
        if (_desplegado(guia)) ...[
          if (indicaciones != null && indicaciones.isNotEmpty)
            AvisoDeHoja(icono: Symbols.chat, texto: '“$indicaciones”'),
          for (final o in _otros) _otroEnvio(o),
        ],
      ],
    );
  }

  /// Sin mapa que seguir no hay por qué esconder nada.
  bool _desplegado(Guia? guia) => _abierto || guia == null;

  Widget? _pie(Guia? guia) {
    if (_enLaPuerta) return null;
    final bajarse = TextButton(
      onPressed: _bajarse,
      style: TextButton.styleFrom(foregroundColor: MyColors.error),
      child: const Text('No puedo seguir con este envío'),
    );

    if (envio.estado == EstadoEnvio.enLocal) {
      final listos = _delMismoLocal.where((e) => !e.esperaALaCocina).toList();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Llegó antes de que la cocina termine: la base no lo deja retirar
          // (0084), así que no hay nada que deslizar hasta que esté.
          if (!envio.esperaALaCocina)
            Deslizar(
              texto: listos.isEmpty ? 'Ya lo tengo' : 'Ya tengo los ${listos.length + 1}',
              onListo: () => _yaLoTengo(listos),
            ),
          bajarse,
        ],
      );
    }
    if (envio.estado == EstadoEnvio.retirado) {
      return MyBotonAccion(
        label: 'Salgo para el cliente',
        icon: Symbols.navigation,
        onPressed: () => _hacer(() => _envios.avanzar(envio.id, EstadoEnvio.enCamino)),
      );
    }

    final desplegado = _desplegado(guia);
    if (!desplegado && !(guia?.cerca ?? false)) return null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MyBotonAccion(label: 'Ya llegué', icon: Symbols.flag, onPressed: _llegar),
        if (desplegado) ...[
          const SizedBox(height: MySpacing.xs),
          OutlinedButton.icon(
            onPressed: _abrirGoogleMaps,
            icon: const Icon(Symbols.map, size: 22),
            label: const Text('Abrir en Google Maps'),
          ),
          // La base solo deja bajarse antes de retirar: con el pedido encima
          // ya no es un problema de asignación y lo resuelve una persona (0061).
          if (_vaAlRetiro) bajarse,
        ],
      ],
    );
  }

  Widget get _llamarCliente => IconButton(
        tooltip: 'Llamar',
        onPressed: _llamar,
        style: IconButton.styleFrom(
          fixedSize: const Size(50, 50),
          backgroundColor: MyColors.primary,
          foregroundColor: MyColors.onPrimary,
        ),
        icon: const Icon(Symbols.call, fill: 1),
      );

  /// Lleva dos (0056, 0077): que no se olvide del otro.
  Widget _otroEnvio(Envio o) => AvisoDeHoja(
        icono: Symbols.package_2,
        texto: o.estado.index < EstadoEnvio.retirado.index
            ? 'También retirás ${o.codigo} en ${o.esMandado ? o.origen.calle : o.comercioNombre}.'
            : 'También llevás ${o.codigo} a ${o.destino.calle}.',
        onTap: () => context.pushReplacement('/servicio/${o.id}'),
      );
}

/// El cartel negro de arriba: hacia dónde doblar, a cuánto y en qué calle.
class _Cartel extends StatelessWidget {
  const _Cartel({required this.guia, required this.destino});

  final Guia? guia;
  final String destino;

  static IconData _icono(String tipo) => switch (tipo) {
        'izquierda' => Symbols.turn_left,
        'derecha' => Symbols.turn_right,
        'leve_izquierda' => Symbols.turn_slight_left,
        'leve_derecha' => Symbols.turn_slight_right,
        'cerrada_izquierda' => Symbols.turn_sharp_left,
        'cerrada_derecha' => Symbols.turn_sharp_right,
        'vuelta' => Symbols.u_turn_left,
        'rotonda' => Symbols.roundabout_right,
        'llegada' => Symbols.flag,
        _ => Symbols.straight,
      };

  @override
  Widget build(BuildContext context) {
    final g = guia;
    final c = g?.camino;
    final blanco = MyType.labelLg.copyWith(color: Colors.white, fontSize: 15, height: 1.3);

    IconData icono;
    String grande;
    InlineSpan chico;
    GiroEn? despues;
    if (g == null) {
      icono = Symbols.location_off;
      grande = 'Sin mapa';
      chico = const TextSpan(text: 'Esta dirección no está marcada en el mapa.');
    } else if (g.yo == null) {
      icono = Symbols.my_location;
      grande = 'Un segundo…';
      chico = const TextSpan(text: 'Buscando dónde estás.');
    } else if (c == null) {
      icono = g.sinRuta ? Symbols.wifi_off : Symbols.route;
      grande = g.sinRuta ? 'Sin camino' : 'Un segundo…';
      chico = TextSpan(text: g.sinRuta ? 'Revisá la señal. Seguimos probando.' : 'Armando el camino.');
    } else if (!g.enCamino) {
      icono = Symbols.alt_route;
      grande = 'Otro camino';
      chico = const TextSpan(text: 'Te saliste: buscamos por dónde seguir.');
    } else {
      final giro = c.proximoGiro(g.avance);
      final llega = giro.tipo == 'llegada';
      icono = llega && !c.diceLosGiros ? Symbols.straight : _icono(giro.tipo);
      grande = distanciaCorta(giro.en - g.avance);
      final calle = llega ? destino : giro.calle;
      chico = TextSpan(
        text: llega
            ? (c.diceLosGiros ? 'Llegás a ' : 'Seguí la línea amarilla hasta ')
            : '${textoDeGiro(giro.tipo)}${calle == null ? '' : ' en '}',
        children: [if (calle != null) TextSpan(text: calle, style: blanco.copyWith(color: MyColors.primary))],
      );
      if (!llega) {
        final n = c.proximoGiro(giro.en);
        if (n.en - giro.en < 260) despues = n;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 12, 16, 14),
          decoration: const BoxDecoration(
            color: Color(0xFF17150C),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 6))],
          ),
          child: Row(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(color: MyColors.primary, borderRadius: BorderRadius.circular(20)),
                child: Icon(icono, size: 44, color: MyColors.onPrimary, weight: 600),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      grande,
                      style: MyType.displayLg.copyWith(
                        color: Colors.white,
                        fontSize: 32,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text.rich(chico, style: blanco, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (despues != null)
          Container(
            margin: const EdgeInsets.only(left: 26),
            padding: const EdgeInsets.fromLTRB(12, 7, 14, 8),
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 60),
            decoration: const BoxDecoration(
              color: Color(0xFF2B2819),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icono(despues.tipo), size: 18, color: MyColors.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Después, ${despues.tipo == 'llegada' ? 'llegaste' : despues.calle ?? textoDeGiro(despues.tipo).toLowerCase()}',
                    style: blanco.copyWith(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Si la comida está o falta, de un vistazo.
class _Cocina extends StatelessWidget {
  const _Cocina({required this.listo});

  final bool listo;

  @override
  Widget build(BuildContext context) {
    final color = listo ? MyColors.onSuccessContainer : MyColors.onPrimaryFixed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      margin: const EdgeInsets.only(top: MySpacing.md),
      padding: const EdgeInsets.all(MySpacing.md),
      decoration: BoxDecoration(
        color: listo ? MyColors.successContainer : MyColors.primaryFixed,
        borderRadius: BorderRadius.circular(MyRadius.card),
      ),
      child: Row(
        children: [
          SizedBox(width: 72, height: 72, child: _Olla(listo: listo)),
          const SizedBox(width: MySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listo ? '¡Está listo!' : 'Lo están terminando',
                  style: MyType.headlineSm.copyWith(color: color, fontSize: 20),
                ),
                Text(
                  listo ? 'Agarralo y salí' : 'Te avisamos apenas salga',
                  style: MyType.bodyMd.copyWith(color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Olla extends StatefulWidget {
  const _Olla({required this.listo});

  final bool listo;

  @override
  State<_Olla> createState() => _OllaState();
}

class _OllaState extends State<_Olla> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mover();
  }

  @override
  void didUpdateWidget(_Olla viejo) {
    super.didUpdateWidget(viejo);
    _mover();
  }

  void _mover() {
    if (widget.listo || MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PintorDeOlla(_c, widget.listo));
}

class _PintorDeOlla extends CustomPainter {
  _PintorDeOlla(this.t, this.listo) : super(repaint: t);

  final Animation<double> t;
  final bool listo;

  @override
  bool shouldRepaint(_PintorDeOlla viejo) => viejo.listo != listo;

  @override
  void paint(Canvas c, Size tam) {
    c.scale(tam.width / 100);
    final amarillo = Paint()..color = const Color(0xFFFFC800);
    final tinta = Paint()..color = const Color(0xFF171200);
    Paint trazo(double ancho, [Color color = const Color(0xFF171200)]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ancho
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    if (listo) {
      // La bolsa, con el tilde.
      c.drawPath(Path()..addPolygon(const [Offset(24, 36), Offset(76, 36), Offset(71, 86), Offset(29, 86)], true), amarillo);
      c.drawPath(
        Path()
          ..moveTo(38, 40)
          ..lineTo(38, 28)
          ..arcToPoint(const Offset(62, 28), radius: const Radius.circular(12))
          ..lineTo(62, 40),
        trazo(5),
      );
      c.drawPath(
        Path()
          ..moveTo(39, 62)
          ..lineTo(47, 70)
          ..lineTo(62, 54),
        trazo(7),
      );
      return;
    }
    final k = t.value;
    for (final (x, corrido) in const [(40.0, 0.0), (58.0, 0.45)]) {
      final v = (k + corrido) % 1;
      c.drawPath(
        Path()
          ..moveTo(x, 30 - 8 * v)
          ..relativeQuadraticBezierTo(-5, -6, 0, -12),
        trazo(4, const Color(0xFF8A6D00).withValues(alpha: sin(v * pi))),
      );
    }
    // La tapa salta con el hervor.
    c.save();
    c.translate(0, -2.5 * sin(k * 4 * pi).abs());
    c.drawPath(
      Path()
        ..moveTo(22, 46)
        ..arcToPoint(const Offset(78, 46), radius: const Radius.elliptical(28, 12))
        ..close(),
      tinta,
    );
    c.drawCircle(const Offset(50, 32), 5, tinta);
    c.restore();
    c.drawRRect(
      RRect.fromLTRBAndCorners(20, 49, 80, 85, bottomLeft: const Radius.circular(14), bottomRight: const Radius.circular(14)),
      amarillo,
    );
    c.drawLine(const Offset(12, 57), const Offset(20, 57), trazo(6));
    c.drawLine(const Offset(80, 57), const Offset(88, 57), trazo(6));
  }
}
