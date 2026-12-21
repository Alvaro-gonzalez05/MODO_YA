import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/cambiar_password.dart';
import '../../comun/eliminar_cuenta.dart';
import '../../comun/formulario_emergente.dart';
import '../../comun/menu_usuario.dart';
import 'carrito.dart';
import 'direcciones_page.dart';

/// Cuenta del cliente: datos, direcciones y seguridad.
class CuentaClientePage extends ConsumerWidget {
  const CuentaClientePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sesionProvider);
    final direcciones = ref.watch(direccionesProvider).value ?? const <DireccionCliente>[];
    final elegida = ref.watch(direccionActualProvider);

    if (context.esMovil) return _CuentaEnElCelular(sesion: s, direccion: elegida);

    final datosPerfil = Row(
      children: [
        const MyIconoCaja(Symbols.person, tamano: 64, circular: true),
        const SizedBox(width: MySpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.nombre, style: MyType.headlineMd),
              if (s.email != null) Text(s.email!, style: MyType.bodyMd.copyWith(color: MyColors.secondary)),
              if (s.telefono != null) Text(s.telefono!, style: MyType.bodyMd.copyWith(color: MyColors.secondary)),
            ],
          ),
        ),
        MyBoton(
          label: 'Editar',
          icon: Symbols.edit,
          tipo: MyBotonTipo.secundario,
          onPressed: () => editarMisDatos(context, ref, s),
        ),
      ],
    );
    final perfil = MyCard(child: datosPerfil);
    final misDirecciones = MyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Direcciones', style: MyType.headlineSm)),
              MyBoton(
                label: 'Administrar',
                icon: Symbols.home_pin,
                tipo: MyBotonTipo.secundario,
                onPressed: () => context.go('/cliente/direcciones'),
              ),
            ],
          ),
          const SizedBox(height: MySpacing.sm),
          if (direcciones.isEmpty)
            Text('Todavía no guardaste ninguna.', style: MyType.bodyMd.copyWith(color: MyColors.secondary))
          else
            for (final d in direcciones)
              // Tocar una la elige para los pedidos, como en "Mis direcciones":
              // antes era una lista para mirar y había que ir a otra pantalla.
              InkWell(
                borderRadius: BorderRadius.circular(MyRadius.md),
                onTap: () => ref.read(direccionElegidaProvider.notifier).elegir(d.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: MySpacing.xs, horizontal: MySpacing.xxs),
                  child: Row(
                    children: [
                      Icon(iconoDeAlias(d.alias), size: 20, color: MyColors.secondary),
                      const SizedBox(width: MySpacing.xs),
                      Expanded(
                        child: Text(
                          '${d.alias} · ${d.calle}',
                          style: d.id == elegida?.id ? MyType.labelLg : MyType.bodyMd,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (d.predeterminada) ...[
                        const SizedBox(width: MySpacing.xs),
                        const MyBadge('Principal', tone: MyBadgeTone.info),
                      ],
                      const SizedBox(width: MySpacing.xs),
                      Icon(
                        d.id == elegida?.id ? Symbols.radio_button_checked : Symbols.radio_button_unchecked,
                        size: 20,
                        color: d.id == elegida?.id ? MyColors.primary : MyColors.outline,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );

    final sinResolver = ref.watch(reclamosSinResolverProvider);
    final reclamos = MyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Reclamos', style: MyType.headlineSm)),
              if (sinResolver > 0)
                MyBadge(
                  sinResolver == 1 ? '1 sin resolver' : '$sinResolver sin resolver',
                  tone: MyBadgeTone.ember,
                  dot: true,
                ),
            ],
          ),
          const SizedBox(height: MySpacing.xxs),
          Text(
            'Si un pedido no llegó, llegó mal o te cobraron algo que no corresponde, '
            'contanos y te contestamos.',
            style: MyType.bodySm.copyWith(color: MyColors.secondary),
          ),
          const SizedBox(height: MySpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: MyBoton(
              label: 'Ver mis reclamos',
              icon: Symbols.support_agent,
              tipo: MyBotonTipo.secundario,
              onPressed: () => context.go('/cliente/cuenta/reclamos'),
            ),
          ),
        ],
      ),
    );

    final seguridad = MyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Seguridad', style: MyType.headlineSm),
          const SizedBox(height: MySpacing.md),
          Wrap(
            spacing: MySpacing.xs,
            runSpacing: MySpacing.xs,
            children: [
              MyBoton(
                label: 'Cambiar contraseña',
                icon: Symbols.key,
                tipo: MyBotonTipo.oscuro,
                onPressed: () => mostrarCambiarPassword(context, ref),
              ),
              MyBoton(
                label: 'Cerrar sesión',
                icon: Symbols.logout,
                tipo: MyBotonTipo.peligro,
                onPressed: () => cerrarSesion(context, ref),
              ),
            ],
          ),
          const SizedBox(height: MySpacing.sm),
          // Más chico que los otros dos a propósito: tiene que estar a mano
          // (lo exigen las tiendas) pero no al lado de "Cerrar sesión" con el
          // mismo peso, donde se toca sin querer.
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => eliminarMiCuenta(context, ref),
              icon: Icon(Symbols.person_remove, size: 18, color: MyColors.error),
              label: Text('Eliminar mi cuenta', style: MyType.labelMd.copyWith(color: MyColors.error)),
            ),
          ),
        ],
      ),
    );

    const espacio = SizedBox(height: MySpacing.md);
    return MyPagina(
      rotulo: 'Configuración',
      titulo: 'Mi cuenta',
      anchoMaximo: 1080,
      children: [
        perfil,
        espacio,
        const _TarjetaPlus(),
        espacio,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: misDirecciones),
            const SizedBox(width: MySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [reclamos, espacio, seguridad],
              ),
            ),
          ],
        ),
      ],
    );
  }

}

