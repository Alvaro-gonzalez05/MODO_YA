import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';
import 'package:url_launcher/url_launcher.dart';

// Las piezas con las que se arma todo el panel de la administración. Son pocas
// a propósito: Carolina entra a resolver algo, y si cada pantalla se lee igual
// que la anterior no tiene que aprenderse ninguna.

/// Un renglón de cualquier lista: qué es, una línea de detalle y algo a la
/// derecha. Tocarlo abre lo suyo encima.
class FilaPanel extends StatelessWidget {
  const FilaPanel({
    super.key,
    required this.titulo,
    this.detalle,
    this.icono,
    this.iniciales,
    this.alerta,
    this.derecha,
    this.onTap,
    this.tono = MyBadgeTone.ember,
  });

  final String titulo;
  final String? detalle;
  final IconData? icono;

  /// Un nombre del que se muestran las iniciales, si no va [icono].
  final String? iniciales;

  /// Lo que está mal, en rojo y en lugar del [detalle].
  final String? alerta;
  final Widget? derecha;
  final VoidCallback? onTap;

  /// El color de la caja del icono.
  final MyBadgeTone tono;

  static String _iniciales(String nombre) =>
      nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();

  @override
  Widget build(BuildContext context) {
    final (fondo, tinta) = switch (tono) {
      MyBadgeTone.danger => (MyColors.errorContainer, MyColors.onErrorContainer),
      MyBadgeTone.success => (MyColors.successContainer, MyColors.onSuccessContainer),
      MyBadgeTone.neutral => (MyColors.surfaceContainerHigh, MyColors.secondary),
      _ => (MyColors.primaryFixed, MyColors.onPrimaryFixed),
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MyRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MySpacing.sm),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(15)),
              child: icono != null
                  ? Icon(icono, size: 23, color: tinta)
                  : Text(_iniciales(iniciales ?? titulo), style: MyType.labelLg.copyWith(color: tinta)),
            ),
            const SizedBox(width: MySpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: MyType.labelLg.copyWith(fontSize: 16), maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (alerta ?? detalle case final texto?)
                    Text(
                      texto,
                      style: MyType.bodySm.copyWith(color: alerta == null ? MyColors.secondary : MyColors.error),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (derecha != null) ...[const SizedBox(width: MySpacing.xs), derecha!],
            if (onTap != null) Icon(Symbols.chevron_right, color: MyColors.outline),
          ],
        ),
      ),
    );
  }
}

/// Una lista de [FilaPanel] con su línea entre medio. En la compu, en dos
/// columnas: los renglones son cortos y a lo ancho quedaba todo separado.
class ListaPanel extends StatelessWidget {
  const ListaPanel({super.key, required this.children, this.dosColumnas = true});

  final List<Widget> children;
  final bool dosColumnas;

  @override
  Widget build(BuildContext context) {
    Widget columna(Iterable<Widget> filas) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, f) in filas.indexed) ...[
              if (i > 0) Divider(height: 1, color: MyColors.outlineVariant),
              f,
            ],
          ],
        );
    if (!dosColumnas || !context.esEscritorio || children.length < 2) return columna(children);
    final mitad = (children.length / 2).ceil();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: columna(children.take(mitad))),
        const SizedBox(width: MySpacing.xl),
        Expanded(child: columna(children.skip(mitad))),
      ],
    );
  }
}

/// "Para resolver  4".
class TituloPanel extends StatelessWidget {
  const TituloPanel(this.texto, {super.key, this.cuantos, this.arriba = MySpacing.xl});

  final String texto;
  final int? cuantos;
  final double arriba;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: arriba, bottom: MySpacing.xs),
        child: Row(
          children: [
            Expanded(child: Text(texto, style: MyType.headlineSm)),
            if (cuantos != null) Text('$cuantos', style: MyType.labelLg.copyWith(color: MyColors.secondary)),
          ],
        ),
      );
}

/// Verde y corto: no hay nada que hacer.
class TodoBien extends StatelessWidget {
  const TodoBien(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(MySpacing.md),
        decoration: BoxDecoration(color: MyColors.successContainer, borderRadius: BorderRadius.circular(MyRadius.card)),
        child: Row(
          children: [
            Icon(Symbols.task_alt, fill: 1, color: MyColors.onSuccessContainer),
            const SizedBox(width: MySpacing.sm),
            Expanded(child: Text(texto, style: MyType.labelLg.copyWith(color: MyColors.onSuccessContainer))),
          ],
        ),
      );
}

