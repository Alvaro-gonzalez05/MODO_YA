import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'devolver.dart';
import 'envios_page.dart';
import 'piezas.dart';

/// Todo lo que se pidió, en una sola lista: los pedidos de la app, los mandados
/// de los clientes y los riders que piden los locales por teléfono.
///
/// Eran dos secciones, Pedidos y Envíos, y el que llamaba preguntando "¿por
/// dónde viene lo mío?" no sabía decir cuál de las dos cosas había pedido. El
/// envío de un pedido no se repite: está adentro de su pedido.
///
/// También están los que ya terminaron. Un envío entregado antes no se podía
/// volver a ver en ningún lado.
class AdminPedidosPage extends ConsumerStatefulWidget {
  const AdminPedidosPage({super.key});

  /// Ancho de contenido desde el que entra la tabla.
  static const anchoTabla = 760.0;

  @override
  ConsumerState<AdminPedidosPage> createState() => _AdminPedidosPageState();
}

enum _Vista {
  enCurso('En curso'),
  entregados('Entregados'),
  cancelados('Cancelados'),
  sinPagar('Sin pagar');

  const _Vista(this.label);
  final String label;
}

/// Un pedido o un envío suelto, con lo que hace falta para la lista.
class _Item {
  _Item.pedido(Pedido p)
      : id = p.id,
        codigo = p.codigo,
        quien = p.comercioNombre,
        para = p.clienteNombre ?? 'Cliente',
        total = p.total,
        cuando = p.creadoEn,
        busqueda = '${p.codigo} ${p.comercioNombre} ${p.clienteNombre ?? ''} ${p.clienteTelefono ?? ''}',
        vista = switch (p.estado) {
          EstadoPedido.pendientePago || EstadoPedido.carrito => _Vista.sinPagar,
          EstadoPedido.entregado => _Vista.entregados,
          EstadoPedido.rechazado || EstadoPedido.cancelado => _Vista.cancelados,
          _ => _Vista.enCurso,
        },
        estado = switch (p.estado) {
          EstadoPedido.pagado => (Symbols.timer, 'Espera al local', MyBadgeTone.danger),
          EstadoPedido.aceptado || EstadoPedido.enPreparacion => (Symbols.skillet, 'En cocina', MyBadgeTone.ember),
          EstadoPedido.listo || EstadoPedido.enCamino => (Symbols.near_me, 'En la calle', MyBadgeTone.ember),
          EstadoPedido.entregado => (Symbols.check, 'Entregado', MyBadgeTone.success),
          EstadoPedido.rechazado => (Symbols.close, 'Lo rechazó el local', MyBadgeTone.neutral),
          EstadoPedido.cancelado => (Symbols.close, 'Cancelado', MyBadgeTone.neutral),
          _ => (Symbols.credit_card, 'Sin pagar', MyBadgeTone.neutral),
        },
        esPedido = true;

  _Item.envio(Envio e)
      : id = e.id,
        codigo = e.codigo,
        quien = e.nombreRetiro,
        para = e.cliente.nombre.isEmpty ? e.destino.calle : e.cliente.nombre,
        total = e.total,
        cuando = e.creadoEn,
        busqueda = '${e.codigo} ${e.nombreRetiro} ${e.cliente.nombre} ${e.cliente.telefono} '
            '${e.repartidorNombre ?? ''} ${e.destino.calle}',
        vista = switch (e.estado) {
          EstadoEnvio.entregado => _Vista.entregados,
          EstadoEnvio.cancelado || EstadoEnvio.sinRepartidor => _Vista.cancelados,
          _ => _Vista.enCurso,
        },
        estado = switch (e.estado) {
          EstadoEnvio.buscandoRepartidor => (Symbols.search, 'Busca rider', MyBadgeTone.danger),
          EstadoEnvio.entregado => (Symbols.check, 'Entregado', MyBadgeTone.success),
          EstadoEnvio.cancelado => (Symbols.close, 'Cancelado', MyBadgeTone.neutral),
          EstadoEnvio.sinRepartidor => (Symbols.person_off, 'Sin rider', MyBadgeTone.neutral),
          EstadoEnvio.cotizado || EstadoEnvio.borrador => (Symbols.schedule, 'Sin confirmar', MyBadgeTone.neutral),
          _ => (Symbols.near_me, 'En la calle', MyBadgeTone.ember),
        },
        esPedido = false;

