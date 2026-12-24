import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'comercios_page.dart';
import 'envios_page.dart';
import 'pedidos_page.dart';
import 'piezas.dart';
import 'preinscripciones.dart';
import 'repartidores_page.dart';
import 'solicitudes_rider.dart';

/// El inicio de la administración: tres números, **una sola lista con lo que
/// hay que resolver** y cómo viene el día.
///
/// Antes eran tres tarjetas de indicadores, un mapa grande, un cuadro de avisos
/// y una tabla de envíos: había que leer todo para saber si pasaba algo. Ahora,
/// si la lista está vacía, no hay nada que hacer.
///
/// Los reclamos no van en la lista: están en el botón de la cabecera, en todas
/// las pantallas, para que no interrumpan pero tampoco se pierdan.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resumen = ref.watch(resumenAdminProvider);
    // "Administracion MODO YA" es el nombre de la cuenta, no el de nadie.
    final nombre = ref.watch(sesionProvider).nombre.trim().split(' ').first;
    final conNombre = nombre.isNotEmpty && !nombre.toLowerCase().startsWith('admin');

    return MyPagina(
      rotulo: DateFormat("EEEE d 'de' MMMM", 'es_AR').format(DateTime.now()),
      titulo: conNombre ? 'Hola, $nombre' : '¡Hola!',
      anchoMaximo: 1200,
      enCabecera: _Ahora(datos: resumen.value),
      onRefresh: () async => refrescarResumenAdmin(ref),
      children: [
        // Sin esto el panel mostraba ceros y "nada para resolver" cuando una
        // consulta fallaba: la administración creía que no pasaba nada.
        MyAsync(
          valor: resumen,
          onReintentar: () => refrescarResumenAdmin(ref),
          datos: (datos) {
            const cosas = _ParaResolver();
            final dia = _ElDia(datos: datos);
            if (!context.esEscritorio) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [cosas, dia]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(flex: 5, child: cosas),
                const SizedBox(width: MySpacing.xxl),
                Expanded(flex: 4, child: dia),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Los tres números de ahora, en la cabecera. Cada uno lleva a lo suyo.
class _Ahora extends ConsumerWidget {
  const _Ahora({required this.datos});

  final ResumenAdmin? datos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = datos;
    final pedidos = ref.watch(todosLosPedidosProvider).value;
    final operativos = d?.comercios.where((c) => c.aprobacion.puedeOperar).toList();
    final riders = d?.riders.where((r) => r.aprobacion.puedeOperar).toList();
    // Los pedidos en curso más los mandados y riders sueltos que están en la
    // calle: los envíos de un pedido ya están contados en su pedido.
    final enCurso = pedidos == null || d == null
        ? null
        : pedidos.where((p) => !p.estado.esFinal && p.estado != EstadoPedido.pendientePago).length +
            d.enviosActivos.where((e) => e.pedidoId == null).length;

    Widget numero(String? valor, String? de, String que, String ruta) => Expanded(
          child: InkWell(
            onTap: () => context.go(ruta),
            borderRadius: BorderRadius.circular(MyRadius.lg),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: MySpacing.sm, horizontal: MySpacing.xxs),
              child: Column(
                children: [
                  FittedBox(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: valor ?? '—', style: MyType.headlineLg.copyWith(color: MyColors.onSurface)),
                        if (de != null)
                          TextSpan(text: ' de $de', style: MyType.labelLg.copyWith(color: MyColors.secondary)),
                      ]),
                    ),
                  ),
                  Text(que, textAlign: TextAlign.center, style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                ],
              ),
            ),
          ),
        );

    return Material(
      color: MyColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(MyRadius.card),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            numero(enCurso?.toString(), null, 'en curso', '/admin/pedidos'),
            numero(operativos?.where((c) => c.abierto).length.toString(), operativos?.length.toString(),
                'locales abiertos', '/admin/locales'),
            numero(riders?.where((r) => r.conectado).length.toString(), riders?.length.toString(),
                'riders conectados', '/admin/riders'),
          ],
        ),
      ),
    );
  }
}

/// Todo lo que espera a la administración, en una sola lista. Tocar una cosa
/// la abre ahí mismo; resuelta, desaparece.
class _ParaResolver extends ConsumerWidget {
  const _ParaResolver();

