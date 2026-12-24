import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'detalle_de_viaje.dart';

enum _Cada {
  dia('Hoy'),
  semana('Semana'),
  mes('Mes');

  const _Cada(this.rotulo);

  final String rotulo;
}

/// Ganancias del rider: cuánto hizo, qué le van a pagar y cada viaje.
///
/// Los números salen de `pendiente_de_liquidar_riders`, la **misma** función
/// que mira la administración, y nunca de sumar los envíos acá: ese cálculo no
/// restaba lo que el rider juntó en la puerta ni los cargos (0062), y podía dar
/// de signo contrario al de la liquidación. Además la lista de envíos trae los
/// últimos cien: una semana cargada subcontaba sin decirlo.
///
/// Contrapartida asumida: la función descuenta lo que ya entró en una
/// liquidación cerrada. Ese período vuelve a cero, que es correcto (ya se lo
/// pagaron), y queda abajo en "Ya cobradas".
class GananciasPage extends ConsumerStatefulWidget {
  const GananciasPage({super.key});

  @override
  ConsumerState<GananciasPage> createState() => _GananciasPageState();
}

class _GananciasPageState extends ConsumerState<GananciasPage> {
  var _cada = _Cada.semana;

  /// Cuántos períodos para atrás: lo de la semana pasada también se cobra.
  var _atras = 0;

  Periodo get _periodo {
    final h = DateTime.now();
    switch (_cada) {
      case _Cada.dia:
        final d = DateTime(h.year, h.month, h.day - _atras);
        return (desde: d, hasta: d);
      case _Cada.semana:
        final lunes = DateTime(h.year, h.month, h.day - (h.weekday - 1) - 7 * _atras);
        return (desde: lunes, hasta: DateTime(lunes.year, lunes.month, lunes.day + 6));
      case _Cada.mes:
        // Día 0 del mes siguiente: el último de este, tenga los que tenga.
        return (desde: DateTime(h.year, h.month - _atras), hasta: DateTime(h.year, h.month - _atras + 1, 0));
    }
  }

  String get _cuando => switch ((_cada, _atras)) {
        (_Cada.dia, 0) => 'hoy',
        (_Cada.dia, 1) => 'ayer',
        (_Cada.dia, _) => 'el ${Formato.fechaCorta(_periodo.desde)}',
        (_Cada.semana, 0) => 'esta semana',
        (_Cada.semana, 1) => 'la semana pasada',
        (_Cada.mes, 0) => 'este mes',
        (_Cada.mes, 1) => 'el mes pasado',
        _ => 'del ${Formato.fechaCorta(_periodo.desde)} al ${Formato.fechaCorta(_periodo.hasta)}',
      };

  @override
  Widget build(BuildContext context) {
    final periodo = _periodo;
    final resumen = ref.watch(miLiquidacionDeRiderProvider(periodo));
    final id = ref.watch(sesionProvider).repartidorId;
    final r = resumen.value;
    final negro = MyColors.onPrimary;

    // El resumen llega en vivo y el detalle se pide una vez. Si entra un envío
    // con la pantalla abierta, quedarían contradiciéndose.
    ref.listen(pendientesRidersProvider(periodo), (_, _) {
      ref.invalidate(detalleDeRiderProvider);
      ref.invalidate(cargosDelPeriodoRiderProvider);
    });

    return MyPantallaAmarilla(
      conDock: true,
      anchoMaximo: 720,
      onRefresh: () async {
        ref.invalidate(pendientesRidersProvider);
        ref.invalidate(detalleDeRiderProvider);
      },
      cabecera: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ganancias', style: MyType.headlineLg.copyWith(color: negro)),
          const SizedBox(height: MySpacing.xs),
          MyNumeroAnimado(
            valor: r?.ganancias ?? 0,
            formato: Formato.pesos,
            style: MyType.displayLg.copyWith(color: negro, fontSize: 52, height: 1.1, fontWeight: FontWeight.w800),
          ),
          Text(
            '${r?.envios ?? 0} ${r?.envios == 1 ? 'viaje' : 'viajes'} $_cuando',
            style: MyType.bodyLg.copyWith(color: negro, fontWeight: FontWeight.w500),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<_Cada>(
            showSelectedIcon: false,
            segments: [for (final c in _Cada.values) ButtonSegment(value: c, label: Text(c.rotulo))],
            selected: {_cada},
            onSelectionChanged: (s) => setState(() {
              _cada = s.first;
              _atras = 0;
            }),
            style: SegmentedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              textStyle: MyType.labelLg,
              selectedBackgroundColor: MyColors.primary,
              selectedForegroundColor: negro,
              foregroundColor: MyColors.onSurface,
              side: BorderSide(color: MyColors.outlineVariant),
            ),
          ),
          const SizedBox(height: MySpacing.xs),
          Row(
            children: [
              IconButton(
                tooltip: 'Antes',
                onPressed: () => setState(() => _atras++),
                icon: const Icon(Symbols.chevron_left),
              ),
              Expanded(
                child: Text(
                  _cada == _Cada.dia
                      ? Formato.fechaCorta(periodo.desde)
                      : '${Formato.fechaCorta(periodo.desde)} al ${Formato.fechaCorta(periodo.hasta)}',
                  textAlign: TextAlign.center,
                  style: MyType.labelLg,
                ),
              ),
              IconButton(
                tooltip: 'Después',
                onPressed: _atras == 0 ? null : () => setState(() => _atras--),
                icon: const Icon(Symbols.chevron_right),
              ),
            ],
          ),
          MyAsync(
            valor: resumen,
            onReintentar: () => ref.invalidate(pendientesRidersProvider(periodo)),
            datos: (r) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_cada != _Cada.dia && id != null && r != null)
                  _Barras(
                    periodo: periodo,
                    porSemana: _cada == _Cada.mes,
                    viajes: ref
                            .watch(detalleDeRiderProvider(
                                (repartidorId: id, desde: periodo.desde, hasta: periodo.hasta)))
                            .value ??
                        const [],
                  ),
                // Sin movimientos la función no devuelve fila (ver 0065): es un
                // período en cero, no un error.
                _Cuenta(resumen: r, periodo: periodo),
              ],
            ),
          ),
          const SizedBox(height: MySpacing.xl),
          const _UltimosViajes(),
          const _Cobradas(),
        ],
      ),
    );
  }
}

