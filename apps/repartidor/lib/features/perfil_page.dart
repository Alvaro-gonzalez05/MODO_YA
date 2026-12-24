import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'documentacion_page.dart';
import 'ubicacion.dart';

/// Perfil del rider (B1).
class PerfilPage extends ConsumerWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rider = ref.watch(repartidorActualProvider).value;
    final s = ref.watch(sesionProvider);
    final reclamosAbiertos =
        (ref.watch(reclamosProvider).value ?? const <Reclamo>[]).where((r) => !r.estado.esCerrado).length;

    final titulo = MyType.headlineMd;

    Widget opcion(IconData icono, String que, {String? bajada, required VoidCallback onTap}) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 21,
            backgroundColor: MyColors.surfaceContainer,
            child: Icon(icono, size: 22, color: MyColors.onSurface),
          ),
          title: Text(que, style: MyType.labelLg.copyWith(fontSize: 15)),
          subtitle: bajada == null
              ? null
              : Text(bajada, style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant)),
          trailing: const Icon(Symbols.chevron_right),
          onTap: onTap,
        );

    return MyPantallaAmarilla(
      conDock: true,
      anchoMaximo: 720,
      cabecera: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MyTituloAmarillo(
            titulo: rider?.nombre ?? s.nombre,
            bajada: rider == null
                ? null
                : '${rider.vehiculo.label} · ${rider.reputacion.toStringAsFixed(1).replaceAll('.', ',')} de reputación '
                    '· ${rider.viajesCompletados} viajes',
          ),
          if (rider != null && !rider.aprobacion.puedeOperar) ...[
            const SizedBox(height: MySpacing.xs),
            MyBadge(rider.aprobacion.label, tone: MyBadgeTone.danger),
          ],
        ],
      ),
      onRefresh: () async {
        ref.invalidate(documentosExigidosProvider);
        ref.invalidate(documentacionProvider);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tus papeles', style: titulo),
          const SizedBox(height: MySpacing.xxs),
          const MisPapeles(),
          const SizedBox(height: MySpacing.xl),
          Text('Tu cuenta', style: titulo),
          Text(
            [?s.email, ?rider?.telefono].where((x) => x.isNotEmpty).join(' · '),
            style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant),
          ),
          opcion(
            Symbols.support_agent,
            'Mis reclamos',
            bajada: reclamosAbiertos == 0
                ? 'Contanos si algo salió mal'
                : 'Tenés $reclamosAbiertos esperando respuesta',
            onTap: () => context.go('/perfil/reclamos'),
          ),
          opcion(Symbols.lock, 'Cambiar contraseña', onTap: () => _cambiarPassword(context, ref)),
          opcion(Symbols.logout, 'Cerrar sesión', onTap: () => _salir(ref, rider)),
          const SizedBox(height: MySpacing.md),
          const MySelectorTema(),
          const SizedBox(height: MySpacing.md),
          Text(
            'Tu ubicación se comparte únicamente mientras estás conectado.',
            style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  /// Al salir se desconecta: un rider sin sesion no puede quedar recibiendo
  /// ofertas.
  Future<void> _salir(WidgetRef ref, Repartidor? rider) async {
    try {
      if (rider?.conectado ?? false) {
        await ref.read(repartidoresRepositoryProvider).setConectado(false);
      }
    } catch (_) {}
    ref.read(ubicacionRiderProvider.notifier).parar();
    await ref.read(authRepositoryProvider).salir();
  }

  Future<void> _cambiarPassword(BuildContext context, WidgetRef ref) async {
    final nueva = TextEditingController();
    final form = GlobalKey<FormState>();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (h) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(h).bottom),
        child: Form(
          key: form,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(MySpacing.screenEdge),
            children: [
              Text('Cambiar contraseña', style: MyType.headlineMd),
              const SizedBox(height: MySpacing.md),
              MyCampo(
                controller: nueva,
                label: 'Nueva contraseña',
                ocultar: true,
                validar: (t) => t.length < 8 ? 'Mínimo 8 caracteres' : null,
              ),
              MyBotonAccion(
                label: 'Guardar',
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  try {
                    await ref.read(authRepositoryProvider).cambiarPassword(nueva.text);
                    if (h.mounted) Navigator.pop(h);
                  } catch (e) {
                    if (h.mounted) mostrarError(h, e);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    nueva.dispose();
  }
}