  /// Desde cuántos minutos sin respuesta del local se avisa. Con 15 se rechaza
  /// solo (0076): a los 5 todavía hay tiempo de llamarlo.
  static const _minutosParaAvisar = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ahora = DateTime.now();
    final comercios = ref.watch(todosLosComerciosProvider).value ?? const <Comercio>[];
    final riders = ref.watch(todosLosRepartidoresProvider).value ?? const <Repartidor>[];
    final envios = ref.watch(enviosActivosProvider).value ?? const <Envio>[];
    final estados = ref.watch(estadoDeLocalesProvider).value ?? const <String, EstadoDeLocal>{};
    final documentos = (ref.watch(documentacionProvider).value ?? const <DocumentoRider>[])
        .where((d) => d.estado == EstadoAprobacion.pendiente);

    final sinAceptar = (ref.watch(todosLosPedidosProvider).value ?? const <Pedido>[])
        .where((p) =>
            p.estado == EstadoPedido.pagado &&
            ahora.difference(p.pagadoEn ?? p.creadoEn).inMinutes >= _minutosParaAvisar)
        .toList();
    final buscando = envios.where((e) => e.estado == EstadoEnvio.buscandoRepartidor).length;
    final sinRiders = buscando > 0 && !riders.any((r) => r.conectado && !r.ocupado);

    final filas = <Widget>[
      for (final d in ref.watch(devolucionesTrabadasProvider).value ?? const <DevolucionTrabada>[])
        FilaPanel(
          icono: Symbols.undo,
          tono: MyBadgeTone.danger,
          titulo: 'Una devolución no salió',
          detalle: '${Formato.pesos(d.monto)} de ${d.cliente}',
          onTap: () => d.envioId != null
              ? mostrarFichaEnvio(context, d.envioId!)
              : mostrarFichaPedido(context, d.pedidoId!),
        ),
      for (final p in ref.watch(preinscripcionesProvider).value ?? const <Preinscripcion>[])
        if (p.estado == EstadoPreinscripcion.pendiente)
          FilaPanel(
            icono: p.tipo == TipoPreinscripcion.local ? Symbols.add_business : Symbols.person_add,
            titulo: '${p.nombre} quiere sumarse',
            detalle: 'Se anotó en la web ${Formato.haceCuanto(p.creadoEn)}',
            onTap: () => mostrarPreinscripcion(context, p),
          ),
      for (final s in ref.watch(solicitudesRiderProvider).value ?? const <SolicitudRider>[])
        if (s.estado == EstadoSolicitudRider.pendiente)
          FilaPanel(
            icono: Symbols.person_add,
            titulo: '${s.comercioNombre ?? 'Un local'} pide sumar a ${s.nombre}',
            detalle: 'Rider propio, ${s.vehiculo.label.toLowerCase()}',
            onTap: () => mostrarSolicitudes(context),
          ),
      for (final c in comercios)
        if (c.aprobacion == EstadoAprobacion.pendiente)
          FilaPanel(
            icono: Symbols.storefront,
            titulo: '${c.nombre} espera que lo apruebes',
            detalle: 'Mirá sus datos y decidí si puede vender',
            onTap: () => mostrarFichaLocal(context, c.id),
          ),
      for (final r in riders)
        if (r.aprobacion == EstadoAprobacion.pendiente)
          FilaPanel(
            icono: Symbols.sports_motorsports,
            titulo: '${r.nombre} espera que lo apruebes',
            detalle: 'Mirá sus papeles y decidí si puede repartir',
            onTap: () => mostrarFichaRider(context, r.id),
          ),
      for (final r in riders)
        if (documentos.where((d) => d.repartidorId == r.id).length case final n when n > 0)
          FilaPanel(
            icono: Symbols.badge,
            titulo: 'Revisar los papeles de ${r.nombre}',
            detalle: n == 1 ? '1 documento' : '$n documentos',
            onTap: () => mostrarFichaRider(context, r.id),
          ),
      for (final a in ref.watch(abandonosProvider(null)).value ?? const <AbandonoDeEnvio>[])
        if (!a.yaCobrado && ahora.difference(a.cuando).inDays < 3)
          FilaPanel(
            icono: Symbols.person_off,
            titulo: '${a.rider} se bajó de un envío',
            detalle: a.motivo ?? 'No dijo por qué',
            onTap: () => mostrarFichaRider(context, a.repartidorId),
          ),
      for (final c in comercios)
        if (c.aprobacion.puedeOperar)
          if (loQueLeFalta(c, estados[c.id]) case final falta when falta.isNotEmpty)
            FilaPanel(
              icono: Symbols.storefront,
              titulo: '${c.nombre} todavía no puede vender',
              detalle: 'Le falta: ${falta.join(', ').toLowerCase()}',
              onTap: () => mostrarFichaLocal(context, c.id),
            ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in sinAceptar) ...[
          _SinAceptar(pedido: p, telefono: comercios.where((c) => c.id == p.comercioId).firstOrNull?.telefono),
          const SizedBox(height: MySpacing.sm),
        ],
        if (sinRiders) ...[
          CartelUrgente(
            icono: Symbols.sports_motorsports,
            titulo: buscando == 1 ? 'Un envío busca rider' : '$buscando envíos buscan rider',
            detalle: 'No hay ninguno libre. Conviene avisarle a alguno que se conecte.',
            botones: [MyBoton(label: 'Ver riders', icon: Symbols.group, onPressed: () => context.go('/admin/riders'))],
          ),
          const SizedBox(height: MySpacing.sm),
        ],
        if (filas.isEmpty && sinAceptar.isEmpty && !sinRiders)
          const TodoBien('No hay nada para resolver.')
        else if (filas.isNotEmpty) ...[
          TituloPanel('Para resolver', cuantos: filas.length, arriba: sinAceptar.isEmpty && !sinRiders ? 0 : MySpacing.md),
          ListaPanel(dosColumnas: false, children: filas),
        ],
      ],
    );
  }
}