/// Lo que hizo cada día, o cada semana del mes.
class _Barras extends StatelessWidget {
  const _Barras({required this.periodo, required this.porSemana, required this.viajes});

  final Periodo periodo;
  final bool porSemana;
  final List<RenglonDeRider> viajes;

  @override
  Widget build(BuildContext context) {
    final desde = periodo.desde;
    final cuantas = porSemana ? ((periodo.hasta.day - 1) ~/ 7) + 1 : 7;
    final sumas = List.filled(cuantas, 0);
    for (final v in viajes) {
      final d = v.entregado.toLocal();
      final i = porSemana ? (d.day - 1) ~/ 7 : d.weekday - 1;
      if (i < cuantas) sumas[i] += v.ganancia;
    }
    final mayor = sumas.fold(1, (a, b) => a > b ? a : b);
    final hoy = DateTime.now();
    final esEste = !hoy.isBefore(desde) && hoy.isBefore(periodo.hasta.add(const Duration(days: 1)));
    final ahora = !esEste ? -1 : porSemana ? (hoy.day - 1) ~/ 7 : hoy.weekday - 1;

    String nombre(int i) {
      if (!porSemana) return const ['L', 'M', 'M', 'J', 'V', 'S', 'D'][i];
      final fin = i * 7 + 7 > periodo.hasta.day ? periodo.hasta.day : i * 7 + 7;
      return i * 7 + 1 == fin ? '$fin' : '${i * 7 + 1} al $fin';
    }

    final chico = MyType.bodySm.copyWith(color: MyColors.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.only(top: MySpacing.xs, bottom: MySpacing.md),
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < cuantas; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (sumas[i] > 0)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(_corto(sumas[i]), style: chico),
                        ),
                      const SizedBox(height: 3),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: sumas[i] / mayor),
                        duration: Duration(milliseconds: 420 + i * 50),
                        curve: Curves.easeOutCubic,
                        builder: (_, k, _) => Container(
                          height: 4 + 100 * k,
                          decoration: BoxDecoration(
                            color: sumas[i] == 0
                                ? MyColors.surfaceContainerHigh
                                : i == ahora
                                    ? MyColors.primary
                                    : MyColors.onSurface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          nombre(i),
                          style: i == ahora ? MyType.labelMd.copyWith(color: MyColors.onSurface) : chico,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// "9 mil", "12,5 mil": en una barra finita el importe entero no entra.
  static String _corto(int n) => n < 1000
      ? '$n'
      : '${(n / 1000).toStringAsFixed(1).replaceAll('.0', '').replaceAll('.', ',')} mil';
}

/// La cuenta clara: qué ganó, qué se le descuenta y qué le pagan.
class _Cuenta extends StatelessWidget {
  const _Cuenta({required this.resumen, required this.periodo});

  final PendienteRider? resumen;
  final Periodo periodo;

  @override
  Widget build(BuildContext context) {
    final r = resumen;
    final total = r?.total ?? 0;
    Widget renglon(String que, String cuanto) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text(que, style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant))),
              const SizedBox(width: MySpacing.sm),
              Text(cuanto, style: MyType.labelLg),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MyCard(
          shadows: const [],
          color: MyColors.surfaceContainerLow,
          padding: const EdgeInsets.all(MySpacing.md),
          child: Column(
            children: [
              renglon('Ganaste', Formato.pesos(r?.ganancias ?? 0)),
              // Solo si juntó plata en la puerta o tiene cargos: si no, son
              // renglones en cero que no explican nada.
              if (r != null && r.efectivo != 0) renglon('Ya lo cobraste en la puerta', '−${Formato.pesos(r.efectivo)}'),
              if (r != null && r.cargos != 0) renglon('Cargos', '−${Formato.pesos(r.cargos)}'),
              Divider(color: MyColors.outlineVariant),
              Row(
                children: [
                  Expanded(
                    child: Text(total < 0 ? 'Tenés que rendir' : 'MODO YA te paga', style: MyType.headlineSm),
                  ),
                  const SizedBox(width: MySpacing.sm),
                  Text(
                    Formato.pesos(total.abs()),
                    style: MyType.headlineMd.copyWith(color: total < 0 ? MyColors.error : null),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (r != null)
          Align(
            alignment: Alignment.centerRight,
            child: MyBoton(
              label: 'Ver el detalle y el PDF',
              icon: Symbols.description,
              tipo: MyBotonTipo.texto,
              onPressed: () => mostrarHojaLateral(
                context,
                titulo: 'Tu liquidación',
                builder: (_) =>
                    MyHojaDeRider(resumen: r, desde: periodo.desde, hasta: periodo.hasta, paraElMismo: true),
              ),
            ),
          ),
      ],
    );
  }
}

/// Un renglón con icono redondo, de los que se repiten en esta pantalla.
class _Fila extends StatelessWidget {
  const _Fila({
    required this.icono,
    required this.titulo,
    required this.bajada,
    required this.importe,
    required this.onTap,
    this.bien = false,
  });

  final IconData icono;
  final String titulo;
  final String bajada;
  final String importe;
  final VoidCallback onTap;
  final bool bien;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MyRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: bien ? MyColors.successContainer : MyColors.primaryFixed,
                child: Icon(
                  icono,
                  size: 22,
                  fill: 1,
                  color: bien ? MyColors.onSuccessContainer : MyColors.onPrimaryFixed,
                ),
              ),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: MyType.labelLg.copyWith(fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(bajada, style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: MySpacing.sm),
              Text(importe, style: MyType.headlineSm.copyWith(fontSize: 17)),
            ],
          ),
        ),
      );
}

