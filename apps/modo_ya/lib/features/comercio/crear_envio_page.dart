import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'widgets/formulario.dart';

/// Pedir un rider para un pedido que entró por teléfono o WhatsApp.
///
/// Un solo buscador: se escribe la calle, se elige de las sugerencias de
/// Malargüe, el mapa va hasta ahí y el precio aparece solo. Antes había que
/// escribir la dirección y además marcarla en un mapa aparte; ahora el mapa a
/// pantalla completa queda para cuando el buscador no la encuentra.
///
/// El precio lo calcula el servidor con la distancia real entre el local y el
/// punto elegido; la app nunca manda importes.
class CrearEnvioPage extends ConsumerStatefulWidget {
  const CrearEnvioPage({super.key});

  @override
  ConsumerState<CrearEnvioPage> createState() => _CrearEnvioPageState();
}

class _CrearEnvioPageState extends ConsumerState<CrearEnvioPage> {
  final _form = GlobalKey<FormState>();
  final _calle = TextEditingController();
  final _foco = FocusNode();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _indicaciones = TextEditingController();

  var _paga = QuienPaga.cliente;
  LatLng? _destino;
  Cotizacion? _cotizacion;
  var _cotizando = false;

  var _sugerencias = const <MyLugar>[];
  var _buscando = false;
  Timer? _espera;

  /// Cada consulta lleva su número: una respuesta vieja que llega tarde no pisa
  /// a la última.
  var _vuelta = 0;

  @override
  void initState() {
    super.initState();
    // El borde del buscador se marca mientras se escribe.
    _foco.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _espera?.cancel();
    _foco.dispose();
    for (final c in [_calle, _nombre, _telefono, _indicaciones]) {
      c.dispose();
    }
    super.dispose();
  }

  void _alEscribir(String t) {
    // Cambiar la dirección invalida el precio: era de otro lugar.
    if (_destino != null) {
      setState(() {
        _destino = null;
        _cotizacion = null;
      });
    }
    _espera?.cancel();
    // Una consulta por pausa y no por letra: el plan gratis tiene un tope
    // diario y nadie lee sugerencias a mitad de palabra.
    _espera = Timer(const Duration(milliseconds: 350), () async {
      final vuelta = ++_vuelta;
      setState(() => _buscando = true);
      final lugares = await MyBuscadorDeDirecciones.buscar(t);
      if (!mounted || vuelta != _vuelta) return;
      setState(() {
        _buscando = false;
        _sugerencias = lugares;
      });
    });
  }

