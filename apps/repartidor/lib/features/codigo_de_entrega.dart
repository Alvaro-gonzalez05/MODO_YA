import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_ui/my_ui.dart';

/// Los cuatro números que dicta el cliente, con teclado propio: el del celular
/// tapaba media pantalla y con una mano no se llega.
///
/// Al cuarto se confirma solo. Si no es, tiembla y se borra.
class CodigoDeEntrega extends StatefulWidget {
  const CodigoDeEntrega({super.key, required this.confirmar});

  /// Devuelve si la base lo aceptó.
  final Future<bool> Function(String codigo) confirmar;

  @override
  State<CodigoDeEntrega> createState() => _CodigoDeEntregaState();
}

class _CodigoDeEntregaState extends State<CodigoDeEntrega> with SingleTickerProviderStateMixin {
  late final _temblor = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  var _codigo = '';
  var _mal = false;
  var _probando = false;

  @override
  void dispose() {
    _temblor.dispose();
    super.dispose();
  }

  Future<void> _tocar(String tecla) async {
    if (_probando) return;
    HapticFeedback.selectionClick();
    setState(() {
      _mal = false;
      if (tecla == 'borrar') {
        _codigo = _codigo.isEmpty ? '' : _codigo.substring(0, _codigo.length - 1);
      } else {
        _codigo += tecla;
      }
      _probando = _codigo.length == 4;
    });
    if (!_probando) return;
    final bien = await widget.confirmar(_codigo);
    if (!mounted || bien) return;
    HapticFeedback.heavyImpact();
    setState(() => _mal = true);
    if (!MediaQuery.disableAnimationsOf(context)) await _temblor.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _codigo = '';
      _probando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.sizeOf(context).height < 700 ? 50.0 : 60.0;
    return Column(
      children: [
        const SizedBox(height: MySpacing.md),
        Semantics(
          label: 'Código: ${_codigo.isEmpty ? 'vacío' : _codigo.split('').join(' ')}',
          liveRegion: true,
          excludeSemantics: true,
          child: AnimatedBuilder(
            animation: _temblor,
            builder: (_, hijo) => Transform.translate(
              offset: Offset(sin(_temblor.value * pi * 6) * 9 * (1 - _temblor.value), 0),
              child: hijo,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 4; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 58,
                    height: 66,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _mal
                          ? MyColors.errorContainer
                          : i < _codigo.length
                              ? MyColors.primaryFixed
                              : MyColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        width: 2,
                        color: _mal
                            ? MyColors.error
                            : i == _codigo.length
                                ? MyColors.onSurface
                                : i < _codigo.length
                                    ? MyColors.primary
                                    : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      i < _codigo.length ? _codigo[i] : '',
                      style: MyType.displayLg.copyWith(
                        height: 1,
                        color: _mal ? MyColors.onErrorContainer : MyColors.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 26,
          child: _probando && !_mal
              ? const Center(child: SizedBox(width: 120, child: LinearProgressIndicator(minHeight: 3)))
              : null,
        ),
        for (final fila in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', 'borrar'],
        ])
          Row(
            children: [
              for (final t in fila)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: t.isEmpty
                        ? SizedBox(height: alto)
                        : TextButton(
                            onPressed: _probando || (t == 'borrar' && _codigo.isEmpty) ? null : () => _tocar(t),
                            style: TextButton.styleFrom(
                              minimumSize: Size.fromHeight(alto),
                              backgroundColor: t == 'borrar' ? null : MyColors.surfaceContainer,
                              foregroundColor: MyColors.onSurface,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            ),
                            child: t == 'borrar'
                                ? const Icon(Symbols.backspace, semanticLabel: 'Borrar')
                                : Text(t, style: MyType.headlineLg.copyWith(height: 1)),
                          ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
