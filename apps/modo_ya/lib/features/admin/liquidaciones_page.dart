import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/formulario_emergente.dart';
import 'hoja_de_liquidacion.dart';
import 'piezas.dart';

/// Plata: a quién hay que pagarle ahora, y cuánto.
///
/// Toda la plata la cobra MODO YA, con tarjeta en la app. Acá se arma el
/// reparto:
///
///   Local = lo que vendió − comisión por pedido − cobro con tarjeta
///           − mensualidad − publicidad − ajustes
///   Rider = lo que ganó − ajustes (y el efectivo que haya cobrado antes de que
///           los mandados pasaran a tarjeta, 0088)
///
/// Antes había que elegir un período, buscar a cada uno, "cerrar" la
/// liquidación y después marcarla pagada. Ahora cada local tiene acordado cada
/// cuánto se le paga (0085), así que la pantalla ya sabe a quién le toca, y
/// "Ya le pagué" hace las dos cosas.
class LiquidacionesPage extends ConsumerStatefulWidget {
  const LiquidacionesPage({super.key});

  @override
  ConsumerState<LiquidacionesPage> createState() => _LiquidacionesPageState();
}

enum _Vista { ahora, despues, pagadas }

/// La cuenta de un local o de un rider, hasta [hasta].
class _Cuenta {
  const _Cuenta.local(PendienteComercio this.local, {required this.hasta, required this.toca, required this.proximo})
      : rider = null;
  const _Cuenta.rider(PendienteRider this.rider, {required this.hasta, required this.toca, required this.proximo})
      : local = null;

  final PendienteComercio? local;
  final PendienteRider? rider;
  final DateTime hasta;

  /// Ya se cerró su período. Si no, va juntando hasta [proximo].
  final bool toca;
  final DateTime proximo;

  String get id => local?.comercioId ?? rider!.repartidorId;
  String get nombre => local?.comercio ?? rider!.rider;

  /// Positivo: MODO YA le paga. Negativo: le debe a MODO YA.
  int get total => local?.total ?? rider!.total;

  String get detalle {
    final l = local;
    if (l != null) return l.pedidos == 1 ? '1 pedido' : '${l.pedidos} pedidos';
    return rider!.envios == 1 ? '1 envío' : '${rider!.envios} envíos';
  }
}

/// Desde cuándo se cuenta. Antes del lanzamiento, para que entre todo lo que
/// todavía no se pagó: si una semana quedó sin pagar, tiene que seguir
/// apareciendo, no desaparecer porque ya es otra semana.
final _principio = DateTime(2025);

/// Todas las cuentas sin pagar: las que ya tocan y las que van juntando.
final _cuentasProvider = Provider.family<AsyncValue<List<_Cuenta>>, DateTime>((ref, hoy) {
  Periodo hastaEl(DateTime d) => (desde: _principio, hasta: d);
  final acuerdos = ref.watch(acuerdosDePagoProvider).value ?? const <String, CadaCuanto>{};
  CadaCuanto cadaDe(String id) => acuerdos[id] ?? CadaCuanto.semana;

  final cerrados = {
    for (final c in CadaCuanto.values) c: ref.watch(pendientesComerciosProvider(hastaEl(c.cierre(hoy)))),
  };
  final localesHoy = ref.watch(pendientesComerciosProvider(hastaEl(hoy)));
  // Los riders cobran todas las semanas.
  final cierreRiders = CadaCuanto.semana.cierre(hoy);
  final ridersCerrado = ref.watch(pendientesRidersProvider(hastaEl(cierreRiders)));
  final ridersHoy = ref.watch(pendientesRidersProvider(hastaEl(hoy)));

  // El error de una sola se muestra: una lista a medias se lee como "a los
  // demás no hay que pagarles".
  final partes = <AsyncValue<Object?>>[...cerrados.values, localesHoy, ridersCerrado, ridersHoy];
  for (final p in partes) {
    if (p.hasError && !p.hasValue) return AsyncError(p.error!, p.stackTrace ?? StackTrace.empty);
  }
  if (partes.any((p) => !p.hasValue)) return const AsyncLoading();

  final tocan = <_Cuenta>[
    for (final MapEntry(key: cada, value: lista) in cerrados.entries)
      for (final p in lista.requireValue)
        if (cadaDe(p.comercioId) == cada && p.total != 0)
          _Cuenta.local(p, hasta: cada.cierre(hoy), toca: true, proximo: cada.proximoPago(hoy)),
    for (final p in ridersCerrado.requireValue)
      if (p.total != 0)
        _Cuenta.rider(p, hasta: cierreRiders, toca: true, proximo: CadaCuanto.semana.proximoPago(hoy)),
  ];
  final yaEstan = {for (final c in tocan) c.id};
  return AsyncData([
    ...tocan..sort((a, b) => b.total.compareTo(a.total)),
    for (final p in localesHoy.requireValue)
      if (!yaEstan.contains(p.comercioId) && p.total != 0)
        _Cuenta.local(p, hasta: hoy, toca: false, proximo: cadaDe(p.comercioId).proximoPago(hoy)),
    for (final p in ridersHoy.requireValue)
      if (!yaEstan.contains(p.repartidorId) && p.total != 0)
        _Cuenta.rider(p, hasta: hoy, toca: false, proximo: CadaCuanto.semana.proximoPago(hoy)),
  ]);
});