/// El local que no contesta, con lo que queda y el teléfono a mano.
class _SinAceptar extends StatelessWidget {
  const _SinAceptar({required this.pedido, required this.telefono});

  final Pedido pedido;
  final String? telefono;

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    final quedan = p.respondeAntesDe!.difference(DateTime.now()).inMinutes.clamp(0, 60);
    return CartelUrgente(
      icono: Symbols.timer,
      titulo: '${p.comercioNombre} no acepta un pedido',
      detalle: quedan == 0
          ? 'Se está por cancelar solo.'
          : 'Le ${quedan == 1 ? 'queda 1 minuto' : 'quedan $quedan minutos'}. Después se cancela solo.',
      botones: [
        if ((telefono ?? '').isNotEmpty)
          MyBoton(label: 'Llamar', icon: Symbols.call, onPressed: () => llamar(context, telefono!)),
        MyBoton(
          label: 'Ver pedido',
          tipo: MyBotonTipo.secundario,
          onPressed: () => mostrarFichaPedido(context, p.id),
        ),
      ],
    );
  }
}

/// Cómo viene el día y quién anda en la calle.
class _ElDia extends ConsumerWidget {
  const _ElDia({required this.datos});

  final ResumenAdmin datos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = ref.watch(hoyEnPlataProvider).value;
    final conectados = datos.riders.where((r) => r.conectado && (r.ubicacion?.tieneCoordenadas ?? false)).toList();
    final secundario = MyType.bodySm.copyWith(color: MyColors.secondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloPanel('Hoy', arriba: context.esEscritorio ? 0 : MySpacing.xl),
        MyCard(
          padding: const EdgeInsets.all(MySpacing.md),
          onTap: () => context.go('/admin/liquidaciones'),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(hoy == null ? '—' : Formato.pesos(hoy.vendido), style: MyType.headlineLg),
                    Text(
                      hoy == null
                          ? 'vendido'
                          : hoy.pedidos == 1
                              ? 'vendido en 1 pedido'
                              : 'vendido en ${hoy.pedidos} pedidos',
                      style: secundario,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(hoy == null ? '—' : Formato.pesos(hoy.paraModoYa), style: MyType.headlineSm),
                  Text('para MODO YA', style: secundario),
                ],
              ),
            ],
          ),
        ),
        const TituloPanel('En la calle ahora'),
        if (conectados.isEmpty && datos.enviosActivos.isEmpty)
          Text('Nadie, por ahora.', style: MyType.bodyMd.copyWith(color: MyColors.secondary))
        else
          MyMapaVista(
            alto: context.esMovil ? 220 : 300,
            radio: MyRadius.card,
            interactivo: true,
            marcadores: [
              for (final r in conectados)
                MyMarcador(
                  punto: LatLng(r.ubicacion!.lat!, r.ubicacion!.lng!),
                  icono: Symbols.sports_motorsports,
                  color: r.ocupado ? MyColors.primary : MyColors.success,
                  etiqueta: r.nombre.split(' ').first,
                ),
              for (final e in datos.enviosActivos)
                if (e.destino.tieneCoordenadas)
                  MyMarcador(
                    punto: LatLng(e.destino.lat!, e.destino.lng!),
                    icono: Symbols.home,
                    color: MyColors.dock,
                  ),
            ],
          ),
      ],
    );
  }
}