/// Lo de siempre, en renglones: en el celular las tarjetas con un botón
/// adentro hacían una pantalla larguísima para seis accesos.
class _CuentaEnElCelular extends ConsumerWidget {
  const _CuentaEnElCelular({required this.sesion, required this.direccion});

  final Sesion sesion;
  final DireccionCliente? direccion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = sesion;
    final d = direccion;
    final sinResolver = ref.watch(reclamosSinResolverProvider);
    final gris = MyType.bodySm.copyWith(color: MyColors.secondary);

    return MyPagina(
      titulo: 'Mi cuenta',
      children: [
        Row(
          children: [
            MyAvatar(nombre: s.nombre, size: 64),
            const SizedBox(width: MySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.nombre, style: MyType.headlineMd, maxLines: 1, overflow: TextOverflow.ellipsis),
                  // Con puntos y no en dos renglones: un mail largo se partía
                  // en mitad de la palabra.
                  if (s.email != null) Text(s.email!, style: gris, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (s.telefono != null) Text(s.telefono!, style: gris),
                ],
              ),
            ),
            const SizedBox(width: MySpacing.xs),
            MyCircleIconButton(
              icon: Symbols.edit,
              background: MyColors.surfaceContainer,
              shadows: const [],
              onTap: () => editarMisDatos(context, ref, s),
            ),
          ],
        ),
        const SizedBox(height: MySpacing.lg),
        MyCard(
          color: MyColors.primaryFixed,
          shadows: const [],
          padding: const EdgeInsets.all(MySpacing.md),
          onTap: () => d == null ? context.go('/cliente/direcciones') : mostrarElegirDireccion(context),
          child: Row(
            children: [
              Icon(
                d == null ? Symbols.add_location : iconoDeAlias(d.alias),
                color: MyColors.onPrimaryFixed,
                fill: 1,
              ),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Entregar en', style: MyType.bodySm.copyWith(color: MyColors.onPrimaryFixedVariant)),
                    Text(
                      d == null ? 'Agregá tu dirección' : '${d.alias} · ${d.calle}',
                      style: MyType.labelLg.copyWith(color: MyColors.onPrimaryFixed),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Symbols.chevron_right, color: MyColors.onPrimaryFixed),
            ],
          ),
        ),
        const SizedBox(height: MySpacing.sm),
        const _TarjetaPlus(),
        const SizedBox(height: MySpacing.sm),
        _Renglon(Symbols.receipt_long, 'Mis pedidos', () => context.go('/cliente/pedidos')),
        _Renglon(Symbols.sports_motorsports, 'Mis mandados', () => context.go('/cliente/mandados')),
        _Renglon(Symbols.home_pin, 'Mis direcciones', () => context.go('/cliente/direcciones')),
        _Renglon(
          Symbols.support_agent,
          'Mis reclamos',
          () => context.go('/cliente/cuenta/reclamos'),
          aviso: sinResolver == 0 ? null : '$sinResolver sin resolver',
        ),
        _Renglon(Symbols.key, 'Cambiar contraseña', () => mostrarCambiarPassword(context, ref)),
        const SizedBox(height: MySpacing.md),
        const MySelectorTema(),
        const SizedBox(height: MySpacing.xl),
        OutlinedButton.icon(
          onPressed: () => cerrarSesion(context, ref),
          icon: const Icon(Symbols.logout, size: 20),
          label: const Text('Cerrar sesión'),
        ),
        const SizedBox(height: MySpacing.xs),
        // Más chico y aparte a propósito: tiene que estar a mano (lo exigen las
        // tiendas) pero no al lado de "Cerrar sesión" con el mismo peso, donde
        // se toca sin querer.
        Center(
          child: TextButton.icon(
            onPressed: () => eliminarMiCuenta(context, ref),
            icon: Icon(Symbols.person_remove, size: 18, color: MyColors.error),
            label: Text('Eliminar mi cuenta', style: MyType.labelMd.copyWith(color: MyColors.error)),
          ),
        ),
      ],
    );
  }
}