/// El primer día que entra en una cuenta: el del pedido o el cargo más viejo.
/// Es lo que va en el papel ("del 14 al 20"), y es exacto: no deja nada afuera
/// al cerrarla.
final _primerDiaProvider =
    FutureProvider.autoDispose.family<DateTime, ({String id, bool esLocal, DateTime hasta})>((ref, c) async {
  final repo = ref.watch(liquidacionesRepositoryProvider);
  final fechas = c.esLocal
      ? [
          ...(await repo.detalleDeComercio(c.id, _principio, c.hasta)).map((r) => r.entregado),
          ...(await repo.cargosDelComercio(c.id, _principio, c.hasta)).map((r) => r.fecha),
        ]
      : [
          ...(await repo.detalleDeRider(c.id, _principio, c.hasta)).map((r) => r.entregado),
          ...(await repo.cargosDelRider(c.id, _principio, c.hasta)).map((r) => r.fecha),
        ];
  if (fechas.isEmpty) return c.hasta;
  final d = fechas.reduce((a, b) => a.isBefore(b) ? a : b);
  return DateTime(d.year, d.month, d.day);
});

class _LiquidacionesPageState extends ConsumerState<LiquidacionesPage> {
  var _vista = _Vista.ahora;

  @override
  Widget build(BuildContext context) {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final cuentas = ref.watch(_cuentasProvider(hoy));

    return MyPagina(
      rotulo: 'Lo que se paga',
      titulo: 'Plata',
      anchoMaximo: 1200,
      children: [
        MyAsync(
          valor: cuentas,
          onReintentar: () {
            ref.invalidate(pendientesComerciosProvider);
            ref.invalidate(pendientesRidersProvider);
          },
          datos: (todas) => MyAsync(
            valor: ref.watch(historialLiquidacionesProvider),
            onReintentar: () => ref.invalidate(historialLiquidacionesProvider),
            datos: (historial) => _contenido(todas, historial),
          ),
        ),
      ],
    );
  }

  Widget _contenido(List<_Cuenta> todas, List<Liquidacion> historial) {
    final tocan = todas.where((c) => c.toca).toList();
    final despues = todas.where((c) => !c.toca).toList();
    // Cerradas y sin pagar: quedan de cuando eran dos pasos, o de un corte de
    // internet justo en el medio.
    final aMedias = historial.where((l) => !l.pagada && l.total != 0).toList();
    final pagadas = historial.where((l) => l.pagada).toList();
    final aPagar = [
      for (final c in tocan) if (c.total > 0) c.total,
      for (final l in aMedias) if (l.total > 0) l.total,
    ];

    final filas = switch (_vista) {
      _Vista.ahora => [
          for (final l in aMedias)
            FilaPanel(
              iniciales: l.nombre,
              titulo: l.nombre,
              detalle: 'Cuenta cerrada, falta marcarla pagada',
              derecha: _Monto(l.total),
              onTap: () => _verCerrada(context, ref, l),
            ),
          for (final c in tocan) _fila(c, c.total < 0 ? 'Te tiene que dar' : c.detalle),
        ],
      _Vista.despues => [
          for (final c in despues) _fila(c, 'Le toca el ${Formato.fechaCorta(c.proximo)}'),
        ],
      _Vista.pagadas => [for (final l in pagadas) FilaDeCerrada(liquidacion: l)],
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(MySpacing.lg),
          decoration: BoxDecoration(color: const Color(0xFF17150C), borderRadius: BorderRadius.circular(MyRadius.card)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tenés que pagar ahora', style: MyType.bodyMd.copyWith(color: Colors.white70)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Formato.pesos(aPagar.fold(0, (s, m) => s + m)),
                  style: MyType.displayLg.copyWith(color: Colors.white),
                ),
              ),
              Text(
                switch (aPagar.length) {
                  0 => 'Estás al día.',
                  1 => 'A 1 persona.',
                  final n => 'A $n personas.',
                },
                style: MyType.bodyMd.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: MySpacing.md),
        MyFiltros<_Vista>(
          seleccionado: _vista,
          onChanged: (v) => setState(() => _vista = v),
          opciones: [
            (_Vista.ahora, 'Toca ahora', tocan.length + aMedias.length),
            (_Vista.despues, 'Más adelante', despues.length),
            (_Vista.pagadas, 'Pagadas', pagadas.length),
          ],
        ),
        const SizedBox(height: MySpacing.sm),
        if (filas.isEmpty)
          switch (_vista) {
            _Vista.ahora => const TodoBien('No queda nadie por pagar.'),
            _Vista.despues => const MyEmptyState(
                icon: Symbols.savings,
                title: 'Nadie está juntando',
                message: 'Cuando un local venda o un rider entregue, va sumando acá.',
              ),
            _Vista.pagadas => const MyEmptyState(
                icon: Symbols.history,
                title: 'Todavía no pagaste ninguna',
                message: 'Quedan acá, cada una con su PDF.',
              ),
          }
        else
          ListaPanel(children: filas),
      ],
    );
  }

  Widget _fila(_Cuenta c, String detalle) => FilaPanel(
        iniciales: c.nombre,
        titulo: c.nombre,
        detalle: detalle,
        derecha: _Monto(c.total),
        onTap: () => mostrarHojaLateral(
          context,
          titulo: c.local == null ? 'Cuenta del rider' : 'Cuenta del local',
          builder: (_) => _HojaDeCuenta(cuenta: c),
        ),
      );
}