  final String id;
  final String codigo;
  final String quien;
  final String para;
  final int total;
  final DateTime cuando;
  final String busqueda;
  final _Vista vista;
  final (IconData, String, MyBadgeTone) estado;
  final bool esPedido;

  void abrir(BuildContext context) =>
      esPedido ? mostrarFichaPedido(context, id) : mostrarFichaEnvio(context, id);

  /// "20:41" si es de hoy, y si no con la fecha adelante.
  String get hora {
    final hoy = DateTime.now();
    final d = cuando;
    return d.year == hoy.year && d.month == hoy.month && d.day == hoy.day
        ? Formato.hora(d)
        : Formato.fechaCorta(d);
  }
}

class _AdminPedidosPageState extends ConsumerState<AdminPedidosPage> {
  var _vista = _Vista.enCurso;
  var _busqueda = '';

  static String _limpio(String t) => t
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  @override
  Widget build(BuildContext context) {
    final pedidos = ref.watch(todosLosPedidosProvider);
    final envios = ref.watch(todosLosEnviosProvider);

    return MyPagina(
      rotulo: 'En vivo',
      titulo: 'Pedidos',
      anchoMaximo: 1200,
      onRefresh: () async {
        ref.invalidate(todosLosPedidosProvider);
        ref.invalidate(todosLosEnviosProvider);
      },
      children: [
        MyAsync(
          valor: pedidos,
          onReintentar: () => ref.invalidate(todosLosPedidosProvider),
          datos: (lista) => MyAsync(
            valor: envios,
            onReintentar: () => ref.invalidate(todosLosEnviosProvider),
            datos: (sueltos) => _lista([
              for (final p in lista) _Item.pedido(p),
              for (final e in sueltos)
                if (e.pedidoId == null) _Item.envio(e),
            ]..sort((a, b) => b.cuando.compareTo(a.cuando))),
          ),
        ),
      ],
    );
  }

