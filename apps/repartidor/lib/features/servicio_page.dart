import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ubicacion.dart';

/// Servicio en curso (B4 a B7): ir al local, retirar, llevar y confirmar con
/// el codigo que dicta el cliente.
class ServicioEnCursoPage extends ConsumerWidget {
  const ServicioEnCursoPage({super.key, required this.envioId});

  final String envioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final envio = ref.watch(envioProvider(envioId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Symbols.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Servicio'),
      ),
      body: MyAsync(
        valor: envio,
        datos: (e) => e == null
            ? const MyEmptyState(title: 'Servicio no encontrado', message: 'Puede que lo hayan cancelado.')
            : _Contenido(envio: e),
      ),
    );
  }
}

class _Contenido extends ConsumerWidget {
  const _Contenido({required this.envio});

  final Envio envio;

  ({String label, IconData icon, EstadoEnvio siguiente})? get _accion => switch (envio.estado) {
        EstadoEnvio.asignado when envio.esMandado =>
          (label: 'Llegué al retiro', icon: Symbols.pin_drop, siguiente: EstadoEnvio.enLocal),
        EstadoEnvio.asignado => (label: 'Llegué al local', icon: Symbols.storefront, siguiente: EstadoEnvio.enLocal),
        EstadoEnvio.enLocal when envio.esMandado =>
          (label: 'Ya lo retiré', icon: Symbols.package_2, siguiente: EstadoEnvio.retirado),
        EstadoEnvio.enLocal => (label: 'Retiré el pedido', icon: Symbols.package_2, siguiente: EstadoEnvio.retirado),
        EstadoEnvio.retirado => (label: 'Salgo para el cliente', icon: Symbols.navigation, siguiente: EstadoEnvio.enCamino),
        _ => null,
      };

