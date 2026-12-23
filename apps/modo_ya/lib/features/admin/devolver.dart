import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/formulario_emergente.dart';

/// Cuánto se puede devolver todavía de un pago. El mayor de los dos lados: lo
/// que se pidió desde acá (haya salido o no) y lo que Mercado Pago dice que ya
/// volvió, que pudo devolverse desde su panel. La base hace la misma cuenta
/// (`admin_devolver`, 0085) y es la que manda.
int quedaPorDevolver(PagoDePedido pago, List<Devolucion> pedidas) {
  if (!pago.cobrado || pago.devueltoEntero || pago.devolviendo) return 0;
  final suma = pedidas.fold(0, (s, d) => s + d.monto);
  return (pago.monto - (suma > pago.devuelto ? suma : pago.devuelto)).clamp(0, pago.monto);
}

/// Devolverle al cliente todo o una parte de lo que pagó.
///
/// Devuelve true si se pidió. La plata la mueve Mercado Pago un momento
/// después: por eso el mensaje dice "sale en un minuto" y no "listo".
Future<bool> devolverPlata(
  BuildContext context,
  WidgetRef ref, {
  required Pedido pedido,
  required int queda,
  Reclamo? reclamo,
}) async {
  var hecho = false;
  await mostrarFormularioEmergente(
    context,
    titulo: 'Devolver plata',
    builder: (h) => _Formulario(
      pedido: pedido,
      queda: queda,
      reclamo: reclamo,
      alTerminar: () {
        hecho = true;
        Navigator.of(h).pop();
      },
    ),
  );
  if (hecho && context.mounted) mostrarAviso(context, 'Listo: la devolución sale en un minuto.');
  return hecho;
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({required this.pedido, required this.queda, required this.reclamo, required this.alTerminar});

  final Pedido pedido;
  final int queda;
  final Reclamo? reclamo;
  final VoidCallback alTerminar;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final _form = GlobalKey<FormState>();
  final _monto = TextEditingController();
  late final _motivo = TextEditingController(text: widget.reclamo?.motivo ?? '');
  bool? _pagaElLocal;
  var _faltaQuien = false;

  int get _elegido => MilesFormatter.leer(_monto.text) ?? 0;

  @override
  void dispose() {
    _monto.dispose();
    _motivo.dispose();
    super.dispose();
  }

  void _poner(int monto) => setState(() {
        _monto.text = Formato.pesos(monto.clamp(0, widget.queda)).replaceAll(RegExp(r'[^0-9.]'), '');
      });

  Future<void> _devolver() async {
    final bien = _form.currentState!.validate();
    setState(() => _faltaQuien = _pagaElLocal == null);
    if (!bien || _pagaElLocal == null) return;

    final p = widget.pedido;
    final monto = _elegido;
    final delLocal = _pagaElLocal! ? (monto < p.subtotal ? monto : p.subtotal) : 0;
    final ok = await confirmar(
      context,
      titulo: 'Devolver ${Formato.pesos(monto)}',
      mensaje: 'Vuelven a la tarjeta de ${p.clienteNombre ?? 'quien pagó'}. '
          '${delLocal > 0 ? 'A ${p.comercioNombre} se le descuentan ${Formato.pesos(delLocal)} en su próxima cuenta. ' : 'Los pone MODO YA. '}'
          'No se puede deshacer.',
      aceptar: 'Devolver',
    );
    if (!ok || !mounted) return;

    try {
      await ref.read(panelRepositoryProvider).devolver(
            pedidoId: p.id,
            monto: monto,
            motivo: _motivo.text,
            laPagaElLocal: _pagaElLocal!,
            reclamoId: widget.reclamo?.id,
          );
      if (mounted) widget.alTerminar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pedido;
    final queda = widget.queda;
    final secundario = MyType.bodySm.copyWith(color: MyColors.secondary);

    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            queda == p.total
                ? '${p.clienteNombre ?? 'El cliente'} pagó ${Formato.pesos(p.total)} por el pedido ${p.codigo}.'
                : 'Pagó ${Formato.pesos(p.total)} y quedan ${Formato.pesos(queda)} por devolver.',
            style: MyType.bodyMd.copyWith(color: MyColors.secondary),
          ),
          const SizedBox(height: MySpacing.md),
          Text('Cuánto', style: MyType.headlineSm),
          const SizedBox(height: MySpacing.xs),
          Wrap(
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              MyChip('Todo', selected: _elegido == queda, onTap: () => _poner(queda)),
              for (final pct in const [50, 25, 10])
                MyChip(
                  '$pct%',
                  selected: _elegido == (p.total * pct / 100).round() && _elegido != queda,
                  onTap: () => _poner((p.total * pct / 100).round()),
                ),
            ],
          ),
          // Lo más común es "faltó una cosa": se toca esa cosa y ya está el
          // importe, sin buscar cuánto salía.
          if (p.items.isNotEmpty) ...[
            const SizedBox(height: MySpacing.sm),
            Text('O lo que faltó o vino mal', style: secundario),
            const SizedBox(height: MySpacing.xs),
            Wrap(
              spacing: MySpacing.xs,
              runSpacing: MySpacing.xs,
              children: [
                for (final i in p.items)
                  MyChip(
                    '${i.nombreProducto} · ${Formato.pesos(i.precioUnitario)}',
                    selected: _elegido == i.precioUnitario,
                    onTap: () => _poner(i.precioUnitario),
                  ),
              ],
            ),
          ],
          const SizedBox(height: MySpacing.md),
          MyCampo(
            controller: _monto,
            label: 'Importe a devolver',
            hint: 'Hasta ${Formato.pesos(queda)}',
            icon: Symbols.payments,
            miles: true,
            onChanged: (_) => setState(() {}),
            validar: (v) {
              final n = MilesFormatter.leer(v) ?? 0;
              if (n <= 0) return 'Escribí cuánto';
              if (n > queda) return 'Se puede devolver hasta ${Formato.pesos(queda)}';
              return null;
            },
          ),
          Text('Quién lo paga', style: MyType.headlineSm),
          const SizedBox(height: MySpacing.xs),
          Wrap(
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              MyChip(p.comercioNombre, selected: _pagaElLocal == true, onTap: () => setState(() => _pagaElLocal = true)),
              MyChip('MODO YA', selected: _pagaElLocal == false, onTap: () => setState(() => _pagaElLocal = false)),
            ],
          ),
          const SizedBox(height: MySpacing.xs),
          Text(
            switch (_pagaElLocal) {
              null => _faltaQuien ? 'Elegí quién lo paga.' : 'Si fue error del local, se le descuenta en su próxima cuenta.',
              true when _elegido > p.subtotal =>
                'Se le descuentan ${Formato.pesos(p.subtotal)}: lo que vendió. El envío lo pone MODO YA.',
              true => 'Se le descuenta en su próxima cuenta, con el motivo.',
              false => 'Al local no se le descuenta nada.',
            },
            style: _faltaQuien && _pagaElLocal == null ? MyType.bodySm.copyWith(color: MyColors.error) : secundario,
          ),
          const SizedBox(height: MySpacing.md),
          MyCampo(
            controller: _motivo,
            label: 'Por qué',
            hint: 'Faltó la gaseosa',
            icon: Symbols.notes,
          ),
          MyBotonAccion(
            label: _elegido > 0 ? 'Devolver ${Formato.pesos(_elegido)}' : 'Devolver',
            icon: Symbols.undo,
            onPressed: _devolver,
          ),
        ],
      ),
    );
  }
}

