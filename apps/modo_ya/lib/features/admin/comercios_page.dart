import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/credenciales.dart';
import 'liquidaciones_page.dart';
import 'piezas.dart';
import 'preinscripciones.dart';

/// Lo que le falta a un local para poder vender. Vacía = está listo.
///
/// Sin horarios la base no lo deja abrir (0082), y nada en el panel lo decía:
/// tres locales dados de alta llevaban semanas sin poder vender.
List<String> loQueLeFalta(Comercio c, EstadoDeLocal? estado) => [
      if (estado != null && !estado.conHorarios) 'Horarios',
      if (estado != null && estado.productos == 0) 'Productos',
      if (!c.direccion.tieneCoordenadas) 'Ubicación en el mapa',
    ];

/// La ficha de un local encima de lo que se esté mirando.
Future<void> mostrarFichaLocal(BuildContext context, String comercioId) => mostrarHojaLateral(
      context,
      titulo: 'Local',
      builder: (_) => _FichaLocal(comercioId: comercioId),
    );

/// Locales: los que se quieren sumar arriba, y los que ya están, con lo que le
/// falta a cada uno para vender.
class AdminComerciosPage extends ConsumerStatefulWidget {
  const AdminComerciosPage({super.key});

  @override
  ConsumerState<AdminComerciosPage> createState() => _AdminComerciosPageState();
}

class _AdminComerciosPageState extends ConsumerState<AdminComerciosPage> {
  var _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final comercios = ref.watch(todosLosComerciosProvider);
    final estados = ref.watch(estadoDeLocalesProvider).value ?? const <String, EstadoDeLocal>{};
    final cuantos = comercios.value?.length;

