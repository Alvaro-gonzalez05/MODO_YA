import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/credenciales.dart';
import 'documentacion_rider.dart';
import 'hoja_de_liquidacion.dart';
import 'piezas.dart';
import 'preinscripciones.dart';
import 'solicitudes_rider.dart';

/// La ficha de un rider encima de lo que se esté mirando.
Future<void> mostrarFichaRider(BuildContext context, String riderId) => mostrarHojaLateral(
      context,
      titulo: 'Rider',
      builder: (_) => _FichaRider(riderId: riderId),
    );

/// Riders: primero los que están trabajando, y de cada uno si tiene los papeles.
class AdminRepartidoresPage extends ConsumerStatefulWidget {
  const AdminRepartidoresPage({super.key});

  @override
  ConsumerState<AdminRepartidoresPage> createState() => _AdminRepartidoresPageState();
}

class _AdminRepartidoresPageState extends ConsumerState<AdminRepartidoresPage> {
  var _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final riders = ref.watch(todosLosRepartidoresProvider);
    final documentos = ref.watch(documentacionProvider).value;
    final exigidos = ref.watch(documentosExigidosProvider).value ?? const <DocumentoExigido>[];
    final cuantos = riders.value?.length;

    /// Lo que hay que mirar de sus papeles, o null si está todo bien.
    String? papeles(Repartidor r) {
      if (documentos == null) return null;
      final suyos = documentos.where((d) => d.repartidorId == r.id);
      final porRevisar = suyos.where((d) => d.estado == EstadoAprobacion.pendiente).length;
      if (porRevisar > 0) return porRevisar == 1 ? '1 papel para revisar' : '$porRevisar papeles para revisar';
      if (suyos.isEmpty && exigidos.any((e) => e.vehiculo == r.vehiculo)) return 'No subió sus papeles';
      return null;
    }

    int orden(Repartidor r) => r.ocupado ? 0 : (r.conectado ? 1 : 2);

