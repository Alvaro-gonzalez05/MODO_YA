import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'widgets/foto_producto.dart';

/// Editor del menú del local: secciones, productos, fotos y disponibilidad.
/// En la PC los productos van de a tres con la foto grande arriba; en el
/// celular, en lista.
///
/// Arriba, cuántos productos no tienen foto, y en cada uno un "Agregá foto"
/// que la sube sin abrir el formulario: un menú con fotos se pide mucho más, y
/// antes la foto quedaba escondida dentro de "editar producto".
class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comercioId = ref.watch(sesionProvider).comercioId;
    if (comercioId == null) return const SizedBox.shrink();
    final menu = ref.watch(menuDeComercioProvider(comercioId));

    Future<void> seccion([SeccionMenu? editar]) async {
      final nombre = await pedirTexto(
        context,
        titulo: editar == null ? 'Nueva sección' : 'Renombrar sección',
        label: 'Ej: Pizzas, Empanadas, Bebidas',
        aceptar: 'Guardar',
        inicial: editar?.nombre,
      );
      if (nombre == null) return;
      try {
        await ref.read(catalogoRepositoryProvider).guardarSeccion(
              comercioId: comercioId,
              nombre: nombre,
              id: editar?.id,
              orden: editar?.orden ?? (menu.value?.secciones.length ?? 0),
            );
        ref.invalidate(menuDeComercioProvider(comercioId));
      } catch (e) {
        if (context.mounted) mostrarError(context, e);
      }
    }

    Future<void> borrarSeccion(SeccionMenu s) async {
      final ok = await confirmar(
        context,
        titulo: 'Borrar "${s.nombre}"',
        mensaje: 'Los productos de la sección no se borran: quedan "sin sección".',
        aceptar: 'Borrar',
        peligroso: true,
      );
      if (!ok) return;
      try {
        await ref.read(catalogoRepositoryProvider).borrarSeccion(s.id);
        ref.invalidate(menuDeComercioProvider(comercioId));
      } catch (e) {
        if (context.mounted) mostrarError(context, e);
      }
    }

    final total = menu.value?.productos.length ?? 0;
    final sinStock = menu.value?.productos.where((p) => !p.disponible).length ?? 0;

    return MyPagina(
      rotulo: 'Catálogo',
      titulo: 'Menú',
      bajada: total == 0
          ? 'Lo que ven los clientes cuando entran a tu local'
          : '$total productos${sinStock > 0 ? ' · $sinStock sin stock' : ''}',
      onRefresh: () => ref.refresh(menuDeComercioProvider(comercioId).future),
      acciones: [
        MyBoton(
          label: 'Promociones',
          icon: Symbols.sell,
          tipo: MyBotonTipo.secundario,
          onPressed: () => context.go('/local/menu/promociones'),
        ),
        MyBoton(label: 'Nueva sección', icon: Symbols.playlist_add, tipo: MyBotonTipo.secundario, onPressed: seccion),
        MyBoton(label: 'Nuevo producto', icon: Symbols.add, onPressed: () => context.go('/local/menu/producto')),
      ],
      children: [
        MyAsync(
          valor: menu,
          onReintentar: () => ref.invalidate(menuDeComercioProvider(comercioId)),
          datos: (m) {
            if (m.productos.isEmpty && m.secciones.isEmpty) {
              return MyCard(
                child: MyEmptyState(
                  icon: Symbols.menu_book,
                  title: 'Tu menú está vacío',
                  message: 'Creá secciones (Pizzas, Bebidas…) y cargá tus productos con foto. '
                      'Es lo que ven los clientes cuando entran a tu local.',
                  action: MyBoton(label: 'Cargar el primer producto', icon: Symbols.add, onPressed: () => context.go('/local/menu/producto')),
                ),
              );
            }

            Widget bloque(SeccionMenu? s, List<Producto> productos) => Padding(
                  padding: const EdgeInsets.only(bottom: MySpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(children: [
                                TextSpan(text: s?.nombre ?? 'Sin sección', style: MyType.headlineMd),
                                TextSpan(text: '  ${productos.length}', style: MyType.labelLg.copyWith(color: MyColors.secondary)),
                              ]),
                            ),
                          ),
                          if (s != null)
                            PopupMenuButton<int>(
                              tooltip: 'Opciones de la sección',
                              icon: Icon(Symbols.more_horiz, color: MyColors.secondary),
                              onSelected: (v) => v == 0 ? seccion(s) : borrarSeccion(s),
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 0, child: Text('Renombrar')),
                                PopupMenuItem(value: 1, child: Text('Borrar sección')),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: MySpacing.sm),
                      if (productos.isEmpty)
                        Text('Sin productos todavía.', style: MyType.bodySm.copyWith(color: MyColors.secondary))
                      else if (context.esMovil)
                        for (final p in productos) ...[_FilaProducto(producto: p), const SizedBox(height: MySpacing.xs)]
                      else
                        MyGrilla(
                          anchoMinimo: 220,
                          maxColumnas: 3,
                          children: [for (final p in productos) _TarjetaProducto(producto: p)],
                        ),
                    ],
                  ),
                );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (m.productos.isNotEmpty) ...[
                  _AvisoFotos(
                    conFoto: m.productos.where((p) => p.fotoUrl != null).length,
                    total: m.productos.length,
                  ),
                  const SizedBox(height: MySpacing.xl),
                ],
                for (final s in m.secciones) bloque(s, m.deSeccion(s.id)),
                if (m.sinSeccion.isNotEmpty) bloque(null, m.sinSeccion),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Disponible extends StatelessWidget {
  const _Disponible({required this.producto});

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(producto.disponible ? 'Hay' : 'Sin stock', style: MyType.labelMd.copyWith(color: MyColors.secondary)),
        const SizedBox(width: MySpacing.xxs),
        _SoloSwitch(producto: producto),
      ],
    );
  }
}

