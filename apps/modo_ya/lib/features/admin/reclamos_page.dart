import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'devolver.dart';
import 'pedidos_page.dart';
import 'piezas.dart';

/// Los reclamos encima de lo que se esté mirando. Se llega por el botón de la
/// cabecera, que está en todas las pantallas del panel.
Future<void> mostrarReclamos(BuildContext context) =>
    mostrarHojaLateral(
      context,
      titulo: 'Reclamos',
      builder: (_) => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [CabeceraFicha('Reclamos', detalle: 'Lo que nos escriben'), _Lista()],
      ),
    );

/// La misma lista, en su pantalla: es a donde lleva el aviso del celular.
class AdminReclamosPage extends StatelessWidget {
  const AdminReclamosPage({super.key});

  @override
  Widget build(BuildContext context) => MyPagina(
        volver: () => context.go('/admin'),
        rotulo: 'Lo que nos escriben',
        titulo: 'Reclamos',
        anchoMaximo: 800,
        children: const [_Lista()],
      );
}

class _Lista extends ConsumerStatefulWidget {
  const _Lista();

  @override
  ConsumerState<_Lista> createState() => _ListaState();
}

class _ListaState extends ConsumerState<_Lista> {
  var _cerrados = false;

  @override
  Widget build(BuildContext context) => MyAsync(
        valor: ref.watch(reclamosProvider),
        onReintentar: () => ref.invalidate(reclamosProvider),
        datos: (todos) {
          final cerrados = todos.where((r) => r.estado.esCerrado).toList();
          final lista = _cerrados ? cerrados : todos.where((r) => !r.estado.esCerrado).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lista.isEmpty)
                const TodoBien('No hay reclamos para contestar.')
              else
                ListaPanel(
                  dosColumnas: false,
                  children: [
                    for (final r in lista)
                      FilaPanel(
                        iniciales: r.abiertoPorNombre ?? '?',
                        titulo: r.motivo,
                        detalle: [
                          '${r.abiertoPorNombre ?? 'Alguien'}, ${_rol(r.rolOrigen)}',
                          Formato.haceCuanto(r.creadoEn),
                          if (r.estado == EstadoReclamo.enRevision) 'lo estás viendo',
                        ].join(' · '),
                        onTap: () => mostrarFichaReclamo(context, r.id),
                      ),
                  ],
                ),
              if (cerrados.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: MyBoton(
                    label: _cerrados ? 'Volver a los que faltan' : 'Ver los ya contestados (${cerrados.length})',
                    tipo: MyBotonTipo.texto,
                    onPressed: () => setState(() => _cerrados = !_cerrados),
                  ),
                ),
            ],
          );
        },
      );
}

String _rol(RolUsuario rol) => switch (rol) {
      RolUsuario.cliente => 'cliente',
      RolUsuario.comercio => 'local',
      RolUsuario.repartidor => 'rider',
      RolUsuario.admin => 'administración',
    };

/// La ficha de un reclamo: qué dice, sobre qué pedido, y qué se le contesta.
/// Si es de un pedido cobrado, desde acá se devuelve la plata.
Future<void> mostrarFichaReclamo(BuildContext context, String reclamoId) => mostrarHojaLateral(
      context,
      titulo: 'Reclamo',
      builder: (_) => _FichaReclamo(reclamoId: reclamoId),
    );

class _FichaReclamo extends ConsumerStatefulWidget {
  const _FichaReclamo({required this.reclamoId});

  final String reclamoId;

  @override
  ConsumerState<_FichaReclamo> createState() => _FichaReclamoState();
}

class _FichaReclamoState extends ConsumerState<_FichaReclamo> {
  final _respuesta = TextEditingController();
  var _trabajando = false;
  String? _falta;

  /// Un arranque para lo que más se contesta. Se puede editar antes de mandar.
  static const _rapidas = [
    ('Ya lo hablé', 'Hablamos con el local y ya lo solucionamos. Gracias por avisar.'),
    ('Pedir perdón', 'Perdón por el mal momento. Ya lo estamos viendo para que no vuelva a pasar.'),
  ];

  @override
  void dispose() {
    _respuesta.dispose();
    super.dispose();
  }

