import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'piezas.dart';

/// Cómo se muestra cada pregunta del formulario de la landing. Las que no
/// están acá se muestran con la clave tal cual; las de `null` no se muestran.
const _rotulos = <String, String?>{
  'rubro': 'Rubro',
  'responsable': 'Responsable',
  'direccion': 'Dirección',
  'horario': 'Horario',
  'uso': 'Quiere',
  'delivery': 'Delivery propio',
  'instagram': 'Instagram',
  'vehiculo': 'Vehículo',
  'zona': 'Zona',
  'documentacion': 'Documentación',
  'disponibilidad': 'Disponibilidad',
  'comentarios': 'Comentarios',
  'acepta_contacto': null,
  'mayor_y_contacto': null,
};

/// Los que se anotaron en la web y nadie contactó todavía, en renglones. Si no
/// hay ninguno no ocupa lugar.
class QuierenSumarse extends ConsumerWidget {
  const QuierenSumarse({super.key, required this.tipo});

  final TipoPreinscripcion tipo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todas = (ref.watch(preinscripcionesProvider).value ?? const <Preinscripcion>[])
        .where((p) => p.tipo == tipo)
        .toList();
    if (todas.isEmpty) return const SizedBox.shrink();
    final pendientes = todas.where((p) => p.estado == EstadoPreinscripcion.pendiente).toList();
    final atendidas = todas.length - pendientes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pendientes.isNotEmpty) ...[
          TituloPanel('Quieren sumarse', cuantos: pendientes.length, arriba: 0),
          ListaPanel(
            children: [
              for (final p in pendientes)
                FilaPanel(
                  icono: Symbols.language,
                  titulo: p.nombre,
                  detalle: 'Se anotó en la web ${Formato.haceCuanto(p.creadoEn)}',
                  onTap: () => mostrarPreinscripcion(context, p),
                ),
            ],
          ),
        ],
        if (atendidas > 0)
          Align(
            alignment: Alignment.centerLeft,
            child: MyBoton(
              label: atendidas == 1 ? 'Ver el que ya contactaste' : 'Ver los $atendidas que ya contactaste',
              tipo: MyBotonTipo.texto,
              onPressed: () => mostrarHojaLateral(
                context,
                titulo: 'Se anotaron en la web',
                builder: (_) => _Atendidas(tipo: tipo),
              ),
            ),
          ),
        const SizedBox(height: MySpacing.md),
      ],
    );
  }
}

class _Atendidas extends ConsumerWidget {
  const _Atendidas({required this.tipo});

  final TipoPreinscripcion tipo;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in ref.watch(preinscripcionesProvider).value ?? const <Preinscripcion>[])
            if (p.tipo == tipo && p.estado != EstadoPreinscripcion.pendiente) ...[
              _Tarjeta(p: p),
              const SizedBox(height: MySpacing.sm),
            ],
        ],
      );
}

/// Uno que se anotó en la web: sus datos, escribirle y sumarlo.
Future<void> mostrarPreinscripcion(BuildContext context, Preinscripcion p) => mostrarHojaLateral(
      context,
      titulo: p.tipo == TipoPreinscripcion.local ? 'Quiere sumar su local' : 'Quiere ser rider',
      builder: (_) => _EnVivo(p: p),
    );

/// Con el estado al día: marcarla desde acá la cambia sin cerrar la hoja.
class _EnVivo extends ConsumerWidget {
  const _EnVivo({required this.p});

  final Preinscripcion p;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _Tarjeta(p: ref.watch(preinscripcionesProvider).value?.where((x) => x.id == p.id).firstOrNull ?? p);
}

class _Tarjeta extends ConsumerStatefulWidget {
  const _Tarjeta({required this.p});

  final Preinscripcion p;

  @override
  ConsumerState<_Tarjeta> createState() => _TarjetaState();
}

class _TarjetaState extends ConsumerState<_Tarjeta> {
  var _trabajando = false;