  Future<void> _elegir(MyLugar l) async {
    _vuelta++;
    _espera?.cancel();
    _foco.unfocus();
    setState(() {
      if (l.calle.isNotEmpty) _calle.text = l.calle;
      _sugerencias = const [];
      _buscando = false;
      _destino = l.punto;
      _cotizacion = null;
      _cotizando = true;
    });
    try {
      final c = await ref.read(enviosRepositoryProvider).cotizar(lat: l.punto.latitude, lng: l.punto.longitude);
      if (mounted && _destino == l.punto) setState(() => _cotizacion = c);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cotizando = false);
    }
  }

  /// Para cuando el buscador no la encuentra, o para acomodar el pin en la
  /// puerta justa.
  Future<void> _enElMapa() async {
    final origen = ref.read(comercioActualProvider).value?.direccion;
    final l = await MyMapa.elegirLugar(
      context,
      inicial: _destino ?? (origen != null && origen.tieneCoordenadas ? LatLng(origen.lat!, origen.lng!) : null),
      calle: _calle.text.trim(),
      titulo: 'Dónde se entrega',
      ayuda: 'Mové el mapa hasta que el pin quede sobre la casa del cliente.',
    );
    if (l != null) await _elegir(l);
  }

  Future<void> _confirmar() async {
    if (!_form.currentState!.validate()) return;
    if (_destino == null || _cotizacion == null) {
      mostrarError(context, 'Elegí a dónde va.');
      return;
    }
    try {
      final id = await ref.read(enviosRepositoryProvider).crearYBuscar(
            calle: _calle.text,
            lat: _destino!.latitude,
            lng: _destino!.longitude,
            clienteNombre: _nombre.text,
            clienteTelefono: _telefono.text,
            indicaciones: _indicaciones.text,
            paga: _paga,
          );
      if (!mounted) return;
      await mostrarExito(
        context,
        titulo: '¡Rider pedido!',
        mensaje: 'Ya estamos buscando uno. Te avisamos cuando lo tome.',
        icono: Symbols.sports_motorsports,
      );
      if (mounted) context.go('/local/envios/$id');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final comercio = ref.watch(comercioActualProvider).value;
    final origen = comercio?.direccion;
    final local = origen != null && origen.tieneCoordenadas ? LatLng(origen.lat!, origen.lng!) : null;
    final c = _cotizacion;
    final movil = context.esMovil;

    final buscador = Material(
      color: MyColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MyRadius.lg),
        side: BorderSide(color: _foco.hasFocus ? MyColors.onSurface : MyColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _calle,
            focusNode: _foco,
            onChanged: _alEscribir,
            textInputAction: TextInputAction.search,
            textCapitalization: TextCapitalization.words,
            style: MyType.bodyLg,
            validator: (t) => (t ?? '').trim().isEmpty ? 'Escribí a dónde va' : null,
            decoration: InputDecoration(
              hintText: '¿A dónde va? Calle y número',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: MySpacing.md),
              prefixIcon: Icon(Symbols.search, color: MyColors.secondary),
              suffixIcon: _buscando
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : null,
            ),
          ),
          for (final l in _sugerencias) ...[
            Divider(height: 1, color: MyColors.outlineVariant),
            InkWell(
              onTap: () => _elegir(l),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: MySpacing.md, vertical: MySpacing.sm),
                child: Row(
                  children: [
                    Icon(Symbols.location_on, size: 20, color: MyColors.secondary),
                    const SizedBox(width: MySpacing.sm),
                    Expanded(child: Text(l.calle, style: MyType.labelLg)),
                    Text('Malargüe', style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final enElMapa = Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: _enElMapa,
        icon: Icon(_destino == null ? Symbols.add_location : Symbols.edit_location, size: 20),
        label: Text(_destino == null ? '¿No aparece? Marcalo en el mapa' : 'Acomodar el punto en el mapa'),
      ),
    );

    final mapa = local == null
        ? MyCard(
            color: MyColors.surfaceContainerLow,
            shadows: const [],
            child: Text(
              'Primero marcá la ubicación de tu local en "Mi local": el precio sale de la distancia desde ahí.',
              style: MyType.bodyMd.copyWith(color: MyColors.secondary),
            ),
          )
        : MyMapaVista(
            alto: movil ? 220 : 440,
            radio: MyRadius.card,
            marcadores: [
              MyMarcador(punto: local, icono: Symbols.storefront),
              if (_destino != null) MyMarcador(punto: _destino!, icono: Symbols.home, color: MyColors.dock),
            ],
          );

    final precio = MyCard(
      padding: const EdgeInsets.symmetric(horizontal: MySpacing.md, vertical: MySpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Te cuesta', style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                _cotizando
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
                      )
                    : Text(c == null ? '—' : Formato.pesos(c.total), style: MyType.priceHero),
              ],
            ),
          ),
          MyBadge(
            c == null ? 'Elegí el destino' : '${Formato.km(c.distanciaKm)} · ${c.minutosEstimados} min',
            tone: c == null ? MyBadgeTone.neutral : MyBadgeTone.dark,
            icon: c == null ? null : Symbols.route,
          ),
        ],
      ),
    );

    final recibe = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: MyCampo(controller: _nombre, label: 'Quién recibe', hint: 'Laura Gómez', icon: Symbols.person)),
        const SizedBox(width: MySpacing.sm),
        Expanded(
          child: MyCampo(
            controller: _telefono,
            label: 'Teléfono',
            hint: '260 4555-1290',
            icon: Symbols.call,
            keyboard: TextInputType.phone,
            // El rider lo llama si no encuentra la casa: un número cortado no
            // sirve de nada.
            validar: (t) => t.replaceAll(RegExp(r'\D'), '').length < 6 ? 'Revisá el número' : null,
          ),
        ),
      ],
    );

    final indicaciones = MyCampo(
      controller: _indicaciones,
      label: 'Indicaciones (opcional)',
      hint: 'Portón verde, tocar timbre',
      icon: Symbols.sticky_note_2,
      obligatorio: false,
    );

    // El selector abajo del rótulo y a lo ancho: los segmentos miden lo que el
    // más largo, y al lado del texto no entraban en 360 px.
    final pago = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Quién paga el envío', style: MyType.labelLg),
        const SizedBox(height: MySpacing.xs),
        SegmentedButton<QuienPaga>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: QuienPaga.cliente, label: Text('El cliente')),
            ButtonSegment(value: QuienPaga.comercio, label: Text('Lo pago yo')),
          ],
          selected: {_paga},
          onSelectionChanged: (s) => setState(() => _paga = s.first),
        ),
      ],
    );

    final boton = MyBotonAccion(
      label: c == null ? 'Elegí el destino' : 'Pedir rider · ${Formato.pesos(c.total)}',
      icon: Symbols.sports_motorsports,
      onPressed: c == null ? null : _confirmar,
    );

    const espacio = SizedBox(height: MySpacing.md);
    final campos = [buscador, enElMapa, if (movil) ...[mapa, espacio], precio, espacio, recibe, indicaciones, pago];

    return Form(
      key: _form,
      child: ConBarraDeGuardado(
        boton: boton,
        pagina: MyPagina(
          volver: () => context.canPop() ? context.pop() : context.go('/local'),
          rotulo: 'Cadetería',
          titulo: 'Pedir un rider',
          bajada: 'Para pedidos que te llegan por teléfono o WhatsApp',
          anchoMaximo: 1180,
          conDock: false,
          children: movil
              ? campos
              : [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [...campos, const SizedBox(height: MySpacing.lg), boton],
                        ),
                      ),
                      const SizedBox(width: MySpacing.xl),
                      Expanded(flex: 6, child: mapa),
                    ],
                  ),
                ],
        ),
      ),
    );
  }
}
