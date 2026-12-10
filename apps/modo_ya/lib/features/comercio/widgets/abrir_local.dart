import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

/// Le pide al local que abra cuando entra a la app en horario con el local
/// cerrado. Abrir es a mano a propósito (0082): el horario solo no alcanza
/// para que le entren pedidos, alguien tiene que estar atendiendo.
class AbrirLocalAlEntrar extends ConsumerStatefulWidget {
  const AbrirLocalAlEntrar({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AbrirLocalAlEntrar> createState() => _AbrirLocalAlEntrarState();
}

class _AbrirLocalAlEntrarState extends ConsumerState<AbrirLocalAlEntrar> {
  bool _mostrando = false;

  @override
  void initState() {
    super.initState();
    // fireImmediately: el local ya puede estar cargado al llegar acá, y un
    // `ref.listen` común no avisaría del valor que ya estaba.
    ref.listenManual(comercioActualProvider, fireImmediately: true, (antes, ahora) {
      final c = ahora.value;
      if (c == null || _mostrando) return;
      if (!debeAbrir(c, antes?.value)) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => _mostrar(c));
    });
  }

  Future<void> _mostrar(Comercio c) async {
    if (!mounted || _mostrando) return;
    _mostrando = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AbrirLocalDialog(comercio: c),
    );
    _mostrando = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Si hay que pedirle que abra. No se insiste si recién estaba abierto (lo
/// pausó a mano) o si ya estaba cerrado en horario (ya se lo pidió y dijo que
/// no): solo al entrar y cuando empieza el turno con la app abierta.
bool debeAbrir(Comercio c, Comercio? antes) {
  if (c.aceptaPedidos || !c.enHorario || !c.aprobacion.puedeOperar) return false;
  if (antes == null) return true;
  return !antes.aceptaPedidos && !antes.enHorario;
}

class _AbrirLocalDialog extends ConsumerStatefulWidget {
  const _AbrirLocalDialog({required this.comercio});

  final Comercio comercio;

  @override
  ConsumerState<_AbrirLocalDialog> createState() => _AbrirLocalDialogState();
}

class _AbrirLocalDialogState extends ConsumerState<_AbrirLocalDialog> {
  bool _abriendo = false;
  bool _abierto = false;
  String? _error;

  Future<void> _abrir() async {
    setState(() {
      _abriendo = true;
      _error = null;
    });
    try {
      await ref.read(comerciosRepositoryProvider).actualizar(widget.comercio.id, aceptaPedidos: true);
      ref.invalidate(comercioActualProvider);
      if (!mounted) return;
      setState(() => _abierto = true);
      // Que alcance a ver el verde antes de que se cierre.
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = traducirError(e).mensaje);
    } finally {
      if (mounted) setState(() => _abriendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fondo = _abierto ? MyColors.success : MyColors.error;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(MySpacing.xl),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(MySpacing.xl),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(MyRadius.hero)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Icon(
                _abierto ? Symbols.check_circle : Symbols.storefront,
                key: ValueKey(_abierto),
                size: 72,
                color: Colors.white,
                fill: 1,
              ),
            ),
            const SizedBox(height: MySpacing.md),
            Text(
              _abierto ? '¡Tu local está abierto!' : 'Tu local está cerrado',
              textAlign: TextAlign.center,
              style: MyType.headlineMd.copyWith(color: Colors.white),
            ),
            const SizedBox(height: MySpacing.xs),
            Text(
              _abierto
                  ? 'Ya te pueden pedir. Se cierra solo cuando termina tu horario.'
                  : 'Estás en tu horario, pero los clientes no te ven hasta que lo abras.',
              textAlign: TextAlign.center,
              style: MyType.bodyMd.copyWith(color: Colors.white),
            ),
            if (_error != null) ...[
              const SizedBox(height: MySpacing.md),
              Text(_error!, textAlign: TextAlign.center, style: MyType.labelMd.copyWith(color: Colors.white)),
            ],
            if (!_abierto) ...[
              const SizedBox(height: MySpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _abriendo ? null : _abrir,
                  style: FilledButton.styleFrom(
                    backgroundColor: MyColors.success,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: MyColors.success.withValues(alpha: 0.6),
                    disabledForegroundColor: Colors.white,
                    minimumSize: const Size(0, 56),
                    shape: const StadiumBorder(),
                    side: const BorderSide(color: Colors.white, width: 2),
                    textStyle: MyType.labelLg,
                  ),
                  icon: _abriendo
                      ? const SizedBox.square(
                          dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Symbols.lock_open),
                  label: const Text('Abrir mi local'),
                ),
              ),
              const SizedBox(height: MySpacing.xs),
              TextButton(
                onPressed: _abriendo ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Ahora no'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