  Widget _lista(List<_Item> todos) {
    final q = _limpio(_busqueda.trim());
    final buscados = q.isEmpty ? todos : todos.where((i) => _limpio(i.busqueda).contains(q)).toList();
    // Buscando no se filtra: el que busca un código no tiene por qué saber si
    // ya se entregó.
    final visibles = q.isEmpty ? buscados.where((i) => i.vista == _vista).toList() : buscados;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MyBuscador(
          hint: 'Código, cliente, teléfono o local',
          onChanged: (v) => setState(() => _busqueda = v),
        ),
        const SizedBox(height: MySpacing.sm),
        if (q.isEmpty)
          MyFiltros<_Vista>(
            seleccionado: _vista,
            onChanged: (v) => setState(() => _vista = v),
            opciones: [for (final v in _Vista.values) (v, v.label, todos.where((i) => i.vista == v).length)],
          )
        else
          Text(
            visibles.length == 1 ? '1 resultado' : '${visibles.length} resultados',
            style: MyType.bodySm.copyWith(color: MyColors.secondary),
          ),
        const SizedBox(height: MySpacing.sm),
        if (visibles.isEmpty)
          MyEmptyState(
            icon: q.isEmpty ? Symbols.receipt_long : Symbols.search_off,
            title: q.isEmpty ? 'No hay ninguno acá' : 'Ninguno coincide',
            message: q.isEmpty
                ? 'Se actualiza solo cuando entra uno.'
                : 'Probá con el código, que el cliente ve en su pedido, o con su teléfono.',
          )
        else
          // Por el ancho que queda y no por el de la ventana.
          LayoutBuilder(
            builder: (context, c) {
              final tabla = c.maxWidth >= AdminPedidosPage.anchoTabla;
              return Column(
                children: [
                  if (tabla) const _Encabezado(),
                  for (final (i, item) in visibles.indexed) ...[
                    if (i > 0 || tabla) Divider(height: 1, color: MyColors.outlineVariant),
                    if (tabla)
                      _Renglon(item: item)
                    else
                      FilaPanel(
                        icono: item.estado.$1,
                        tono: item.estado.$3,
                        titulo: item.quien,
                        detalle: '${item.hora} · ${item.para}',
                        derecha: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(Formato.pesos(item.total), style: MyType.labelLg),
                            Text(item.estado.$2, style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                          ],
                        ),
                        onTap: () => item.abrir(context),
                      ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }
}

const _anchos = (caja: 56.0, hora: 86.0, total: 110.0, estado: 190.0);

class _Encabezado extends StatelessWidget {
  const _Encabezado();

  @override
  Widget build(BuildContext context) {
    final e = MyType.labelSm.copyWith(color: MyColors.secondary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MySpacing.xs),
      child: Row(
        children: [
          SizedBox(width: _anchos.caja),
          Expanded(flex: 4, child: Text('LOCAL', style: e)),
          SizedBox(width: _anchos.hora, child: Text('HORA', style: e)),
          Expanded(flex: 3, child: Text('PARA', style: e)),
          SizedBox(width: _anchos.total, child: Text('TOTAL', style: e, textAlign: TextAlign.right)),
          const SizedBox(width: MySpacing.lg),
          SizedBox(width: _anchos.estado, child: Text('ESTADO', style: e)),
        ],
      ),
    );
  }
}

class _Renglon extends StatelessWidget {
  const _Renglon({required this.item});

  final _Item item;

  @override
  Widget build(BuildContext context) {
    final (icono, label, tono) = item.estado;
    final secundario = MyType.bodyMd.copyWith(color: MyColors.secondary);
    return InkWell(
      onTap: () => item.abrir(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MySpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: _anchos.caja,
              child: Align(
                alignment: Alignment.centerLeft,
                child: MyIconoCaja(item.esPedido ? Symbols.receipt_long : Symbols.sports_motorsports, tamano: 40),
              ),
            ),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.quien, style: MyType.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(item.codigo, style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                ],
              ),
            ),
            SizedBox(width: _anchos.hora, child: Text(item.hora, style: secundario)),
            Expanded(flex: 3, child: Text(item.para, style: secundario, maxLines: 1, overflow: TextOverflow.ellipsis)),
            SizedBox(
              width: _anchos.total,
              child: Text(Formato.pesos(item.total), style: MyType.labelLg, textAlign: TextAlign.right),
            ),
            const SizedBox(width: MySpacing.lg),
            SizedBox(
              width: _anchos.estado,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(fit: BoxFit.scaleDown, child: MyBadge(label, tone: tono, icon: icono)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La ficha de un pedido encima de lo que se esté mirando. Pública porque la
/// abren el inicio y los reclamos.
Future<void> mostrarFichaPedido(BuildContext context, String pedidoId) => mostrarHojaLateral(
      context,
      titulo: 'Pedido',
      builder: (_) => FichaPedido(pedidoId: pedidoId),
    );

/// Un pedido para la administración: por dónde va, a quién llamar, la plata y
/// lo que se puede hacer.
class FichaPedido extends ConsumerWidget {
  const FichaPedido({super.key, required this.pedidoId});

  final String pedidoId;

  Future<void> _cancelar(BuildContext context, WidgetRef ref, Pedido p, bool cobrado) async {
    final motivo = await pedirTexto(
      context,
      titulo: 'Cancelar ${p.codigo}',
      label: 'Motivo (lo ven el cliente y el local)',
      aceptar: 'Cancelar pedido',
      ayuda: cobrado
          ? 'Al cliente se le devuelve todo lo que pagó. Al local no se le cobra penalidad.'
          : 'Todavía no se cobró: no hay nada que devolver.',
    );
    if (motivo == null) return;
    try {
      await ref.read(pedidosRepositoryProvider).cancelar(p.id, motivo);
      if (context.mounted) mostrarAviso(context, 'Pedido ${p.codigo} cancelado');
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // De la lista si está, y si es viejo se busca: un reclamo puede ser de hace
    // tres semanas.
    final lista = ref.watch(todosLosPedidosProvider);
    if (lista.isLoading && !lista.hasValue) return const MyCargando();
    final deLaLista = lista.value?.where((x) => x.id == pedidoId).firstOrNull;
    if (deLaLista != null) return _Ficha(pedido: deLaLista, alCancelar: _cancelar);
    return MyAsync(
      valor: ref.watch(pedidoProvider(pedidoId)),
      onReintentar: () => ref.invalidate(pedidoProvider(pedidoId)),
      datos: (p) => p == null
          ? const MyEmptyState(icon: Symbols.search_off, title: 'Pedido no encontrado', message: 'Puede que se haya borrado.')
          : _Ficha(pedido: p, alCancelar: _cancelar),
    );
  }
}

class _Ficha extends ConsumerWidget {
  const _Ficha({required this.pedido, required this.alCancelar});

  final Pedido pedido;
  final Future<void> Function(BuildContext, WidgetRef, Pedido, bool cobrado) alCancelar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = pedido;
    final pago = ref.watch(pagoDePedidoProvider(p.id)).value;
    final pedidas = ref.watch(devolucionesDePedidoProvider(p.id)).value ?? const <Devolucion>[];
    final envio = p.envioId == null ? null : ref.watch(envioProvider(p.envioId!)).value;
    final local = ref.watch(todosLosComerciosProvider).value?.where((c) => c.id == p.comercioId).firstOrNull;
    final rider = ref.watch(todosLosRepartidoresProvider).value?.where((r) => r.id == envio?.repartidorId).firstOrNull;
    final queda = pago == null ? 0 : quedaPorDevolver(pago, pedidas);
    final secundario = MyType.bodySm.copyWith(color: MyColors.secondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabeceraFicha(p.comercioNombre, detalle: '${p.codigo} · ${Formato.haceCuanto(p.creadoEn)}'),
        if (p.respondeAntesDe case final limite?)
          CartelUrgente(
            icono: Symbols.timer,
            titulo: 'El local todavía no lo aceptó',
            detalle: 'Tiene hasta las ${Formato.hora(limite)}. Después se cancela solo y se devuelve todo.',
          ),
        if (p.motivoDelCierre case final motivo?)
          Text('Motivo: $motivo', style: MyType.bodyMd.copyWith(color: MyColors.error)),
        if (pago != null) LoDevuelto(pago: pago, pedidas: pedidas),
        const SizedBox(height: MySpacing.sm),
        _Pasos(pedido: p, retiradoEn: envio?.retiradoEn),
        const TituloPanel('Qué pidió', arriba: MySpacing.md),
        for (final item in p.items)
          Padding(
            padding: const EdgeInsets.only(bottom: MySpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 30, child: Text('${item.cantidad}×', style: MyType.labelLg.copyWith(color: MyColors.tertiary))),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.nombreProducto, style: MyType.labelLg),
                      if (item.opciones.isNotEmpty) Text(item.opciones.join(' · '), style: secundario),
                      if (item.nota != null) Text('"${item.nota}"', style: secundario),
                    ],
                  ),
                ),
                Text(Formato.pesos(item.subtotal), style: MyType.labelMd),
              ],
            ),
          ),
        if (p.nota != null) Text('Nota: ${p.nota}', style: secundario),
        const Divider(height: MySpacing.lg),
        DatoPanel(
          'Envío',
          p.envioLoPoneElLocal ? '${Formato.pesos(p.envioCubierto)}, lo pone el local' : Formato.pesos(p.costoEnvio),
        ),
        DatoPanel(
          pago == null || pago.cobrado ? 'Pagó' : 'Tiene que pagar',
          Formato.pesos(p.total),
        ),
        DatoPanel(
          'Va a',
          [p.entrega.calle, if ((p.entrega.referencia ?? '').isNotEmpty) p.entrega.referencia!].join(' · '),
        ),
        const TituloPanel('¿A quién llamás?', arriba: MySpacing.md),
        _Contacto(rol: 'Cliente', nombre: p.clienteNombre ?? 'Cliente', telefono: p.clienteTelefono),
        _Contacto(rol: 'Local', nombre: p.comercioNombre, telefono: local?.telefono),
        if (envio?.repartidorNombre != null)
          _Contacto(rol: 'Rider', nombre: envio!.repartidorNombre!, telefono: rider?.telefono),
        if (p.envioId != null && envio != null && envio.estado != EstadoEnvio.cotizado)
          Align(
            alignment: Alignment.centerLeft,
            child: MyBoton(
              label: 'Ver el recorrido',
              icon: Symbols.route,
              tipo: MyBotonTipo.texto,
              onPressed: () => mostrarFichaEnvio(context, p.envioId!),
            ),
          ),
        const SizedBox(height: MySpacing.md),
        Wrap(
          spacing: MySpacing.sm,
          runSpacing: MySpacing.sm,
          children: [
            // Con el pedido en marcha lo que corresponde es cancelarlo, que
            // devuelve todo y frena al local y al rider.
            if (queda > 0)
              MyBoton(
                label: 'Devolver plata',
                icon: Symbols.undo,
                tipo: MyBotonTipo.secundario,
                onPressed: () => devolverPlata(context, ref, pedido: p, queda: queda),
              ),
            if (!p.estado.esFinal)
              MyBoton(
                label: 'Cancelar pedido',
                icon: Symbols.cancel,
                tipo: MyBotonTipo.peligro,
                onPressed: () => alCancelar(context, ref, p, pago?.cobrado ?? p.cobrado),
              ),
          ],
        ),
      ],
    );
  }
}