  /// `admin_resolver_reclamo` escribe `resolucion` siempre, así que mover un
  /// reclamo sin texto le borraría al que reclamó la respuesta que ya leyó.
  /// Por eso cuando no hay texto nuevo se reenvía el que estaba.
  Future<bool> _mover(Reclamo r, EstadoReclamo estado, {String? resolucion}) async {
    setState(() => _trabajando = true);
    try {
      await ref.read(reclamosRepositoryProvider).resolver(r.id, estado, resolucion: resolucion ?? r.resolucion);
      ref.invalidate(reclamosProvider);
      return true;
    } catch (e) {
      if (mounted) mostrarError(context, e);
      return false;
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  /// Cerrar un reclamo pide siempre un texto: es lo único que el que reclamó
  /// va a leer, y sin eso le queda un "Resuelto" sin explicación.
  Future<void> _contestar(Reclamo r, EstadoReclamo estado) async {
    final texto = _respuesta.text.trim();
    if (texto.isEmpty) {
      setState(() => _falta = 'Escribile algo: es lo que va a leer.');
      return;
    }
    if (!await _mover(r, estado, resolucion: texto) || !mounted) return;
    Navigator.of(context).pop();
    mostrarAviso(context, 'Listo: ${r.abiertoPorNombre?.split(' ').first ?? 'quien reclamó'} ya lo puede leer.');
  }

  Future<void> _devolver(Reclamo r, Pedido p, int queda) async {
    final hecho = await devolverPlata(context, ref, pedido: p, queda: queda, reclamo: r);
    // La plata ya está pedida: falta contarle. Se deja el texto armado para que
    // lo mande como está o lo cambie.
    if (hecho && mounted && _respuesta.text.trim().isEmpty) {
      setState(() => _respuesta.text = 'Perdón por el problema. Te devolvimos la plata a la tarjeta con la que pagaste: '
          'lo vas a ver en tu resumen.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(reclamosProvider).value?.where((x) => x.id == widget.reclamoId).firstOrNull;
    if (r == null) {
      return const MyEmptyState(
        icon: Symbols.search_off,
        title: 'Este reclamo ya no está',
        message: 'Puede que lo hayan borrado.',
      );
    }

    final idPedido = r.pedidoId;
    // De la lista, y se busca aparte solo si ya cargó y no está: un reclamo
    // puede ser de un pedido de hace un mes.
    final pedidos = ref.watch(todosLosPedidosProvider).value;
    var pedido = pedidos?.where((p) => p.id == idPedido).firstOrNull;
    if (pedido == null && pedidos != null && idPedido != null) pedido = ref.watch(pedidoProvider(idPedido)).value;
    final pago = idPedido == null ? null : ref.watch(pagoDePedidoProvider(idPedido)).value;
    final pedidas = idPedido == null
        ? const <Devolucion>[]
        : ref.watch(devolucionesDePedidoProvider(idPedido)).value ?? const <Devolucion>[];
    final queda = pago == null ? 0 : quedaPorDevolver(pago, pedidas);
    final telefono = r.abiertoPorTelefono ?? (r.rolOrigen == RolUsuario.cliente ? pedido?.clienteTelefono : null) ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabeceraFicha(
          r.motivo,
          detalle: '${r.abiertoPorNombre ?? 'Alguien'}, ${_rol(r.rolOrigen)} · ${Formato.haceCuanto(r.creadoEn)}',
        ),
        if (r.detalle != null)
          Container(
            margin: const EdgeInsets.only(bottom: MySpacing.sm),
            padding: const EdgeInsets.all(MySpacing.md),
            decoration: BoxDecoration(
              color: MyColors.surfaceContainerHigh,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(MyRadius.card),
                bottomLeft: Radius.circular(MyRadius.card),
                bottomRight: Radius.circular(MyRadius.card),
                topLeft: Radius.circular(MyRadius.sm),
              ),
            ),
            child: Text(r.detalle!, style: MyType.bodyLg),
          ),
        if (idPedido != null)
          FilaPanel(
            icono: Symbols.receipt_long,
            titulo: 'Pedido ${r.pedidoCodigo ?? pedido?.codigo ?? ''}',
            detalle: pedido == null ? null : '${pedido.comercioNombre} · ${Formato.pesos(pedido.total)}',
            onTap: () => mostrarFichaPedido(context, idPedido),
          ),
        if (pago != null) LoDevuelto(pago: pago, pedidas: pedidas),
        if (!r.estado.esCerrado && pedido != null && queda > 0) ...[
          const SizedBox(height: MySpacing.sm),
          MyBoton(
            label: 'Devolverle plata',
            icon: Symbols.undo,
            tipo: MyBotonTipo.oscuro,
            onPressed: _trabajando ? null : () => _devolver(r, pedido!, queda),
          ),
        ],
        if (r.estado.esCerrado) ...[
          TituloPanel(r.estado == EstadoReclamo.resuelto ? 'Le contestamos' : 'No se tomó', arriba: MySpacing.md),
          Text(r.resolucion ?? 'Sin respuesta.', style: MyType.bodyLg),
          const SizedBox(height: MySpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: MyBoton(
              label: 'Volver a abrir',
              icon: Symbols.undo,
              tipo: MyBotonTipo.secundario,
              onPressed: _trabajando ? null : () => _mover(r, EstadoReclamo.abierto),
            ),
          ),
        ] else ...[
          const TituloPanel('Contestale', arriba: MySpacing.md),
          Wrap(
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              for (final (rotulo, texto) in _rapidas)
                MyChip(rotulo, onTap: () => setState(() {
                      _respuesta.text = texto;
                      _falta = null;
                    })),
            ],
          ),
          const SizedBox(height: MySpacing.xs),
          TextField(
            controller: _respuesta,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            style: MyType.bodyLg,
            onChanged: (_) => _falta == null ? null : setState(() => _falta = null),
            decoration: InputDecoration(hintText: 'Escribile una respuesta', errorText: _falta),
          ),
          const SizedBox(height: MySpacing.sm),
          MyBotonAccion(
            label: 'Contestar y cerrar',
            icon: Symbols.send,
            onPressed: _trabajando ? null : () => _contestar(r, EstadoReclamo.resuelto),
          ),
          const SizedBox(height: MySpacing.xs),
          Wrap(
            spacing: MySpacing.xs,
            children: [
              if (r.estado == EstadoReclamo.abierto)
                MyBoton(
                  label: 'Avisarle que lo estoy viendo',
                  tipo: MyBotonTipo.texto,
                  onPressed: _trabajando ? null : () => _mover(r, EstadoReclamo.enRevision),
                ),
              MyBoton(
                label: 'No corresponde',
                tipo: MyBotonTipo.texto,
                onPressed: _trabajando ? null : () => _contestar(r, EstadoReclamo.desestimado),
              ),
            ],
          ),
        ],
        if (telefono.isNotEmpty) BotonesDeContacto(telefono: telefono),
      ],
    );
  }
}