/// Rojo: algo con el tiempo corriendo, o que salió mal, y qué hacer.
class CartelUrgente extends StatelessWidget {
  const CartelUrgente({super.key, required this.titulo, required this.detalle, this.icono = Symbols.error, this.botones = const []});

  final String titulo;
  final String detalle;
  final IconData icono;
  final List<Widget> botones;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(MySpacing.md),
        decoration: BoxDecoration(color: MyColors.errorContainer, borderRadius: BorderRadius.circular(MyRadius.card)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icono, size: 30, color: MyColors.onErrorContainer),
                const SizedBox(width: MySpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: MyType.headlineSm.copyWith(color: MyColors.onErrorContainer)),
                      Text(detalle, style: MyType.bodySm.copyWith(color: MyColors.onErrorContainer)),
                    ],
                  ),
                ),
              ],
            ),
            if (botones.isNotEmpty) ...[
              const SizedBox(height: MySpacing.sm),
              Wrap(spacing: MySpacing.xs, runSpacing: MySpacing.xs, children: botones),
            ],
          ],
        ),
      );
}

/// "Vendió ........ $312.000".
class DatoPanel extends StatelessWidget {
  const DatoPanel(this.rotulo, this.valor, {super.key});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: MySpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(rotulo, style: MyType.bodyMd.copyWith(color: MyColors.secondary)),
            const SizedBox(width: MySpacing.md),
            Expanded(child: Text(valor, style: MyType.labelLg, textAlign: TextAlign.right)),
          ],
        ),
      );
}

/// El encabezado de cualquier ficha.
class CabeceraFicha extends StatelessWidget {
  const CabeceraFicha(this.titulo, {super.key, this.detalle});

  final String titulo;
  final String? detalle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: MySpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: MyType.headlineMd),
            if (detalle != null) Text(detalle!, style: MyType.bodyMd.copyWith(color: MyColors.secondary)),
          ],
        ),
      );
}

/// Llama a [telefono]. En una compu sin con qué llamar, copia el número: es lo
/// que igual habría que hacer a mano.
Future<void> llamar(BuildContext context, String telefono) async {
  final numero = telefono.replaceAll(RegExp(r'[^0-9+]'), '');
  var ok = false;
  try {
    ok = await launchUrl(Uri(scheme: 'tel', path: numero));
  } catch (_) {
    // Sin app de teléfono el plugin tira en vez de devolver false.
  }
  if (ok) return;
  await Clipboard.setData(ClipboardData(text: numero));
  if (context.mounted) mostrarAviso(context, 'Copiamos el número: $telefono');
}

Future<void> escribirPorWhatsApp(BuildContext context, String telefono, [String mensaje = '']) async {
  final destino = Formato.whatsapp(telefono);
  if (destino.isEmpty) {
    mostrarError(context, 'El teléfono "$telefono" no parece completo.');
    return;
  }
  await launchUrl(
    Uri.parse('https://wa.me/$destino${mensaje.isEmpty ? '' : '?text=${Uri.encodeComponent(mensaje)}'}'),
    mode: LaunchMode.externalApplication,
  );
}

/// "Llamar" y "WhatsApp", uno al lado del otro. Antes el teléfono era un texto
/// que había que copiar.
class BotonesDeContacto extends StatelessWidget {
  const BotonesDeContacto({super.key, required this.telefono, this.mensaje = ''});

  final String telefono;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    if (telefono.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MySpacing.xs),
      child: Wrap(
        spacing: MySpacing.xs,
        runSpacing: MySpacing.xs,
        children: [
          MyBoton(
            label: 'Llamar',
            icon: Symbols.call,
            tipo: MyBotonTipo.secundario,
            onPressed: () => llamar(context, telefono),
          ),
          MyBoton(
            label: 'WhatsApp',
            icon: Symbols.chat,
            tipo: MyBotonTipo.secundario,
            onPressed: () => escribirPorWhatsApp(context, telefono, mensaje),
          ),
        ],
      ),
    );
  }
}