String _detalle(Producto p) => [
      if (p.tienePersonalizacion) '${p.opciones.length} ${p.opciones.length == 1 ? 'opción' : 'opciones'}',
    ].join(' · ');

class _TarjetaProducto extends StatelessWidget {
  const _TarjetaProducto({required this.producto});

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final p = producto;
    return MyCard(
      padding: EdgeInsets.zero,
      onTap: () => context.go('/local/menu/producto', extra: p),
      child: Opacity(
        opacity: p.disponible ? 1 : 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FotoOAgregar(producto: p, alto: 150, radio: MyRadius.card),
            Padding(
              padding: const EdgeInsets.fromLTRB(MySpacing.md, MySpacing.sm, MySpacing.sm, MySpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.nombre, style: MyType.labelLg.copyWith(fontSize: 15), maxLines: 2, overflow: TextOverflow.ellipsis),
                  if ((p.descripcion ?? '').isNotEmpty)
                    Text(p.descripcion!, style: MyType.bodySm.copyWith(color: MyColors.secondary), maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(MySpacing.md, 0, MySpacing.xs, MySpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MyPrecio(
                          precio: Formato.pesos(p.precio),
                          precioLista: p.enPromocion ? Formato.pesos(p.precioLista!) : null,
                          descuento: p.descuento,
                          estilo: MyType.headlineSm.copyWith(color: MyColors.tertiary),
                        ),
                        if (_detalle(p).isNotEmpty) Text(_detalle(p), style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                      ],
                    ),
                  ),
                  _Disponible(producto: p),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaProducto extends StatelessWidget {
  const _FilaProducto({required this.producto});

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final p = producto;
    return MyCard(
      padding: const EdgeInsets.all(MySpacing.sm),
      onTap: () => context.go('/local/menu/producto', extra: p),
      child: Opacity(
        opacity: p.disponible ? 1 : 0.6,
        child: Row(
          children: [
            _FotoOAgregar(producto: p, ancho: 68, alto: 68),
            const SizedBox(width: MySpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.nombre, style: MyType.labelLg, maxLines: 2, overflow: TextOverflow.ellipsis),
                  MyPrecio(
                    precio: Formato.pesos(p.precio),
                    precioLista: p.enPromocion ? Formato.pesos(p.precioLista!) : null,
                    descuento: p.descuento,
                    estilo: MyType.headlineSm.copyWith(color: MyColors.tertiary),
                  ),
                  if (_detalle(p).isNotEmpty) Text(_detalle(p), style: MyType.bodySm.copyWith(color: MyColors.secondary)),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SoloSwitch(producto: p),
                Text(p.disponible ? 'Hay' : 'Sin stock', style: MyType.labelSm.copyWith(color: MyColors.secondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SoloSwitch extends ConsumerWidget {
  const _SoloSwitch({required this.producto});

  final Producto producto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MyInterruptor(
      valor: producto.disponible,
      onChanged: (v) async {
        try {
          await ref.read(catalogoRepositoryProvider).setDisponible(producto.id, v);
          ref.invalidate(menuDeComercioProvider(producto.comercioId));
        } catch (e) {
          if (context.mounted) mostrarError(context, e);
          rethrow;
        }
      },
    );
  }
}

/// "4 productos sin foto", con una barra de cuántos ya tienen.
class _AvisoFotos extends StatelessWidget {
  const _AvisoFotos({required this.conFoto, required this.total});

  final int conFoto;
  final int total;

  @override
  Widget build(BuildContext context) {
    final sin = total - conFoto;
    return MyCard(
      color: sin == 0 ? MyColors.successContainer : MyColors.primaryFixed,
      shadows: const [],
      padding: const EdgeInsets.all(MySpacing.md),
      child: Row(
        children: [
          Icon(
            sin == 0 ? Symbols.check_circle : Symbols.photo_camera,
            fill: 1,
            size: 28,
            color: sin == 0 ? MyColors.onSuccessContainer : MyColors.onPrimaryFixed,
          ),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  sin == 0 ? '¡Todo el menú tiene foto!' : '$sin ${sin == 1 ? 'producto' : 'productos'} sin foto',
                  style: MyType.labelLg.copyWith(color: sin == 0 ? MyColors.onSuccessContainer : MyColors.onPrimaryFixed),
                ),
                if (sin > 0) ...[
                  Text(
                    'Con foto se piden mucho más. Tocá "Agregá foto" en cada uno.',
                    style: MyType.bodySm.copyWith(color: MyColors.onPrimaryFixedVariant),
                  ),
                  const SizedBox(height: MySpacing.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(MyRadius.full),
                    child: LinearProgressIndicator(
                      value: conFoto / total,
                      minHeight: 8,
                      color: MyColors.onPrimaryFixed,
                      backgroundColor: MyColors.surfaceContainerLowest.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// La foto del producto o, si no tiene, un botón para subirla ahí mismo.
class _FotoOAgregar extends ConsumerStatefulWidget {
  const _FotoOAgregar({required this.producto, this.ancho, this.alto, this.radio = MyRadius.md});

  final Producto producto;
  final double? ancho;
  final double? alto;
  final double radio;

  @override
  ConsumerState<_FotoOAgregar> createState() => _FotoOAgregarState();
}

class _FotoOAgregarState extends ConsumerState<_FotoOAgregar> {
  var _subiendo = false;

  Future<void> _agregar() async {
    final foto = await elegirFotoDeProducto(context);
    if (foto == null || !mounted) return;
    setState(() => _subiendo = true);
    final p = widget.producto;
    try {
      await ref.read(catalogoRepositoryProvider).subirFoto(
            comercioId: p.comercioId,
            productoId: p.id,
            foto: foto.bytes,
            extension: foto.extension,
          );
      ref.invalidate(menuDeComercioProvider(p.comercioId));
      if (mounted) mostrarAviso(context, 'Foto agregada a ${p.nombre}');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.producto;
    if (p.fotoUrl != null) {
      return MyImagen(url: p.fotoUrl, ancho: widget.ancho, alto: widget.alto, radio: widget.radio, icono: Symbols.restaurant);
    }
    final chico = (widget.ancho ?? double.infinity) < 100;
    return SizedBox(
      width: widget.ancho,
      height: widget.alto,
      child: Material(
        color: MyColors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(widget.radio),
          side: BorderSide(color: MyColors.outlineVariant, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _subiendo ? null : _agregar,
          child: Center(
            child: _subiendo
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Symbols.add_a_photo, size: chico ? 22 : 28, color: MyColors.secondary),
                      const SizedBox(height: 2),
                      Text(
                        chico ? 'Agregá\nfoto' : 'Agregá foto',
                        textAlign: TextAlign.center,
                        style: (chico ? MyType.labelSm : MyType.labelLg).copyWith(color: MyColors.secondary, height: 1.1),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