/// Lo que ya se devolvió de un pedido, y lo que no salió con su botón para
/// probar de nuevo. Si no se devolvió nada, no ocupa lugar.
class LoDevuelto extends ConsumerWidget {
  const LoDevuelto({super.key, required this.pago, required this.pedidas});

  final PagoDePedido pago;
  final List<Devolucion> pedidas;

  Future<void> _reintentar(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(panelRepositoryProvider).reintentarDevolucion(pago.id);
      if (context.mounted) mostrarAviso(context, 'Probamos de nuevo. En un minuto se ve si salió.');
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trabada = pedidas.where((d) => d.trabada).firstOrNull;
    if (pago.trabada || trabada != null) {
      final error = pago.error ?? trabada?.error;
      return _caja(
        rojo: true,
        titulo: 'No se devolvieron ${Formato.pesos(trabada?.monto ?? pago.monto - pago.devuelto)}',
        detalle: '${error == null ? 'Mercado Pago todavía no contestó.' : 'Mercado Pago dijo: $error'} '
            'Si sigue sin salir, se puede devolver desde Mercado Pago.',
        boton: MyBoton(label: 'Probar de nuevo', icon: Symbols.refresh, onPressed: () => _reintentar(context, ref)),
      );
    }
    if (pago.devolviendo) {
      return _caja(titulo: 'Se están devolviendo ${Formato.pesos(pago.monto - pago.devuelto)}', detalle: 'Tarda un minuto.');
    }
    if (pago.devueltoEntero) {
      return _caja(
        titulo: 'Se devolvió todo: ${Formato.pesos(pago.monto)}',
        detalle: pago.devueltoEn == null ? null : Formato.fechaHora(pago.devueltoEn!),
      );
    }
    final enCurso = pedidas.where((d) => !d.salio).firstOrNull;
    if (pago.devuelto == 0 && enCurso == null) return const SizedBox.shrink();
    return _caja(
      titulo: enCurso != null
          ? 'Se están devolviendo ${Formato.pesos(enCurso.monto)}'
          : 'Se devolvieron ${Formato.pesos(pago.devuelto)}',
      detalle: pedidas.isEmpty
          ? 'Desde Mercado Pago.'
          : pedidas.map((d) => '${d.motivo} (${d.cargoLocal > 0 ? 'lo paga el local' : 'lo pone MODO YA'})').join('. '),
    );
  }

  Widget _caja({required String titulo, String? detalle, Widget? boton, bool rojo = false}) {
    final tinta = rojo ? MyColors.onErrorContainer : MyColors.onPrimaryFixed;
    return Container(
      margin: const EdgeInsets.only(top: MySpacing.sm),
      padding: const EdgeInsets.all(MySpacing.md),
      decoration: BoxDecoration(
        color: rojo ? MyColors.errorContainer : MyColors.primaryFixed,
        borderRadius: BorderRadius.circular(MyRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: MyType.labelLg.copyWith(color: tinta)),
          if (detalle != null) Text(detalle, style: MyType.bodySm.copyWith(color: tinta)),
          if (boton != null) ...[const SizedBox(height: MySpacing.sm), boton],
        ],
      ),
    );
  }
}