class _UltimosViajes extends ConsumerStatefulWidget {
  const _UltimosViajes();

  @override
  ConsumerState<_UltimosViajes> createState() => _UltimosViajesState();
}

class _UltimosViajesState extends ConsumerState<_UltimosViajes> {
  var _cuantos = 5;

  @override
  Widget build(BuildContext context) {
    final viajes = (ref.watch(enviosDelRepartidorProvider).value ?? const <Envio>[])
        .where((e) => e.estado == EstadoEnvio.entregado || e.estado == EstadoEnvio.cancelado)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Últimos viajes', style: MyType.headlineMd),
        const SizedBox(height: MySpacing.xs),
        if (viajes.isEmpty)
          Text(
            'Cuando entregues el primero, lo vas a ver acá.',
            style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant),
          ),
        for (final e in viajes.take(_cuantos))
          _Fila(
            icono: e.estado == EstadoEnvio.cancelado
                ? Symbols.cancel
                : e.esMandado
                    ? Symbols.inventory_2
                    : Symbols.storefront,
            titulo: e.nombreRetiro,
            bajada: '${Formato.fechaCorta(e.entregadoEn ?? e.creadoEn)} ${Formato.hora(e.entregadoEn ?? e.creadoEn)}'
                '${e.estado == EstadoEnvio.cancelado ? ' · cancelado' : ''}'
                // Sin esto un cobro en la puerta se lee como ganancia pura.
                '${e.estado == EstadoEnvio.entregado && e.hayQueCobrar ? ' · juntaste ${Formato.pesos(e.cobrarAlEntregar)}' : ''}',
            importe: e.estado == EstadoEnvio.cancelado ? '' : Formato.pesos(e.cotizacion.gananciaRepartidor),
            onTap: () => mostrarHojaLateral(
              context,
              titulo: 'Viaje ${e.codigo}',
              builder: (_) => DetalleDeViaje(envio: e),
            ),
          ),
        if (viajes.length > _cuantos)
          TextButton(onPressed: () => setState(() => _cuantos += 20), child: const Text('Ver más viajes')),
        const SizedBox(height: MySpacing.xl),
      ],
    );
  }
}

/// Las liquidaciones cerradas. Cada una abre su detalle, con el PDF.
class _Cobradas extends ConsumerWidget {
  const _Cobradas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yo = ref.watch(repartidorActualProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Ya cobradas', style: MyType.headlineMd),
        const SizedBox(height: MySpacing.xs),
        MyAsync(
          valor: ref.watch(misLiquidacionesDeRiderProvider),
          onReintentar: () => ref.invalidate(misLiquidacionesDeRiderProvider),
          datos: (lista) => lista.isEmpty
              ? Text(
                  'Cuando MODO YA cierre un período y te pague, queda acá con su detalle.',
                  style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant),
                )
              : Column(
                  children: [
                    for (final l in lista)
                      _Fila(
                        icono: l.pagada ? Symbols.check : Symbols.schedule,
                        bien: l.pagada,
                        titulo: '${Formato.fechaCorta(l.desde)} al ${Formato.fechaCorta(l.hasta)}',
                        bajada: l.pagada ? 'Pagada' : 'Cerrada, falta el pago',
                        importe: Formato.pesos(l.total),
                        onTap: () => mostrarHojaCerrada(context, l, titular: yo?.nombre, paraElMismo: true),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