/// En verde lo que entra: el rider que tiene que rendir, el local que debe.
class _Monto extends StatelessWidget {
  const _Monto(this.monto);

  final int monto;

  @override
  Widget build(BuildContext context) => Text(
        Formato.pesos(monto.abs()),
        style: MyType.headlineSm.copyWith(color: monto < 0 ? MyColors.success : MyColors.onSurface),
      );
}

/// Una liquidación ya cerrada, en una lista. Tocarla muestra el papel, con su
/// PDF.
class FilaDeCerrada extends ConsumerWidget {
  const FilaDeCerrada({super.key, required this.liquidacion});

  final Liquidacion liquidacion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = liquidacion;
    return FilaPanel(
      icono: Symbols.description,
      tono: l.pagada ? MyBadgeTone.success : MyBadgeTone.ember,
      titulo: l.nombre,
      detalle: 'Del ${Formato.fechaCorta(l.desde)} al ${Formato.fechaCorta(l.hasta)}${l.pagada ? '' : ' · sin pagar'}',
      derecha: _Monto(l.total),
      onTap: () => _verCerrada(context, ref, l),
    );
  }
}

Future<void> _verCerrada(BuildContext context, WidgetRef ref, Liquidacion l) => mostrarHojaLateral(
      context,
      titulo: l.pagada ? 'Cuenta pagada' : 'Cuenta sin pagar',
      builder: (hoja) => MyHojaCerrada(
        liquidacion: l,
        acciones: [
          if (!l.pagada)
            MyBoton(
              label: l.total < 0 ? 'Ya me lo dio' : 'Ya le pagué',
              icon: Symbols.check,
              onPressed: () async {
                try {
                  await ref.read(liquidacionesRepositoryProvider).marcarPagada(l);
                  if (hoja.mounted) Navigator.of(hoja).pop();
                } catch (e) {
                  if (hoja.mounted) mostrarError(hoja, e);
                }
              },
            ),
        ],
      ),
    );

/// La cuenta de uno: cuánto, "Ya le pagué", y abajo el papel completo con cada
/// pedido y cada descuento, que es el mismo que se baja en PDF.
class _HojaDeCuenta extends ConsumerWidget {
  const _HojaDeCuenta({required this.cuenta});

  final _Cuenta cuenta;

