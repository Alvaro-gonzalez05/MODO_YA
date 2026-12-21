import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'pantalla_acceso.dart';

/// Entrada unica para clientes, locales y administracion. A donde lleva cada
/// uno lo decide el router segun el rol de la cuenta.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    try {
      await ref
          .read(authRepositoryProvider)
          .entrar(_email.text, _password.text);
      // No hace falta navegar: el router escucha la sesion y redirige.
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _olvide() async {
    final email = await pedirTexto(
      context,
      titulo: '¿Olvidaste tu contraseña?',
      label: 'Tu email',
      aceptar: 'Mandarme el link',
      inicial: _email.text.trim(),
      ayuda:
          'Te mandamos un link para elegir una contraseña nueva. '
          'Si tenés un local o sos rider, pedile una nueva a la administración.',
    );
    if (email == null || email.trim().isEmpty || !mounted) return;
    if (AuthRepository.esUsuarioGenerado(email)) {
      // Ese usuario no tiene casilla: el mail no le llegaría a nadie.
      mostrarError(
        context,
        'Ese usuario es de un local o un rider: pedile una contraseña nueva a la administración.',
      );
      return;
    }
    try {
      await ref.read(authRepositoryProvider).recuperarPassword(email);
      if (!mounted) return;
      // Mismo mensaje exista o no la cuenta: decir "no hay ninguna cuenta con
      // ese email" le serviría a cualquiera para averiguar quién usa MODO YA.
      await mostrarExito(
        context,
        titulo: 'Revisá tu email',
        mensaje:
            'Si hay una cuenta con ${email.trim()}, te llega un link para elegir una '
            'contraseña nueva. Mirá también en spam.',
        icono: Symbols.mark_email_read,
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tamano = MediaQuery.sizeOf(context);
    final compacto = tamano.height < 720 || tamano.width < 400;
    final colores = Theme.of(context).colorScheme;
    return PantallaAcceso(
      bajada: 'Delivery rápido, simple y local',
      contenido: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Entrá a tu cuenta', style: MyType.headlineLg),
              SizedBox(height: compacto ? MySpacing.md : MySpacing.xl),
              MyCampo(
                controller: _email,
                label: 'Email',
                hint: 'tu@email.com',
                icon: Symbols.mail,
                keyboard: TextInputType.emailAddress,
                autofill: const [AutofillHints.email],
                accion: TextInputAction.next,
                compacto: compacto,
              ),
              MyCampo(
                controller: _password,
                label: 'Contraseña',
                icon: Symbols.lock,
                ocultar: true,
                autofill: const [AutofillHints.password],
                accion: TextInputAction.done,
                onSubmit: (_) => _entrar(),
                compacto: compacto,
              ),
              if (!compacto) const SizedBox(height: MySpacing.xs),
              MyBotonAccion(label: 'Entrar', onPressed: _entrar, inverso: true),
              if (Entorno.correoActivo)
                TextButton(
                  onPressed: _olvide,
                  child: const Text('¿Olvidaste tu contraseña?'),
                ),
              const SizedBox(height: MySpacing.sm),
              OutlinedButton(
                onPressed: () => context.go('/registro'),
                child: const Text('Crear una cuenta para pedir'),
              ),
            ],
          ),
        ),
      ),
      pie: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: MySpacing.md),
          const SizedBox(height: MySpacing.xxs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Symbols.storefront,
                size: 20,
                color: colores.onSurfaceVariant,
              ),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Text(
                  '¿Tenés un local o sos rider? La administración te da tu cuenta. '
                  'Los riders usan MODO YA Rider.',
                  style: MyType.bodySm.copyWith(
                    color: colores.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