  Future<void> _confirmarEntrega(BuildContext context, WidgetRef ref) async {
    final codigo = await mostrarDialogoAnimado<String>(context, builder: (_) => const _DialogoCodigo());
    if (codigo == null) return;
    try {
      await ref.read(enviosRepositoryProvider).confirmarEntrega(envio.id, codigo);
      if (context.mounted) {
        await mostrarExito(context, titulo: '¡Entregado!', mensaje: 'Buen trabajo. Ya podés tomar el próximo.');
      }
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  Future<void> _llamar(BuildContext context, String telefono) async {
    final numero = telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    final ok = await launchUrl(Uri(scheme: 'tel', path: numero));
    if (!ok && context.mounted) mostrarError(context, 'No pudimos abrir el teléfono. Copiá el número.');
  }

  /// La base solo deja bajarse antes de retirar: con el pedido encima ya no es
  /// un problema de asignación y lo resuelve una persona (0061).
  bool get _puedeBajarse =>
      envio.estado == EstadoEnvio.asignado || envio.estado == EstadoEnvio.enLocal;

  Future<void> _bajarse(BuildContext context, WidgetRef ref) async {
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
    try {
      await ref.read(enviosRepositoryProvider).abandonar(envio.id, motivo);
      if (!context.mounted) return;
      await mostrarExito(
        context,
        titulo: 'Te bajaste del envío',
        mensaje: 'Ya salió a buscar otro rider.',
        icono: Symbols.person_off,
      );
      if (context.mounted) context.go('/');
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (envio.estado == EstadoEnvio.entregado) return _Finalizado(envio: envio);
    if (envio.estado == EstadoEnvio.cancelado) {
      return MyEmptyState(
        icon: Symbols.cancel,
        title: 'Servicio cancelado',
        message: envio.motivoCancelacion ?? 'El envío se canceló.',
        action: FilledButton(onPressed: () => context.go('/'), child: const Text('Volver al inicio')),
      );
    }

    final accion = _accion;
    // Los datos del cliente recien cuando el pedido esta en la mano: antes no
    // hacen falta.
    // En un mandado no hay local que lo atienda: si no encuentra qué retirar,
    // al único que puede llamar es al cliente.
    final mostrarCliente = envio.esMandado || envio.estado.index >= EstadoEnvio.retirado.index;
    final vaAlLocal = envio.estado.index < EstadoEnvio.retirado.index;
    final o = envio.origen;
    final d = envio.destino;
    final otros = (ref.watch(enviosEnCursoProvider).value ?? const <Envio>[])
        .where((e) => e.id != envio.id)
        .toList();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(MySpacing.screenEdge),
            children: [
              MyHeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        MyBadge(envio.codigo, tone: MyBadgeTone.dark),
                        const Spacer(),
                        Text(Formato.pesos(envio.cotizacion.gananciaRepartidor),
                            style: MyType.headlineMd.copyWith(color: MyColors.inverseOnSurface)),
                      ],
                    ),
                    const SizedBox(height: MySpacing.md),
                    _Pasos(estado: envio.estado, esMandado: envio.esMandado),
                    const SizedBox(height: MySpacing.md),
                    Text(
                      vaAlLocal
                          ? 'Andá a ${envio.esMandado ? o.calle : envio.comercioNombre}'
                          : 'Llevalo a ${d.calle}',
                      style: MyType.headlineLg.copyWith(color: MyColors.inverseOnSurface),
                    ),
                    Text(
                      switch (envio.estado) {
                        EstadoEnvio.asignado when envio.esMandado =>
                          'Retirá: ${o.referencia ?? 'lo que te indique el cliente'}.',
                        EstadoEnvio.asignado => 'Retira el pedido en ${o.calle}.',
                        EstadoEnvio.enLocal when envio.esMandado =>
                          'Retirá: ${o.referencia ?? 'lo que te indique el cliente'}.',
                        EstadoEnvio.enLocal when envio.esperaALaCocina =>
                          'Lo están terminando. Te avisamos apenas el local lo marque listo.',
                        EstadoEnvio.enLocal => 'Avisale al local que llegaste y retirá el pedido.',
                        EstadoEnvio.retirado => 'Tenés el pedido. Salí para el domicilio.',
                        EstadoEnvio.enCamino => 'Al llegar, pedile el código de 4 números al cliente.',
                        _ => '',
                      },
                      style: MyType.bodyLg.copyWith(color: MyColors.inverseOnSurface.withValues(alpha: 0.72)),
                    ),
                  ],
                ),
              ),
              // Lleva dos pedidos del mismo local (0056): que no se olvide del otro.
              for (final otro in otros) ...[
                const SizedBox(height: MySpacing.sm),
                MyCard(
                  onTap: () => context.pushReplacement('/servicio/${otro.id}'),
                  color: MyColors.primaryFixed,
                  child: Row(
                    children: [
                      Icon(Symbols.package_2, color: MyColors.onPrimaryFixed, fill: 1),
                      const SizedBox(width: MySpacing.sm),
                      Expanded(
                        child: Text(
                          otro.estado.index < EstadoEnvio.retirado.index && vaAlLocal
                              ? 'También retirás ${otro.codigo} en este local (para ${otro.destino.calle}).'
                              : 'También llevás ${otro.codigo} a ${otro.destino.calle}.',
                          style: MyType.labelLg.copyWith(color: MyColors.onPrimaryFixed),
                        ),
                      ),
                      Icon(Symbols.chevron_right, color: MyColors.onPrimaryFixed),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: MySpacing.md),
              _MapaDelServicio(envio: envio, vaAlRetiro: vaAlLocal),
              const SizedBox(height: MySpacing.md),
              MyRouteTimeline(
                background: MyColors.surfaceContainerLowest,
                stops: [
                  MyRouteStop(
                    overline: 'Retiro',
                    title: envio.nombreRetiro,
                    subtitle: [o.calle, if (o.referencia != null) o.referencia!].join(' - '),
                    icon: Symbols.restaurant,
                  ),
                  MyRouteStop(
                    overline: 'Entrega',
                    title: d.calle,
                    subtitle: d.referencia,
                    icon: Symbols.home,
                    iconBackground: MyColors.dock,
                  ),
                ],
              ),
              if (mostrarCliente) ...[
                const SizedBox(height: MySpacing.md),
                MyCard(
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(color: MyColors.secondaryContainer, shape: BoxShape.circle),
                        child: Icon(Symbols.person, color: MyColors.onSurface, fill: 1),
                      ),
                      const SizedBox(width: MySpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const MyOverline('Cliente'),
                            Text(envio.cliente.nombre, style: MyType.headlineSm, maxLines: 2, overflow: TextOverflow.ellipsis),
                            SelectableText(envio.cliente.telefono, style: MyType.bodyMd),
                            if (envio.cliente.indicaciones != null)
                              Text(envio.cliente.indicaciones!, style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copiar teléfono',
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: envio.cliente.telefono));
                          if (context.mounted) mostrarAviso(context, 'Teléfono copiado');
                        },
                        icon: Icon(Symbols.content_copy, color: MyColors.onSurface),
                      ),
                      // Llamar de un toque: en la puerta, con el casco puesto,
                      // copiar el número y pegarlo en el teléfono es demasiado.
                      IconButton.filled(
                        tooltip: 'Llamar',
                        onPressed: () => _llamar(context, envio.cliente.telefono),
                        style: IconButton.styleFrom(
                          backgroundColor: MyColors.primary,
                          foregroundColor: MyColors.onPrimary,
                        ),
                        icon: const Icon(Symbols.call, fill: 1),
                      ),
                    ],
                  ),
                ),
              ],
              // Efectivo o posnet: el rider cobra en la puerta. Bien visible
              // para que no se le pase al entregar.
              if (envio.hayQueCobrar) ...[
                const SizedBox(height: MySpacing.md),
                Container(
                  padding: const EdgeInsets.all(MySpacing.md),
                  decoration: BoxDecoration(
                    color: MyColors.primaryFixed,
                    borderRadius: BorderRadius.circular(MyRadius.card),
                    border: Border.all(color: MyColors.primary, width: 2),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        envio.cobroMetodo == MetodoPago.tarjeta ? Symbols.credit_card : Symbols.payments,
                        color: MyColors.onPrimaryFixed,
                        size: 28,
                      ),
                      const SizedBox(width: MySpacing.sm),
                      Expanded(
                        child: Text(envio.textoCobro, style: MyType.headlineSm.copyWith(color: MyColors.onPrimaryFixed)),
                      ),
                    ],
                  ),
                ),
              ],
              if (envio.quienPaga == QuienPaga.cliente && envio.pedidoId == null) ...[
                const SizedBox(height: MySpacing.sm),
                Text(
                  'El envío lo paga el cliente.',
                  style: MyType.bodySm.copyWith(color: MyColors.secondary),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(MySpacing.screenEdge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (envio.estado == EstadoEnvio.enCamino)
                  MyBotonAccion(
                    label: 'Confirmar entrega',
                    icon: Symbols.verified,
                    onPressed: () => _confirmarEntrega(context, ref),
                  )
                // Llegó antes de que la cocina termine: la base no lo deja
                // retirar (0084), así que el botón espera en vez de dar error.
                else if (envio.estado == EstadoEnvio.enLocal && envio.esperaALaCocina)
                  const MyBotonAccion(
                    label: 'Esperando que lo marquen listo',
                    icon: Symbols.skillet,
                    onPressed: null,
                  )
                else if (accion != null)
                  MyBotonAccion(
                    label: accion.label,
                    icon: accion.icon,
                    onPressed: () async {
                      try {
                        await ref.read(enviosRepositoryProvider).avanzar(envio.id, accion.siguiente);
                      } catch (e) {
                        if (context.mounted) mostrarError(context, e);
                      }
                    },
                  ),
                // Sin esto el envío se quedaba con el rider para siempre: la
                // base tiene `abandonar_envio` desde 0061 y no había botón.
                if (_puedeBajarse)
                  TextButton.icon(
                    onPressed: () => _bajarse(context, ref),
                    icon: const Icon(Symbols.person_off, size: 20),
                    label: const Text('No puedo seguir con este envío'),
                    style: TextButton.styleFrom(foregroundColor: MyColors.error),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Mapa del servicio en curso: dónde está el rider, dónde retira y dónde
/// entrega, con el destino del momento marcado, y el botón para abrir la ruta
/// en Google Maps.
class _MapaDelServicio extends ConsumerWidget {
  const _MapaDelServicio({required this.envio, required this.vaAlRetiro});

  final Envio envio;
  final bool vaAlRetiro;

  /// Abre la ruta hasta [destino]. Sin coordenadas, busca la dirección.
  Future<void> _comoLlegar(BuildContext context, Direccion destino) async {
    final adonde = destino.tieneCoordenadas ? '${destino.lat},${destino.lng}' : '${destino.calle}, Malargüe, Mendoza';
    final url = Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': adonde, 'travelmode': 'driving'});
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) mostrarError(context, 'No pudimos abrir el mapa.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = envio.origen;
    final d = envio.destino;
    final yo = ref.watch(ubicacionRiderProvider);
    final destino = vaAlRetiro ? o : d;

    final marcadores = [
      if (yo is LecturaOk)
        MyMarcador(punto: LatLng(yo.lat, yo.lng), icono: Symbols.two_wheeler, color: MyColors.onSurface, etiqueta: 'Vos'),
      if (o.tieneCoordenadas)
        MyMarcador(
          punto: LatLng(o.lat!, o.lng!),
          icono: envio.esMandado ? Symbols.pin_drop : Symbols.storefront,
          etiqueta: vaAlRetiro ? 'Retirá acá' : 'Retiro',
        ),
      if (d.tieneCoordenadas)
        MyMarcador(
          punto: LatLng(d.lat!, d.lng!),
          icono: Symbols.home,
          color: MyColors.dock,
          etiqueta: vaAlRetiro ? 'Entrega' : 'Entregá acá',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (o.tieneCoordenadas || d.tieneCoordenadas) ...[
          MyMapaVista(alto: 260, interactivo: true, marcadores: marcadores),
          const SizedBox(height: MySpacing.sm),
        ],
        OutlinedButton.icon(
          onPressed: () => _comoLlegar(context, destino),
          icon: const Icon(Symbols.directions, size: 22),
          label: Text(vaAlRetiro
              ? 'Cómo llegar a ${envio.esMandado ? 'retirar' : envio.comercioNombre}'
              : 'Cómo llegar a la entrega'),
        ),
      ],
    );
  }
}

class _DialogoCodigo extends StatefulWidget {
  const _DialogoCodigo();

  @override
  State<_DialogoCodigo> createState() => _DialogoCodigoState();
}

class _DialogoCodigoState extends State<_DialogoCodigo> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _completo => _c.text.length == 4;

  void _confirmar() {
    if (_completo) Navigator.pop(context, _c.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Código de entrega'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Pedile al cliente los 4 números que ve en su pedido.', style: MyType.bodyMd),
          const SizedBox(height: MySpacing.md),
          TextField(
            controller: _c,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: MyType.displayLg.copyWith(letterSpacing: 8),
            decoration: const InputDecoration(counterText: ''),
            // Sin esto el boton no se enteraba de lo que se va tecleando: se
            // veia habilitado siempre y con menos de 4 digitos no hacia nada.
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _confirmar(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver')),
        FilledButton(
          onPressed: _completo ? _confirmar : null,
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}

class _Finalizado extends StatelessWidget {
  const _Finalizado({required this.envio});

  final Envio envio;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(MySpacing.screenEdge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Symbols.check_circle, size: 72, color: MyColors.success, fill: 1),
              const SizedBox(height: MySpacing.md),
              Text('Entregado', style: MyType.displayLg, textAlign: TextAlign.center),
              Text('Buen trabajo. La ganancia ya quedó registrada.',
                  style: MyType.bodyLg.copyWith(color: MyColors.secondary), textAlign: TextAlign.center),
              const SizedBox(height: MySpacing.lg),
              MyHeroCard(
                child: Column(
                  children: [
                    MyOverline('Ganaste', color: MyColors.inverseOnSurface.withValues(alpha: 0.72)),
                    Text(Formato.pesos(envio.cotizacion.gananciaRepartidor),
                        style: MyType.displayLg.copyWith(color: MyColors.inverseOnSurface)),
                  ],
                ),
              ),
              const SizedBox(height: MySpacing.xl),
              FilledButton(onPressed: () => context.go('/'), child: const Text('Volver al inicio')),
            ],
          ),
        ),
      ),
    );
  }
}

/// En qué paso del servicio está: cuatro rayitas y el nombre del paso.
///
/// Dice cuánto le falta sin tener que leer el texto largo de abajo; con dos
/// envíos encima, ayuda a no confundir en cuál va.
class _Pasos extends StatelessWidget {
  const _Pasos({required this.estado, required this.esMandado});

  final EstadoEnvio estado;
  final bool esMandado;

  @override
  Widget build(BuildContext context) {
    final pasos = [
      (EstadoEnvio.asignado, esMandado ? 'Ir al retiro' : 'Ir al local'),
      (EstadoEnvio.enLocal, 'Retirar'),
      (EstadoEnvio.retirado, 'Salir'),
      (EstadoEnvio.enCamino, 'Entregar'),
    ];
    final actual = pasos.indexWhere((p) => p.$1 == estado).clamp(0, pasos.length - 1);
    final apagado = MyColors.inverseOnSurface.withValues(alpha: 0.22);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < pasos.length; i++) ...[
              if (i > 0) const SizedBox(width: MySpacing.xxs),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= actual ? MyColors.primary : apagado,
                    borderRadius: BorderRadius.circular(MyRadius.full),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: MySpacing.xs),
        Text(
          'Paso ${actual + 1} de ${pasos.length} · ${pasos[actual].$2}',
          style: MyType.labelMd.copyWith(color: MyColors.primary),
        ),
      ],
    );
  }
}