  Future<void> _pagar(BuildContext context, WidgetRef ref, DateTime desde) async {
    final c = cuenta;
    final cobra = c.total < 0;
    final monto = Formato.pesos(c.total.abs());
    final ok = await confirmar(
      context,
      titulo: cobra ? '¿Ya te dio $monto?' : '¿Ya le pagaste $monto?',
      mensaje: '${c.nombre}: queda anotado como pagado y empieza una cuenta nueva. No se puede deshacer.',
      aceptar: cobra ? 'Sí, ya me lo dio' : 'Sí, ya le pagué',
    );
    if (!ok) return;
    try {
      final repo = ref.read(liquidacionesRepositoryProvider);
      if (c.local != null) {
        await repo.pagarComercio(c.id, desde, c.hasta);
      } else {
        await repo.pagarRider(c.id, desde, c.hasta);
      }
      if (!context.mounted) return;
      Navigator.of(context).pop();
      mostrarAviso(context, 'Listo. Quedó en Pagadas, con su PDF.');
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = cuenta;
    final esLocal = c.local != null;
    final clave = (id: c.id, esLocal: esLocal, hasta: c.hasta);
    final telefono = esLocal
        ? ref.watch(todosLosComerciosProvider).value?.where((x) => x.id == c.id).firstOrNull?.telefono
        : ref.watch(todosLosRepartidoresProvider).value?.where((x) => x.id == c.id).firstOrNull?.telefono;

    return MyAsync(
      valor: ref.watch(_primerDiaProvider(clave)),
      onReintentar: () => ref.invalidate(_primerDiaProvider(clave)),
      datos: (desde) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabeceraFicha(
            c.nombre,
            detalle: '${c.detalle} · del ${Formato.fechaCorta(desde)} al ${Formato.fechaCorta(c.hasta)}',
          ),
          Text(c.total < 0 ? 'Te tiene que dar' : 'Le pagás', style: MyType.bodyMd.copyWith(color: MyColors.secondary)),
          Text(
            Formato.pesos(c.total.abs()),
            style: MyType.displayLg.copyWith(color: c.total < 0 ? MyColors.success : MyColors.onSurface),
          ),
          const SizedBox(height: MySpacing.sm),
          if (!c.toca)
            Padding(
              padding: const EdgeInsets.only(bottom: MySpacing.sm),
              child: Text(
                'Todavía va juntando: le toca el ${Formato.fechaCorta(c.proximo)}. Si querés, le podés pagar antes.',
                style: MyType.bodySm.copyWith(color: MyColors.secondary),
              ),
            ),
          MyBotonAccion(
            label: c.total < 0 ? 'Ya me lo dio' : 'Ya le pagué',
            icon: Symbols.check,
            secundario: !c.toca,
            onPressed: () => _pagar(context, ref, desde),
          ),
          const SizedBox(height: MySpacing.sm),
          Wrap(
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              MyBoton(
                label: 'Cobrarle o devolverle algo',
                icon: Symbols.receipt,
                tipo: MyBotonTipo.texto,
                onPressed: () => esLocal
                    ? mostrarCargos(context, ref, c.id, c.nombre)
                    : cargarARider(context, ref, c.id, c.nombre, concepto: ConceptoCargoRider.ajuste),
              ),
              if ((telefono ?? '').isNotEmpty)
                MyBoton(
                  label: 'WhatsApp',
                  icon: Symbols.chat,
                  tipo: MyBotonTipo.texto,
                  onPressed: () => escribirPorWhatsApp(context, telefono!),
                ),
            ],
          ),
          const Divider(height: MySpacing.xl),
          if (esLocal)
            MyHojaDeComercio(resumen: c.local!, desde: desde, hasta: c.hasta)
          else
            MyHojaDeRider(resumen: c.rider!, desde: desde, hasta: c.hasta),
        ],
      ),
    );
  }
}

/// Cargos de un local: la mensualidad del plan, la publicidad y los ajustes.
Future<void> mostrarCargos(BuildContext context, WidgetRef ref, String comercioId, String nombre) =>
    mostrarFormularioEmergente(
      context,
      titulo: 'Cobrarle o devolverle a $nombre',
      builder: (h) => _Cargos(comercioId: comercioId),
    );

class _Cargos extends ConsumerStatefulWidget {
  const _Cargos({required this.comercioId});

  final String comercioId;

  @override
  ConsumerState<_Cargos> createState() => _CargosState();
}

class _CargosState extends ConsumerState<_Cargos> {
  final _form = GlobalKey<FormState>();
  final _detalle = TextEditingController();
  final _monto = TextEditingController();
  var _concepto = 'mensualidad';

  static const _conceptos = {
    'mensualidad': 'Mensualidad del plan',
    'publicidad': 'Publicidad',
    'ajuste': 'Ajuste',
  };

  /// Un ejemplo distinto para cada concepto: "Plan Básico de septiembre" en un
  /// ajuste confunde más de lo que ayuda.
  static const _ejemplos = {
    'mensualidad': 'Plan Básico de septiembre',
    'publicidad': 'Destacado en el inicio, semana del 20',
    'ajuste': 'Penalidad por rechazar P-1234',
  };

  @override
  void dispose() {
    _detalle.dispose();
    _monto.dispose();
    super.dispose();
  }