class _Renglon extends StatelessWidget {
  const _Renglon(this.icono, this.texto, this.onTap, {this.aviso});

  final IconData icono;
  final String texto;
  final VoidCallback onTap;
  final String? aviso;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: MyColors.outlineVariant))),
        child: Row(
          children: [
            Icon(icono, size: 24, color: MyColors.onSurface),
            const SizedBox(width: MySpacing.md),
            Expanded(child: Text(texto, style: MyType.labelLg)),
            if (aviso != null) ...[
              MyBadge(aviso!, tone: MyBadgeTone.ember, dot: true),
              const SizedBox(width: MySpacing.xs),
            ],
            Icon(Symbols.chevron_right, color: MyColors.outline),
          ],
        ),
      ),
    );
  }
}

class _TarjetaPlus extends ConsumerWidget {
  const _TarjetaPlus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plus = ref.watch(miPlusProvider).value;
    return MyCard(
      color: MyColors.dock,
      padding: const EdgeInsets.all(MySpacing.md),
      child: Row(
        children: [
          Icon(Symbols.local_shipping, color: MyColors.primary, fill: 1, size: 28),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MODO YA Plus', style: MyType.headlineSm.copyWith(color: MyColors.inverseOnSurface)),
                Text(
                  plus == null
                      ? 'Envío gratis en los locales adheridos'
                      : plus.activo
                          ? 'Activo hasta el ${Formato.fechaCorta(plus.hasta!)}'
                          : 'Envío gratis en los locales adheridos por ${Formato.pesos(plus.precio)} al mes',
                  style: MyType.bodySm.copyWith(color: MyColors.inverseOnSurface.withValues(alpha: 0.72)),
                ),
              ],
            ),
          ),
          const SizedBox(width: MySpacing.sm),
          MyBoton(
            label: plus?.activo ?? false ? 'Ver' : 'Quiero',
            onPressed: () => context.go('/cliente/plus'),
          ),
        ],
      ),
    );
  }
}

/// Formulario emergente para cambiar nombre y telefono.
Future<void> editarMisDatos(BuildContext context, WidgetRef ref, Sesion s) async {
  final nombre = TextEditingController(text: s.nombre);
  final telefono = TextEditingController(text: s.telefono);
  final form = GlobalKey<FormState>();

  await mostrarFormularioEmergente(
    context,
    titulo: 'Mis datos',
    builder: (h) => Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MyCampo(controller: nombre, label: 'Nombre y apellido', icon: Symbols.person),
          MyCampo(controller: telefono, label: 'Teléfono', icon: Symbols.call, keyboard: TextInputType.phone),
          const SizedBox(height: MySpacing.xs),
          MyBotonAccion(
            label: 'Guardar',
            onPressed: () async {
              if (!form.currentState!.validate()) return;
              try {
                final db = Backend.db;
                // Perfil y ficha de cliente: los locales ven el nombre del
                // cliente copiado en cada pedido nuevo desde `clientes`.
                await db
                    .from('perfiles')
                    .update({'nombre': nombre.text.trim(), 'telefono': telefono.text.trim()})
                    .eq('id', s.usuarioId);
                await db
                    .from('clientes')
                    .update({'nombre': nombre.text.trim(), 'telefono': telefono.text.trim()})
                    .eq('perfil_id', s.usuarioId);
                ref.invalidate(sesionActualProvider);
                if (h.mounted) Navigator.pop(h);
              } catch (e) {
                if (h.mounted) mostrarError(h, traducirError(e));
              }
            },
          ),
        ],
      ),
    ),
  );
  nombre.dispose();
  telefono.dispose();
}
