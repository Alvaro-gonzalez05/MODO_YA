import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'pantalla_acceso.dart';

/// Registro de clientes. Locales y riders no se registran solos: los da de
/// alta la administracion.
class RegistroPage extends ConsumerStatefulWidget {
  const RegistroPage({super.key});

  @override
  ConsumerState<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends ConsumerState<RegistroPage> {
  final _formDatos = GlobalKey<FormState>();
  final _formClave = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repetir = TextEditingController();

  /// Lo ultimo que salio mal, arriba del boton. El aviso flotante se iba solo
  /// a los tres segundos y aparecia en el borde de arriba de la pantalla:
  /// quien tocaba "Crear cuenta" al pie del formulario no llegaba a verlo y
  /// quedaba convencido de que el boton no hacia nada.
  String? _error;
  int _paso = 1;
  bool _registrando = false;

  /// Hasta el primer intento no se marca nada en rojo: molesta que el campo se
  /// queje mientras todavia se esta escribiendo.
  var _autovalidarDatos = AutovalidateMode.disabled;
  var _autovalidarClave = AutovalidateMode.disabled;

  @override
  void dispose() {
    for (final c in [_nombre, _telefono, _email, _password, _repetir]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validarPaso() {
    final form = (_paso == 1 ? _formDatos : _formClave).currentState;
    final valido = form?.validate() ?? false;
    setState(() {
      if (_paso == 1) {
        _autovalidarDatos = AutovalidateMode.onUserInteraction;
      } else {
        _autovalidarClave = AutovalidateMode.onUserInteraction;
      }
      _error = valido
          ? null
          : 'Revisá los datos marcados en rojo y volvé a intentar.';
    });
    return valido;
  }

  Future<void> _siguiente() async {
    if (_paso != 1 || !_validarPaso()) return;
    FocusScope.of(context).unfocus();
    setState(() => _paso = 2);
  }

  void _volver() {
    if (_registrando) return;
    FocusScope.of(context).unfocus();
    if (_paso == 1) {
      context.go('/entrar');
    } else {
      setState(() {
        _paso = 1;
        _error = null;
      });
    }
  }

  Future<void> _registrar() async {
    if (_paso != 2 || _registrando || !_validarPaso()) return;
    FocusScope.of(context).unfocus();
    setState(() => _registrando = true);
    try {
      final entro = await ref
          .read(authRepositoryProvider)
          .registrarCliente(
            nombre: _nombre.text,
            telefono: _telefono.text,
            email: _email.text,
            password: _password.text,
          );
      if (!mounted || entro) return;

      // El proyecto pide confirmar el email antes de la primera entrada.
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Revisá tu email'),
          content: Text(
            'Te mandamos un mail a ${_email.text.trim()} para confirmar la cuenta. '
            'Después de confirmarla vas a poder entrar.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      if (mounted) context.go('/entrar');
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _registrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final duracion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _volver();
      },
      child: PantallaAcceso(
        bajada: 'Creá tu cuenta y pedí lo que quieras',
        volver: _registrando ? null : _volver,
        contenido: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _paso == 1 ? 'Tus datos' : 'Tu contraseña',
                style: MyType.headlineLg,
              ),
              const SizedBox(height: MySpacing.sm),
              Text(
                'Paso $_paso de 2',
                style: MyType.bodySm.copyWith(color: colores.onSurfaceVariant),
              ),
              const SizedBox(height: MySpacing.xs),
              Row(
                children: [
                  for (var numero = 1; numero <= 2; numero++) ...[
                    if (numero > 1) const SizedBox(width: MySpacing.xs),
                    Expanded(
                      child: AnimatedContainer(
                        duration: duracion,
                        height: 4,
                        decoration: BoxDecoration(
                          color: numero <= _paso
                              ? colores.primary
                              : colores.outlineVariant,
                          borderRadius: BorderRadius.circular(MyRadius.full),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: MySpacing.lg),
              // Los controladores conservan los datos al volver de un paso al
              // anterior; solo se valida el formulario que se está mostrando.
              TweenAnimationBuilder<double>(
                key: ValueKey(_paso),
                tween: Tween(begin: 0, end: 1),
                duration: duracion,
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset((1 - t) * (_paso == 2 ? 18 : -18), 0),
                    child: child,
                  ),
                ),
                child: _paso == 1 ? _datos() : _clave(),
              ),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(MySpacing.sm),
                  decoration: BoxDecoration(
                    color: colores.errorContainer,
                    borderRadius: BorderRadius.circular(MyRadius.lg),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Symbols.error, color: colores.error),
                      const SizedBox(width: MySpacing.sm),
                      Expanded(
                        child: Text(
                          _error!,
                          style: MyType.bodySm.copyWith(
                            color: colores.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MySpacing.xs),
              ],
              MyBotonAccion(
                key: ValueKey('boton-$_paso'),
                label: _paso == 1 ? 'Continuar' : 'Crear cuenta',
                onPressed: _paso == 1 ? _siguiente : _registrar,
                inverso: true,
              ),
            ],
          ),
        ),
        pie: TextButton(
          onPressed: _registrando ? null : () => context.go('/entrar'),
          child: const Text('¿Ya tenés cuenta? Entrá'),
        ),
      ),
    );
  }

  Widget _datos() => Form(
    key: _formDatos,
    autovalidateMode: _autovalidarDatos,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MyCampo(
          controller: _nombre,
          label: 'Nombre y apellido',
          icon: Symbols.person,
          autofill: const [AutofillHints.name],
          accion: TextInputAction.next,
          compacto: true,
        ),
        MyCampo(
          controller: _telefono,
          label: 'Teléfono',
          hint: '260 ...',
          icon: Symbols.call,
          keyboard: TextInputType.phone,
          autofill: const [AutofillHints.telephoneNumber],
          accion: TextInputAction.next,
          compacto: true,
          validar: (t) => t.replaceAll(RegExp(r'\D'), '').length < 8
              ? 'Poné un teléfono donde te puedan llamar'
              : null,
        ),
        MyCampo(
          controller: _email,
          label: 'Email',
          hint: 'tu@email.com',
          icon: Symbols.mail,
          keyboard: TextInputType.emailAddress,
          autofill: const [AutofillHints.email],
          accion: TextInputAction.done,
          onSubmit: (_) => _siguiente(),
          compacto: true,
          validar: (t) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(t)
              ? null
              : 'Ese email no es válido',
        ),
      ],
    ),
  );

  Widget _clave() => Form(
    key: _formClave,
    autovalidateMode: _autovalidarClave,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MyCampo(
          controller: _password,
          label: 'Contraseña',
          hint: 'Mínimo 8 caracteres',
          icon: Symbols.lock,
          ocultar: true,
          autofill: const [AutofillHints.newPassword],
          accion: TextInputAction.next,
          compacto: true,
          validar: (t) => t.length < 8 ? 'Mínimo 8 caracteres' : null,
        ),
        MyCampo(
          controller: _repetir,
          label: 'Repetí la contraseña',
          icon: Symbols.lock,
          ocultar: true,
          accion: TextInputAction.done,
          onSubmit: (_) => _registrar(),
          compacto: true,
          validar: (t) => t != _password.text ? 'No coincide' : null,
        ),
      ],
    ),
  );
}