  Future<void> _agregar() async {
    // La validación va al lado de cada campo: antes un aviso flotante decía
    // "Escribí un detalle y un monto" sin señalar cuál faltaba.
    if (!_form.currentState!.validate()) return;
    try {
      await ref.read(liquidacionesRepositoryProvider).agregarCargo(
            comercioId: widget.comercioId,
            concepto: _concepto,
            detalle: _detalle.text.trim(),
            // Respeta el signo: un negativo es una devolución (0035) y es la
            // única forma de devolverle una penalidad ya liquidada, porque
            // borrar el cargo no recalcula los totales guardados.
            monto: MilesFormatter.leer(_monto.text)!,
          );
      _detalle.clear();
      _monto.clear();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cargos = ref.watch(cargosDeComercioProvider(widget.comercioId)).value ?? const <CargoComercio>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Nuevo cargo', style: MyType.headlineSm),
              const SizedBox(height: MySpacing.xxs),
              Text(
                'Se le descuenta de lo que cobra en su próxima liquidación. '
                'Un monto negativo se lo devuelve.',
                style: MyType.bodySm.copyWith(color: MyColors.secondary),
              ),
              const SizedBox(height: MySpacing.md),
              const MyOverline('Qué es'),
              const SizedBox(height: MySpacing.xs),
              Wrap(
                spacing: MySpacing.xs,
                runSpacing: MySpacing.xs,
                children: [
                  for (final e in _conceptos.entries)
                    MyChip(e.value, selected: _concepto == e.key, onTap: () => setState(() => _concepto = e.key)),
                ],
              ),
              const SizedBox(height: MySpacing.md),
              MyCampo(
                controller: _detalle,
                label: 'Detalle',
                hint: _ejemplos[_concepto],
                icon: Symbols.description,
              ),
              MyCampo(
                controller: _monto,
                label: 'Cuánto',
                hint: '15.000 · -15.000 para devolverle',
                icon: Symbols.payments,
                // `soloNumeros` filtra con `digitsOnly`, que se come el signo
                // mientras se tipea: el campo quedaba sin forma de cargar una
                // devolución.
                miles: true,
                negativos: true,
                validar: (v) {
                  final n = MilesFormatter.leer(v);
                  if (n == null || n == 0) return 'Escribí un monto distinto de cero';
                  return null;
                },
              ),
              MyBotonAccion(label: 'Agregar cargo', icon: Symbols.add, onPressed: _agregar),
            ],
          ),
        ),
        const Divider(height: MySpacing.xl),
        Text('Cargados', style: MyType.headlineSm),
        const SizedBox(height: MySpacing.xs),
        if (cargos.isEmpty)
          Text('Todavía no tiene cargos.', style: MyType.bodyMd.copyWith(color: MyColors.secondary))
        else
          for (final c in cargos) _Cargo(cargo: c),
      ],
    );
  }
}

class _Cargo extends ConsumerWidget {
  const _Cargo({required this.cargo});

  final CargoComercio cargo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = cargo;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MySpacing.xs),
      child: Row(
        children: [
          Icon(
            switch (c.concepto) {
              'publicidad' => Symbols.campaign,
              'ajuste' => Symbols.tune,
              _ => Symbols.card_membership,
            },
            color: MyColors.secondary,
          ),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.detalle, style: MyType.labelMd, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(
                  '${Formato.fechaCorta(c.fecha)}'
                  // Un negativo no es un descuento: hay que poder distinguirlo
                  // de un ojo, o la lista se lee como si se le cobrara todo.
                  '${c.monto < 0 ? ' · se le devuelve' : ''}'
                  '${c.liquidado ? ' · ya liquidado' : ''}',
                  style: MyType.bodySm.copyWith(color: MyColors.secondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: MySpacing.xs),
          Text(
            Formato.pesos(c.monto),
            style: MyType.labelLg.copyWith(color: c.monto < 0 ? MyColors.tertiary : null),
          ),
          if (!c.liquidado)
            IconButton(
              tooltip: 'Borrar',
              icon: Icon(Symbols.delete, size: 20, color: MyColors.error),
              // La lista es un stream: si la liquidación se cerró desde otro
              // dispositivo y el evento no llegó, el botón todavía está acá y
              // la base rebota el borrado. Sin mostrar el error el toque no
              // hacía nada y no se entendía por qué.
              onPressed: () async {
                try {
                  await ref.read(liquidacionesRepositoryProvider).borrarCargo(c.id);
                } catch (e) {
                  if (context.mounted) mostrarError(context, e);
                }
              },
            ),
        ],
      ),
    );
  }
}