/// Un nombre con su teléfono para tocar.
class _Contacto extends StatelessWidget {
  const _Contacto({required this.rol, required this.nombre, required this.telefono});

  final String rol;
  final String nombre;
  final String? telefono;

  @override
  Widget build(BuildContext context) {
    final tel = telefono ?? '';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, style: MyType.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(tel.isEmpty ? '$rol · sin teléfono' : '$rol · $tel', style: MyType.bodySm.copyWith(color: MyColors.secondary)),
            ],
          ),
        ),
        if (tel.isNotEmpty) ...[
          IconButton(tooltip: 'Llamar a $nombre', icon: const Icon(Symbols.call), onPressed: () => llamar(context, tel)),
          IconButton(
            tooltip: 'Escribirle a $nombre por WhatsApp',
            icon: const Icon(Symbols.chat),
            onPressed: () => escribirPorWhatsApp(context, tel),
          ),
        ],
      ],
    );
  }
}

/// Los pasos del pedido con la hora de cada uno. Lo que no pasó todavía va
/// apagado; si se cerró sin entregarse, el último paso es el cierre.
class _Pasos extends StatelessWidget {
  const _Pasos({required this.pedido, required this.retiradoEn});

  final Pedido pedido;
  final DateTime? retiradoEn;

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    final cerradoSinEntregar = p.estado == EstadoPedido.rechazado || p.estado == EstadoPedido.cancelado;
    final pasos = <(String, DateTime?)>[
      ('Lo pidió y pagó', p.pagadoEn),
      if (!cerradoSinEntregar || p.aceptadoEn != null) ('Lo aceptó el local', p.aceptadoEn),
      if (!cerradoSinEntregar || p.listoEn != null) ('Listo', p.listoEn),
      if (!cerradoSinEntregar || retiradoEn != null) ('Lo retiró el rider', retiradoEn),
      if (!cerradoSinEntregar) ('Entregado', p.entregadoEn),
      if (cerradoSinEntregar)
        (p.estado == EstadoPedido.rechazado ? 'Lo rechazó el local' : 'Se canceló', p.canceladoEn),
    ];

    return Column(
      children: [
        for (final (rotulo, cuando) in pasos)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Icon(
                  cuando == null ? Symbols.radio_button_unchecked : Symbols.check_circle,
                  size: 20,
                  fill: cuando == null ? 0 : 1,
                  color: cuando == null ? MyColors.outline : MyColors.success,
                ),
                const SizedBox(width: MySpacing.xs),
                Expanded(
                  child: Text(
                    rotulo,
                    style: cuando == null ? MyType.bodyMd.copyWith(color: MyColors.secondary) : MyType.labelLg,
                  ),
                ),
                if (cuando != null)
                  Text(Formato.hora(cuando), style: MyType.bodySm.copyWith(color: MyColors.secondary)),
              ],
            ),
          ),
      ],
    );
  }
}