    return MyPagina(
      rotulo: cuantos == null ? 'Malargüe' : (cuantos == 1 ? '1 local' : '$cuantos locales'),
      titulo: 'Locales',
      anchoMaximo: 1200,
      onRefresh: () => ref.refresh(todosLosComerciosProvider.future),
      children: [
        const QuierenSumarse(tipo: TipoPreinscripcion.local),
        MyAsync(
          valor: comercios,
          onReintentar: () => ref.invalidate(todosLosComerciosProvider),
          datos: (todos) {
            final q = _busqueda.trim().toLowerCase();
            final lista = todos
                .where((c) => q.isEmpty || '${c.nombre} ${c.rubro} ${c.direccion.calle} ${c.telefono}'.toLowerCase().contains(q))
                .toList()
              ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Con pocos se encuentra mirando.
                if (todos.length > 8) ...[
                  MyBuscador(hint: 'Buscar un local', onChanged: (t) => setState(() => _busqueda = t)),
                  const SizedBox(height: MySpacing.sm),
                ],
                if (lista.isEmpty)
                  MyEmptyState(
                    icon: Symbols.storefront,
                    title: todos.isEmpty ? 'Todavía no hay locales' : 'Ninguno coincide',
                    message: todos.isEmpty ? 'Sumá el primero con el botón de abajo.' : 'Probá con otra parte del nombre.',
                  )
                else
                  ListaPanel(
                    children: [
                      for (final c in lista)
                        FilaPanel(
                          iniciales: c.nombre,
                          titulo: c.nombre,
                          detalle: c.rubro,
                          alerta: switch (c.aprobacion) {
                            _ when !c.aprobacion.puedeOperar => c.aprobacion.label,
                            _ when loQueLeFalta(c, estados[c.id]).isNotEmpty => 'No puede vender todavía',
                            _ => null,
                          },
                          derecha: _Punto(c.abierto ? 'Abierto' : 'Cerrado', prendido: c.abierto),
                          onTap: () => mostrarFichaLocal(context, c.id),
                        ),
                    ],
                  ),
                const SizedBox(height: MySpacing.lg),
                MyBotonAccion(
                  label: 'Sumar un local',
                  icon: Symbols.add,
                  onPressed: () async => context.go('/admin/locales/nuevo'),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// "● Abierto". Se lee de lejos y no compite con el nombre.
class _Punto extends StatelessWidget {
  const _Punto(this.texto, {required this.prendido});

  final String texto;
  final bool prendido;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: prendido ? MyColors.success : MyColors.outlineVariant, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(texto, style: MyType.labelMd.copyWith(color: prendido ? MyColors.success : MyColors.secondary)),
        ],
      );
}

/// Ficha del local. Lee el local del provider para reflejar los cambios al
/// instante.
class _FichaLocal extends ConsumerWidget {
  const _FichaLocal({required this.comercioId});

  final String comercioId;

  Future<void> _cambiar(BuildContext context, WidgetRef ref, Comercio c, EstadoAprobacion estado) async {
    String? motivo;
    // Suspender y no aprobar son las dos decisiones que dejan a alguien afuera:
    // las dos piden el motivo, porque después hay que poder explicarlo.
    final dejaAfuera = estado == EstadoAprobacion.suspendido || estado == EstadoAprobacion.rechazado;
    if (dejaAfuera) {
      final suspende = estado == EstadoAprobacion.suspendido;
      motivo = await pedirTexto(
        context,
        titulo: suspende ? 'Suspender ${c.nombre}' : 'No aprobar ${c.nombre}',
        label: 'Motivo (queda en su ficha)',
        aceptar: suspende ? 'Suspender' : 'No aprobar',
      );
      if (motivo == null) return;
    }
    try {
      await ref.read(comerciosRepositoryProvider).cambiarAprobacion(c.id, estado, motivo: motivo);
      ref.invalidate(todosLosComerciosProvider);
      ref.invalidate(estadoDeLocalesProvider);
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  Future<void> _acordar(BuildContext context, WidgetRef ref, Comercio c, CadaCuanto cada) async {
    try {
      await ref.read(panelRepositoryProvider).acordar(c.id, cada);
      ref.invalidate(acuerdosDePagoProvider);
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(todosLosComerciosProvider).value?.where((x) => x.id == comercioId).firstOrNull;
    if (c == null) return const SizedBox();
    final estado = ref.watch(estadoDeLocalesProvider).value?[c.id];
    final cada = ref.watch(acuerdosDePagoProvider).value?[c.id] ?? CadaCuanto.semana;
    final operando = c.aprobacion.puedeOperar;
    final falta = loQueLeFalta(c, estado);
    final cerradas = (ref.watch(historialLiquidacionesProvider).value ?? const <Liquidacion>[])
        .where((l) => l.esComercio && l.titularId == c.id)
        .take(6)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabeceraFicha(
          c.nombre,
          detalle: '${c.rubro} · ${!operando ? c.aprobacion.label : c.abierto ? 'abierto ahora' : 'cerrado ahora'}',
        ),
        if (!operando)
          CartelUrgente(
            icono: Symbols.block,
            titulo: switch (c.aprobacion) {
              EstadoAprobacion.pendiente => 'Espera que lo apruebes',
              EstadoAprobacion.rechazado => 'No se aprobó',
              _ => 'Está suspendido',
            },
            detalle: estado?.motivo ?? 'Mientras tanto no puede vender ni pedir riders.',
          ),
        BotonesDeContacto(telefono: c.telefono),
        TituloPanel(falta.isEmpty ? 'Listo para vender' : 'Le falta para vender', arriba: MySpacing.sm),
        for (final (que, bien, detalle) in [
          ('Horarios', estado?.conHorarios, null),
          ('Productos', estado == null ? null : estado.productos > 0, estado == null ? null : '${estado.productos}'),
          ('Ubicación', c.direccion.tieneCoordenadas, c.direccion.calle),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MySpacing.xxs),
            child: Row(
              children: [
                Icon(
                  bien == null ? Symbols.pending : (bien ? Symbols.check_circle : Symbols.error),
                  fill: 1,
                  size: 22,
                  color: bien == null ? MyColors.outline : (bien ? MyColors.success : MyColors.error),
                ),
                const SizedBox(width: MySpacing.xs),
                Text(que, style: MyType.labelLg),
                if (detalle != null) ...[
                  const SizedBox(width: MySpacing.xs),
                  Expanded(
                    child: Text(
                      detalle,
                      style: MyType.bodySm.copyWith(color: MyColors.secondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        if (operando && falta.isNotEmpty && c.telefono.isNotEmpty) ...[
          const SizedBox(height: MySpacing.xs),
          MyBoton(
            label: 'Avisarle qué le falta',
            icon: Symbols.chat,
            onPressed: () => escribirPorWhatsApp(
              context,
              c.telefono,
              '¡Hola! Te escribimos de MODO YA. Para que ${c.nombre} pueda empezar a vender te falta cargar: '
              '${falta.join(', ').toLowerCase()}. Entrás a la app con tu cuenta y lo cargás desde Mi local y Menú. '
              'Cualquier cosa avisanos y te damos una mano.',
            ),
          ),
        ],
        const TituloPanel('Le pagás cada'),
        Wrap(
          spacing: MySpacing.xs,
          children: [
            for (final x in CadaCuanto.values)
              MyChip(x.rotulo, selected: x == cada, onTap: () => _acordar(context, ref, c, x)),
          ],
        ),
        const SizedBox(height: MySpacing.xs),
        Align(
          alignment: Alignment.centerLeft,
          child: MyBoton(
            label: 'Cobrarle o devolverle algo',
            icon: Symbols.receipt,
            tipo: MyBotonTipo.texto,
            onPressed: () => mostrarCargos(context, ref, c.id, c.nombre),
          ),
        ),
        if (cerradas.isNotEmpty) ...[
          const TituloPanel('Lo que ya le pagaste', arriba: MySpacing.md),
          for (final l in cerradas) FilaDeCerrada(liquidacion: l),
        ],
        const TituloPanel('Su cuenta'),
        DatosDeAcceso(comercioId: c.id, nombre: c.nombre, telefono: c.telefono),
        const SizedBox(height: MySpacing.sm),
        if (operando)
          Align(
            alignment: Alignment.centerLeft,
            child: MyBoton(
              label: 'Suspender cuenta',
              icon: Symbols.block,
              tipo: MyBotonTipo.peligro,
              onPressed: () => _cambiar(context, ref, c, EstadoAprobacion.suspendido),
            ),
          )
        else
          Wrap(
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              MyBoton(
                label: c.aprobacion == EstadoAprobacion.pendiente ? 'Aprobar y habilitar' : 'Reactivar cuenta',
                icon: Symbols.verified,
                onPressed: () => _cambiar(context, ref, c, EstadoAprobacion.aprobado),
              ),
              if (c.aprobacion == EstadoAprobacion.pendiente)
                MyBoton(
                  label: 'No aprobar',
                  icon: Symbols.do_not_disturb_on,
                  tipo: MyBotonTipo.peligro,
                  onPressed: () => _cambiar(context, ref, c, EstadoAprobacion.rechazado),
                ),
            ],
          ),
      ],
    );
  }
}