    return MyPagina(
      rotulo: cuantos == null ? 'Flota' : (cuantos == 1 ? '1 rider' : '$cuantos riders'),
      titulo: 'Riders',
      anchoMaximo: 1200,
      onRefresh: () => ref.refresh(todosLosRepartidoresProvider.future),
      children: [
        const SolicitudesPendientes(),
        const QuierenSumarse(tipo: TipoPreinscripcion.rider),
        MyAsync(
          valor: riders,
          onReintentar: () => ref.invalidate(todosLosRepartidoresProvider),
          datos: (todos) {
            final q = _busqueda.trim().toLowerCase();
            final lista = todos
                .where((r) => q.isEmpty || '${r.nombre} ${r.telefono} ${r.vehiculo.label}'.toLowerCase().contains(q))
                .toList()
              ..sort((a, b) {
                final o = orden(a).compareTo(orden(b));
                return o != 0 ? o : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
              });

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (todos.length > 8) ...[
                  MyBuscador(hint: 'Buscar un rider', onChanged: (t) => setState(() => _busqueda = t)),
                  const SizedBox(height: MySpacing.sm),
                ],
                if (lista.isEmpty)
                  MyEmptyState(
                    icon: Symbols.sports_motorsports,
                    title: todos.isEmpty ? 'Todavía no hay riders' : 'Ninguno coincide',
                    message: todos.isEmpty ? 'Sumá el primero con el botón de abajo.' : 'Probá con otra parte del nombre.',
                  )
                else
                  ListaPanel(
                    children: [
                      for (final r in lista)
                        FilaPanel(
                          iniciales: r.nombre,
                          titulo: r.nombre,
                          detalle: '${r.vehiculo.label} · ${r.viajesCompletados == 1 ? '1 viaje' : '${r.viajesCompletados} viajes'}',
                          alerta: r.aprobacion.puedeOperar ? papeles(r) : r.aprobacion.label,
                          derecha: _EstadoRider(rider: r),
                          onTap: () => mostrarFichaRider(context, r.id),
                        ),
                    ],
                  ),
                const SizedBox(height: MySpacing.lg),
                MyBotonAccion(
                  label: 'Sumar un rider',
                  icon: Symbols.add,
                  onPressed: () async => context.go('/admin/riders/nuevo'),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _EstadoRider extends StatelessWidget {
  const _EstadoRider({required this.rider});

  final Repartidor rider;

  @override
  Widget build(BuildContext context) {
    final (texto, color) = switch (rider) {
      Repartidor(ocupado: true) => ('En viaje', MyColors.primary),
      Repartidor(conectado: true) => ('Libre', MyColors.success),
      _ => ('Desconectado', MyColors.outlineVariant),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(
          texto,
          style: MyType.labelMd.copyWith(color: rider.conectado ? MyColors.onSurface : MyColors.secondary),
        ),
      ],
    );
  }
}

class _FichaRider extends ConsumerWidget {
  const _FichaRider({required this.riderId});

  final String riderId;

  Future<void> _cambiar(BuildContext context, WidgetRef ref, Repartidor r, EstadoAprobacion estado) async {
    // Suspender y no aprobar son las dos decisiones que el rider tiene que
    // poder entender: sin motivo no se mandan. Un solo `pedirTexto` para las
    // dos, que si no el segundo usaría el context después de un await.
    String? motivo;
    final suspende = estado == EstadoAprobacion.suspendido;
    if (suspende || estado == EstadoAprobacion.rechazado) {
      motivo = await pedirTexto(
        context,
        titulo: suspende ? 'Suspender a ${r.nombre}' : 'No aprobar a ${r.nombre}',
        label: 'Motivo (queda en su ficha)',
        aceptar: suspende ? 'Suspender' : 'No aprobar',
      );
      if (motivo == null) return;
    }
    try {
      await ref.read(repartidoresRepositoryProvider).cambiarAprobacion(r.id, estado, motivo: motivo);
      ref.invalidate(todosLosRepartidoresProvider);
      ref.invalidate(motivosDeRidersProvider);
    } catch (e) {
      if (context.mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(todosLosRepartidoresProvider).value?.where((x) => x.id == riderId).firstOrNull;
    if (r == null) return const SizedBox();
    final ubicacion = r.ubicacion;
    final operando = r.aprobacion.puedeOperar;
    final bajadas = (ref.watch(abandonosProvider(null)).value ?? const <AbandonoDeEnvio>[])
        .where((a) => a.repartidorId == r.id)
        .take(5)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabeceraFicha(
          r.nombre,
          detalle: [
            r.vehiculo.label,
            r.viajesCompletados == 1 ? '1 viaje' : '${r.viajesCompletados} viajes',
            if (r.reputacion > 0) '${r.reputacion.toStringAsFixed(1)} de reputación',
          ].join(' · '),
        ),
        if (!operando)
          CartelUrgente(
            icono: Symbols.block,
            titulo: switch (r.aprobacion) {
              EstadoAprobacion.pendiente => 'Espera que lo apruebes',
              EstadoAprobacion.rechazado => 'No se aprobó',
              _ => 'Está suspendido',
            },
            detalle: ref.watch(motivosDeRidersProvider).value?[r.id] ?? 'Mientras tanto no recibe envíos.',
          ),
        BotonesDeContacto(telefono: r.telefono),
        // Acá se decide si el rider puede trabajar, así que la documentación
        // tiene que estar a la vista: antes se aprobaba a ciegas.
        const SizedBox(height: MySpacing.sm),
        DocumentacionDelRider(rider: r),
        if (bajadas.isNotEmpty) ...[
          const TituloPanel('Se bajó de estos envíos', arriba: MySpacing.md),
          for (final a in bajadas)
            FilaPanel(
              icono: Symbols.person_off,
              titulo: a.comercioNombre ?? a.envioCodigo ?? 'Un envío',
              detalle: '${Formato.haceCuanto(a.cuando)} · ${a.motivo ?? 'No dijo por qué'}',
              derecha: a.yaCobrado
                  ? Text('Ya se le cobró', style: MyType.bodySm.copyWith(color: MyColors.secondary))
                  : MyBoton(
                      label: 'Cobrarle',
                      tipo: MyBotonTipo.secundario,
                      onPressed: () => cargarARider(
                        context,
                        ref,
                        r.id,
                        r.nombre,
                        envioId: a.envioId,
                        concepto: ConceptoCargoRider.abandono,
                        detalleSugerido: 'Se bajó del envío ${a.envioCodigo ?? ''}'.trim(),
                      ),
                    ),
            ),
        ],
        const TituloPanel('Plata', arriba: MySpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: MyBoton(
            label: 'Cobrarle o devolverle algo',
            icon: Symbols.receipt,
            tipo: MyBotonTipo.texto,
            onPressed: () => cargarARider(context, ref, r.id, r.nombre, concepto: ConceptoCargoRider.ajuste),
          ),
        ),
        if (ubicacion != null && ubicacion.tieneCoordenadas) ...[
          TituloPanel(
            'Dónde está',
            arriba: MySpacing.md,
          ),
          MyMapaVista(
            alto: 170,
            radio: MyRadius.lg,
            marcadores: [
              MyMarcador(
                punto: LatLng(ubicacion.lat!, ubicacion.lng!),
                icono: Symbols.sports_motorsports,
                color: r.ocupado ? MyColors.primary : MyColors.success,
              ),
            ],
          ),
          Text(
            r.ubicacionEn == null ? 'Sin fecha' : 'Lo último que supimos, ${Formato.haceCuanto(r.ubicacionEn!)}',
            style: MyType.bodySm.copyWith(color: MyColors.secondary),
          ),
        ],
        const TituloPanel('Su cuenta'),
        DatosDeAcceso(repartidorId: r.id, nombre: r.nombre, telefono: r.telefono),
        const SizedBox(height: MySpacing.sm),
        if (operando)
          Align(
            alignment: Alignment.centerLeft,
            child: MyBoton(
              label: 'Suspender cuenta',
              icon: Symbols.block,
              tipo: MyBotonTipo.peligro,
              onPressed: () => _cambiar(context, ref, r, EstadoAprobacion.suspendido),
            ),
          )
        else
          Wrap(
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              MyBoton(
                label: r.aprobacion == EstadoAprobacion.pendiente ? 'Aprobar y habilitar' : 'Reactivar cuenta',
                icon: Symbols.verified,
                onPressed: () => _cambiar(context, ref, r, EstadoAprobacion.aprobado),
              ),
              if (r.aprobacion == EstadoAprobacion.pendiente)
                MyBoton(
                  label: 'No aprobar',
                  icon: Symbols.person_off,
                  tipo: MyBotonTipo.peligro,
                  onPressed: () => _cambiar(context, ref, r, EstadoAprobacion.rechazado),
                ),
            ],
          ),
      ],
    );
  }
}