  Preinscripcion get p => widget.p;

  Future<void> _marcar(EstadoPreinscripcion estado) async {
    setState(() => _trabajando = true);
    try {
      await ref.read(preinscripcionesRepositoryProvider).marcar(p.id, estado);
      ref.invalidate(preinscripcionesProvider);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  void _whatsapp() => escribirPorWhatsApp(
        context,
        p.whatsapp,
        p.tipo == TipoPreinscripcion.local
            ? '¡Hola! Te escribimos de MODO YA por la pre-inscripción de ${p.nombre}.'
            : '¡Hola ${p.nombre.split(' ').first}! Te escribimos de MODO YA por tu pre-inscripción como rider.',
      );

  /// Al alta con lo que ya escribió en la web, para no volver a tipearlo.
  void _sumar() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(p.tipo == TipoPreinscripcion.local ? '/admin/locales/nuevo' : '/admin/riders/nuevo', extra: p);
  }

  @override
  Widget build(BuildContext context) {
    final detalle = [
      for (final MapEntry(:key, :value) in p.datos.entries)
        if (!_rotulos.containsKey(key) || _rotulos[key] != null) (_rotulos[key] ?? key, value),
    ];
    final pendiente = p.estado == EstadoPreinscripcion.pendiente;

    return MyCard(
      padding: const EdgeInsets.all(MySpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MyAvatar(nombre: p.nombre, size: 40),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nombre, style: MyType.headlineSm),
                    Text(
                      [p.whatsapp, ?p.email, Formato.haceCuanto(p.creadoEn)].join(' · '),
                      style: MyType.bodySm.copyWith(color: MyColors.secondary),
                    ),
                  ],
                ),
              ),
              if (!pendiente)
                MyBadge(
                  p.estado.label,
                  tone: p.estado == EstadoPreinscripcion.contactada ? MyBadgeTone.success : MyBadgeTone.neutral,
                ),
            ],
          ),
          if (detalle.isNotEmpty) ...[
            const SizedBox(height: MySpacing.sm),
            for (final (rotulo, valor) in detalle)
              Padding(
                padding: const EdgeInsets.only(bottom: MySpacing.xxs),
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '$rotulo: ', style: MyType.labelMd.copyWith(color: MyColors.secondary)),
                    TextSpan(text: valor, style: MyType.bodySm),
                  ]),
                ),
              ),
          ],
          const SizedBox(height: MySpacing.sm),
          if (p.estado != EstadoPreinscripcion.descartada) ...[
            MyBoton(label: 'Sumarlo a MODO YA', icon: Symbols.add, onPressed: _sumar),
            const SizedBox(height: MySpacing.xs),
          ],
          Wrap(
            alignment: WrapAlignment.start,
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              if (pendiente) ...[
                MyBoton(
                  label: 'Descartar',
                  icon: Symbols.block,
                  tipo: MyBotonTipo.texto,
                  onPressed: _trabajando ? null : () => _marcar(EstadoPreinscripcion.descartada),
                ),
                MyBoton(
                  label: 'WhatsApp',
                  icon: Symbols.chat,
                  tipo: MyBotonTipo.secundario,
                  onPressed: _whatsapp,
                ),
                MyBoton(
                  label: 'Ya lo contacté',
                  icon: Symbols.check,
                  tipo: MyBotonTipo.secundario,
                  onPressed: _trabajando ? null : () => _marcar(EstadoPreinscripcion.contactada),
                ),
              ] else ...[
                MyBoton(
                  label: 'WhatsApp',
                  icon: Symbols.chat,
                  tipo: MyBotonTipo.texto,
                  onPressed: _whatsapp,
                ),
                MyBoton(
                  label: 'Volver a pendiente',
                  icon: Symbols.undo,
                  tipo: MyBotonTipo.texto,
                  onPressed: _trabajando ? null : () => _marcar(EstadoPreinscripcion.pendiente),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
