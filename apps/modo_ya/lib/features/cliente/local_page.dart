import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'carrito.dart';
import 'comidas.dart';
import 'producto_sheet.dart';
import 'vuelo_al_carrito.dart';

/// Menú del local (D2). En el celular, lista con barra de pedido abajo; en la
/// PC, grilla con el pedido en un panel al costado.
class LocalPage extends ConsumerStatefulWidget {
  const LocalPage({super.key, required this.comercioId});

  final String comercioId;

  @override
  ConsumerState<LocalPage> createState() => _LocalPageState();
}

/// Lo que se va a pagar: productos más el envío, si ya se sabe cuánto sale.
///
/// Es orientativo, igual que [Carrito.subtotal]: el número que vale lo calcula
/// `crear_pedido` en el servidor.
int _totalConEnvio(Carrito carrito, CotizacionPedido? cot) => carrito.subtotal + (cot?.costoEnvio ?? 0);

class _LocalPageState extends ConsumerState<LocalPage> {
  String? _seccionId;

  /// La bolsa de la barra, que es a donde vuelan los platos.
  final _bolsa = GlobalKey();

  /// Lo que muestra la barra mientras hay platos en el aire: el pedido como
  /// estaba. Recién suma cuando el plato cae en la bolsa.
  Carrito? _visto;
  var _enElAire = 0;
  var _golpe = 0;

  /// Pregunta antes de vaciar un pedido de otro local. false: mejor no.
  Future<bool> _puedeDeEste(Comercio comercio) async {
    if (ref.read(carritoProvider.notifier).puedeAgregarDe(comercio)) return true;
    return confirmar(
      context,
      titulo: '¿Empezar un pedido nuevo?',
      mensaje: 'Tenés productos de ${ref.read(carritoProvider).comercio?.nombre}. '
          'Un pedido es de un solo local: si seguís, se vacía el carrito.',
      aceptar: 'Vaciar y seguir',
    );
  }

  /// Abre el producto para elegir opciones, aclarar algo o mirarlo en grande.
  /// Con el local cerrado se puede mirar igual, sin agregar.
  Future<void> _abrir(Comercio comercio, Producto p, [Rect? desde]) async {
    if (!comercio.abierto) {
      await ProductoSheet.mostrar(context, p, cerrado: true);
      return;
    }
    if (!await _puedeDeEste(comercio) || !mounted) return;
    final item = await ProductoSheet.mostrar(context, p);
    if (item != null) _sumar(comercio, item, desde);
  }

  /// El "+" de la tarjeta: agrega uno sin vueltas, salvo que haya algo para
  /// elegir.
  Future<void> _masUno(Comercio comercio, Producto p, Rect? desde) async {
    if (p.tienePersonalizacion) return _abrir(comercio, p, desde);
    if (!await _puedeDeEste(comercio)) return;
    _sumar(comercio, ItemCarrito(producto: p, cantidad: 1), desde);
  }

  void _sumar(Comercio comercio, ItemCarrito item, Rect? desde) {
    if (!mounted) return;
    final antes = ref.read(carritoProvider);
    ref.read(carritoProvider.notifier).agregar(comercio, item);
    final despues = ref.read(carritoProvider);

    if (desde == null || !context.esMovil || MediaQuery.disableAnimationsOf(context)) {
      mostrarAviso(context, '${item.cantidad}× ${item.producto.nombre} agregado');
      return;
    }
    setState(() {
      _visto ??= antes.comercio?.id == comercio.id ? antes : const Carrito();
      _enElAire++;
    });
    volarAlPedido(
      context,
      desde: desde,
      fotoUrl: item.producto.fotoUrl,
      hasta: () {
        final caja = _bolsa.currentContext?.findRenderObject() as RenderBox?;
        return caja == null || !caja.hasSize ? null : caja.localToGlobal(caja.size.center(Offset.zero));
      },
      alLlegar: () {
        if (!mounted) return;
        setState(() {
          _enElAire--;
          _visto = _enElAire == 0 ? null : despues;
          _golpe++;
        });
      },
    );
  }

  void _volver() => context.canPop() ? context.pop() : context.go('/cliente');

  @override
  Widget build(BuildContext context) {
    final comercioAsync = ref.watch(comercioPorIdProvider(widget.comercioId));
    final menuAsync = ref.watch(menuPublicoProvider(widget.comercioId));
    final carrito = ref.watch(carritoProvider);
    final direccion = ref.watch(direccionActualProvider);

    return Scaffold(
      body: MyAsync(
        valor: comercioAsync,
        cargando: const SingleChildScrollView(
          physics: NeverScrollableScrollPhysics(),
          child: Column(children: [MyHueso(alto: 214, radio: 0), _MenuCargando()]),
        ),
        datos: (delLocal) {
          if (delLocal == null) {
            return const MyEmptyState(title: 'Local no disponible', message: 'Puede que ya no esté en MODO YA.');
          }
          final comercio = paraProbar(delLocal);
          final cot = direccion == null
              ? null
              : ref.watch(cotizacionEnvioProvider((comercioId: comercio.id, direccionId: direccion.id))).value;

          if (!context.esMovil) return _ancho(comercio, menuAsync, carrito, cot);

          return Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    // La proporción en la que se carga la portada (7:4), y por
                    // debajo de la hora: así no se come ningún texto que tenga.
                    expandedHeight: comercio.portadaUrl == null ? 120 : MediaQuery.sizeOf(context).width * 4 / 7,
                    backgroundColor: MyColors.surface,
                    surfaceTintColor: Colors.transparent,
                    leadingWidth: 64,
                    leading: Center(child: MyCircleIconButton(icon: Symbols.arrow_back, onTap: _volver)),
                    flexibleSpace: _Portada(comercio: comercio),
                  ),
                  SliverToBoxAdapter(
                    child: ColoredBox(
                      color: comercio.portadaUrl == null ? MyColors.primary : MyColors.dock,
                      child: Container(
                        decoration: BoxDecoration(
                          color: MyColors.surface,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(MyRadius.hero)),
                        ),
                        padding: const EdgeInsets.fromLTRB(
                          MySpacing.screenEdge, MySpacing.lg, MySpacing.screenEdge, MySpacing.xs),
                        child: _FichaDelLocal(comercio: comercio, cot: cot),
                      ),
                    ),
                  ),
                  ...menuAsync.when(
                    loading: () => [const SliverToBoxAdapter(child: _MenuCargando())],
                    error: (e, _) => [SliverToBoxAdapter(child: MyEmptyState(title: 'No pudimos cargar el menú', message: '$e'))],
                    data: (menu) => _slivers(comercio, menu),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 110)),
                ],
              ),
              if (!carrito.vacio && carrito.comercio?.id == comercio.id)
                Positioned(
                  left: MySpacing.screenEdge,
                  right: MySpacing.screenEdge,
                  bottom: MySpacing.lg + MediaQuery.paddingOf(context).bottom,
                  child: _BarraPedido(carrito: _visto ?? carrito, cot: cot, bolsa: _bolsa, golpe: _golpe),
                ),
            ],
          );
        },
      ),
    );
  }

  /// PC y tableta: portada y menú en grilla. En la PC el pedido va en un panel
  /// fijo a la derecha; en la tableta, en la barra flotante como en el celular.
  Widget _ancho(Comercio comercio, AsyncValue<Menu> menuAsync, Carrito carrito, CotizacionPedido? cot) {
    final delLocal = !carrito.vacio && carrito.comercio?.id == comercio.id;
    final escritorio = context.esEscritorio;

    final portada = MyCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: MyImagen(url: comercio.portadaUrl, alto: 200, radio: MyRadius.card, icono: Symbols.storefront),
          ),
          Padding(
            padding: const EdgeInsets.all(MySpacing.lg),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: MySpacing.lg,
              runSpacing: MySpacing.sm,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Logo(url: comercio.logoUrl, lado: 64),
                    const SizedBox(width: MySpacing.md),
                    // Flexible: con un nombre largo la fila desbordaba la
                    // tarjeta en vez de pasar a dos renglones.
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(comercio.nombre, style: MyType.headlineLg, maxLines: 2, overflow: TextOverflow.ellipsis),
                          Text(comercio.rubro, style: MyType.bodyMd.copyWith(color: MyColors.secondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: MySpacing.xs,
                  runSpacing: MySpacing.xs,
                  children: [
                    MyBadge(
                      comercio.abierto ? 'Abierto' : 'Cerrado',
                      tone: comercio.abierto ? MyBadgeTone.success : MyBadgeTone.dark,
                      dot: true,
                    ),
                    if (cot != null) ...[
                      MyBadge('${cot.minutosEstimados} min', tone: MyBadgeTone.info, icon: Symbols.schedule),
                      MyBadge('Envío ${Formato.pesos(cot.costoEnvio)}', tone: MyBadgeTone.info, icon: Symbols.sports_motorsports),
                    ] else
                      const MyBadge('Agregá tu dirección para ver el envío', tone: MyBadgeTone.info),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final Widget menu = menuAsync.when(
      loading: () => const MyCargando(),
      error: (e, _) => MyEmptyState(title: 'No pudimos cargar el menú', message: '$e'),
      data: (m) {
        if (m.productos.isEmpty) {
          return const MyCard(
            child: MyEmptyState(icon: Symbols.menu_book, title: 'Menú en armado', message: 'Este local todavía no cargó productos.'),
          );
        }
        final secciones = m.secciones.where((x) => m.deSeccion(x.id).isNotEmpty).toList();
        final visibles = _seccionId == null ? secciones : secciones.where((x) => x.id == _seccionId).toList();
        Widget grilla(List<Producto> productos) => MyGrilla(
              anchoMinimo: 260,
              maxColumnas: 3,
              children: [
                for (final pr in productos)
                  _TarjetaProductoAncha(producto: pr, habilitado: comercio.abierto, onAgregar: () => _abrir(comercio, pr)),
              ],
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (secciones.length > 1)
              MyArrastreConMouse(
                child: MyFiltros<String?>(
                  seleccionado: _seccionId,
                  onChanged: (v) => setState(() => _seccionId = v),
                  opciones: [
                    (null, 'Todo', m.productos.length),
                    for (final x in secciones) (x.id, Formato.conMayuscula(x.nombre), m.deSeccion(x.id).length),
                  ],
                ),
              ),
            for (final x in visibles) ...[
              const SizedBox(height: MySpacing.lg),
              Text(Formato.conMayuscula(x.nombre), style: MyType.headlineMd),
              const SizedBox(height: MySpacing.sm),
              grilla(m.deSeccion(x.id)),
            ],
            if (_seccionId == null && m.sinSeccion.isNotEmpty) ...[
              const SizedBox(height: MySpacing.lg),
              Text(secciones.isEmpty ? 'Menú' : 'Otros', style: MyType.headlineMd),
              const SizedBox(height: MySpacing.sm),
              grilla(m.sinSeccion),
            ],
          ],
        );
      },
    );

    final pagina = MyPagina(
      volver: _volver,
      rotulo: comercio.rubro,
      titulo: comercio.nombre,
      bajada: comercio.abierto ? 'Tocá un producto para agregarlo' : 'Ahora no está tomando pedidos. Podés mirar el menú.',
      conDock: false,
      children: [
        portada,
        const SizedBox(height: MySpacing.md),
        menu,
        if (!escritorio && delLocal) const SizedBox(height: 90),
      ],
    );

    if (escritorio) {
      // El panel va afuera del scroll del menú a propósito: adentro se iba
      // para arriba al bajar y, a mitad de un menú largo, no quedaba ningún
      // botón para ir a pagar.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: pagina),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, MySpacing.xl, MySpacing.xxl, MySpacing.xl),
            child: SizedBox(
              width: 340,
              child: Align(
                alignment: Alignment.topCenter,
                child: _PanelPedido(comercio: comercio, cot: cot),
              ),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        pagina,
        if (delLocal)
          Positioned(
            left: MySpacing.xxl,
            right: MySpacing.xxl,
            bottom: MySpacing.lg,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _BarraPedido(carrito: carrito, cot: cot, golpe: carrito.cantidad),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _slivers(Comercio comercio, Menu menu) {
    if (menu.productos.isEmpty) {
      return [
        const SliverToBoxAdapter(
          child: MyEmptyState(icon: Symbols.menu_book, title: 'Menú en armado', message: 'Este local todavía no cargó productos.'),
        ),
      ];
    }
    final secciones = menu.secciones.where((s) => menu.deSeccion(s.id).isNotEmpty).toList();
    final visibles = _seccionId == null ? secciones : secciones.where((s) => s.id == _seccionId).toList();

    return [
      if (secciones.length > 1)
        // Fijas debajo de la portada: en un menú largo, para cambiar de
        // sección no hay que volver a subir hasta arriba.
        SliverPersistentHeader(
          pinned: true,
          delegate: _ChipsFijos(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: MySpacing.screenEdge, vertical: MySpacing.xs),
              children: [
                MyChip('Todo', selected: _seccionId == null, onTap: () => setState(() => _seccionId = null)),
                for (final s in secciones) ...[
                  const SizedBox(width: MySpacing.xs),
                  MyChip(Formato.conMayuscula(s.nombre), selected: _seccionId == s.id, onTap: () => setState(() => _seccionId = s.id)),
                ],
              ],
            ),
          ),
        ),
      for (final s in visibles) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(MySpacing.screenEdge, MySpacing.lg, MySpacing.screenEdge, MySpacing.sm),
            child: Text(Formato.conMayuscula(s.nombre), style: MyType.headlineMd),
          ),
        ),
        _listaProductos(comercio, menu.deSeccion(s.id)),
      ],
      if (_seccionId == null && menu.sinSeccion.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(MySpacing.screenEdge, MySpacing.lg, MySpacing.screenEdge, MySpacing.sm),
            child: Text(secciones.isEmpty ? 'Menú' : 'Otros', style: MyType.headlineMd),
          ),
        ),
        _listaProductos(comercio, menu.sinSeccion),
      ],
    ];
  }

  /// De a dos por renglón. Van en filas y no en una grilla de Flutter porque la
  /// grilla obliga a que todas midan lo mismo: un nombre de dos renglones
  /// dejaba un hueco en todo el menú o cortaba el precio.
  Widget _listaProductos(Comercio comercio, List<Producto> productos) {
    Widget tarjeta(int i) {
      if (i >= productos.length) return const SizedBox();
      final p = productos[i];
      final renglones = ref.read(carritoProvider).items.where((x) => x.producto.id == p.id).toList();
      return _TarjetaProducto(
        producto: p,
        habilitado: comercio.abierto,
        cantidad: renglones.fold(0, (s, x) => s + x.cantidad),
        onAbrir: (desde) => _abrir(comercio, p, desde),
        onMas: (desde) => _masUno(comercio, p, desde),
        // Con el mismo plato pedido de dos maneras no se sabe cuál sacar: eso
        // se hace en el carrito, donde se ve cada una.
        onMenos: renglones.length != 1
            ? null
            : () => ref.read(carritoProvider.notifier).cambiarCantidad(renglones.first.clave, renglones.first.cantidad - 1),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: MySpacing.screenEdge),
      sliver: SliverList.separated(
        itemCount: (productos.length / 2).ceil(),
        separatorBuilder: (_, _) => const SizedBox(height: MySpacing.lg),
        itemBuilder: (_, fila) => MyApareceEn(
          retraso: Duration(milliseconds: 50 * fila.clamp(0, 5)),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tarjeta(fila * 2)),
                const SizedBox(width: MySpacing.sm),
                Expanded(child: tarjeta(fila * 2 + 1)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Los chips de secciones, pegados arriba mientras se baja por el menú.
class _ChipsFijos extends SliverPersistentHeaderDelegate {
  const _ChipsFijos({required this.child});

  final Widget child;

  /// Lo que mide un [MyChip] más el aire de arriba y abajo. Con 56 al texto le
  /// quedaban 14 px de los 20 que necesita y los nombres se veían por la mitad.
  static const _alto = 64.0;

  @override
  double get minExtent => _alto;

  @override
  double get maxExtent => _alto;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(color: MyColors.surface, child: SizedBox.expand(child: child));
  }

  // El chip elegido cambia sin que cambie el alto: hay que redibujar igual.
  @override
  bool shouldRebuild(covariant _ChipsFijos oldDelegate) => true;
}

/// La portada entera, por debajo de la hora. Al bajar se achica a una barra con
/// el nombre del local.
class _Portada extends StatelessWidget {
  const _Portada({required this.comercio});

  final Comercio comercio;

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    final sinFoto = comercio.portadaUrl == null;
    return LayoutBuilder(
      builder: (context, limites) {
        final cerrada = limites.maxHeight <= arriba + kToolbarHeight + 8;
        return Stack(
          fit: StackFit.expand,
          children: [
            FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: ColoredBox(
                color: sinFoto ? MyColors.primary : MyColors.dock,
                child: Padding(
                  padding: EdgeInsets.only(top: arriba),
                  child: sinFoto
                      ? _DibujoDelRubro(comercio: comercio)
                      : MyImagen(url: comercio.portadaUrl, radio: 0, icono: Symbols.storefront),
                ),
              ),
            ),
            Positioned(
              left: 72,
              right: MySpacing.screenEdge,
              bottom: 0,
              height: kToolbarHeight,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: cerrada ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(comercio.nombre, style: MyType.headlineSm, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DibujoDelRubro extends ConsumerWidget {
  const _DibujoDelRubro({required this.comercio});

  final Comercio comercio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comida = comidaDe(comercio, ref.watch(rubrosProvider).value ?? const []);
    if (comida == null) return Icon(Symbols.storefront, size: 48, color: MyColors.onPrimary);
    return Align(
      alignment: const Alignment(0.7, 1),
      child: Image.asset(comida.asset, package: 'my_ui', height: 108, fit: BoxFit.contain),
    );
  }
}

/// La silueta del menú mientras llega.
class _MenuCargando extends StatelessWidget {
  const _MenuCargando();

  @override
  Widget build(BuildContext context) {
    const plato = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MyHueso(alto: 158, radio: MyRadius.card),
          SizedBox(height: MySpacing.sm),
          MyHueso(alto: 18),
          SizedBox(height: MySpacing.xs),
          MyHueso(alto: 14),
        ],
      ),
    );
    const fila = Row(children: [plato, SizedBox(width: MySpacing.sm), plato]);
    return const Padding(
      padding: EdgeInsets.all(MySpacing.screenEdge),
      child: Column(children: [fila, SizedBox(height: MySpacing.lg), fila]),
    );
  }
}

/// Nombre, estado, demora y costo del envío, arriba del menú en el celular.
class _FichaDelLocal extends StatelessWidget {
  const _FichaDelLocal({required this.comercio, required this.cot});

  final Comercio comercio;
  final CotizacionPedido? cot;

  @override
  Widget build(BuildContext context) {
    final cot = this.cot;
    final gris = MyType.bodyMd.copyWith(color: MyColors.secondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Solo en su renglón: al lado del logo y de la pastilla de estado,
        // "LA MENDOCINA" se partía en mitad de la palabra.
        Text(
          comercio.nombre,
          style: MyType.headlineLg.copyWith(fontSize: 30),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: MySpacing.xs),
        Wrap(
          spacing: MySpacing.xs,
          runSpacing: MySpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MyBadge(
              comercio.abierto ? 'Abierto' : 'Cerrado',
              tone: comercio.abierto ? MyBadgeTone.success : MyBadgeTone.dark,
              dot: true,
            ),
            Text(
              [
                comercio.rubro,
                if (cot != null) ...['${cot.minutosEstimados} min', Formato.km(cot.distanciaKm)],
              ].join(' · '),
              style: gris,
            ),
          ],
        ),
        const SizedBox(height: MySpacing.xs),
        Row(
          children: [
            Icon(Symbols.sports_motorsports, size: 18, color: MyColors.tertiary),
            const SizedBox(width: MySpacing.xs),
            Expanded(
              child: Text(
                cot == null
                    ? 'Agregá tu dirección para ver el envío'
                    : cot.envioGratis
                        ? 'Envío gratis con Plus'
                        : 'Envío ${Formato.pesos(cot.costoEnvio)}',
                style: MyType.labelLg,
              ),
            ),
          ],
        ),
        if (modoPrueba) ...[
          const SizedBox(height: MySpacing.xs),
          const MyBadge('Modo prueba: abierto solo en esta compu', tone: MyBadgeTone.info, icon: Symbols.science),
        ],
        if (!comercio.abierto) ...[
          const SizedBox(height: MySpacing.xs),
          Text(
            'Ahora no está tomando pedidos. Podés mirar el menú.',
            style: MyType.bodySm.copyWith(color: MyColors.error),
          ),
        ],
      ],
    );
  }
}

/// "Tu pedido" en la PC: lo que lleva, cuánto suma y el botón para pagar.
///
/// Es alto como su contenido hasta llegar al borde de la ventana; de ahí en
/// más se desplazan los productos y el total con el botón quedan siempre
/// abajo, a la vista.
class _PanelPedido extends ConsumerWidget {
  const _PanelPedido({required this.comercio, required this.cot});

  final Comercio comercio;
  final CotizacionPedido? cot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carrito = ref.watch(carritoProvider);
    final notifier = ref.read(carritoProvider.notifier);
    final delLocal = !carrito.vacio && carrito.comercio?.id == comercio.id;
    final cot = this.cot;
    final gris = MyType.bodyMd.copyWith(color: MyColors.secondary);

    final encabezado = Padding(
      padding: const EdgeInsets.fromLTRB(MySpacing.lg, MySpacing.lg, MySpacing.lg, MySpacing.sm),
      child: Row(
        children: [
          Icon(Symbols.shopping_bag, color: MyColors.onSurface, fill: 1),
          const SizedBox(width: MySpacing.xs),
          Expanded(child: Text('Tu pedido', style: MyType.headlineSm)),
          if (delLocal)
            MyBadge(
              '${carrito.cantidad} ${carrito.cantidad == 1 ? 'producto' : 'productos'}',
              tone: MyBadgeTone.info,
            ),
        ],
      ),
    );

    if (!delLocal) {
      return MyCard(
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            encabezado,
            Padding(
              padding: const EdgeInsets.fromLTRB(MySpacing.lg, 0, MySpacing.lg, MySpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    carrito.vacio
                        ? 'Todavía no agregaste nada. Tocá un producto para sumarlo.'
                        : 'Tenés un pedido abierto en ${carrito.comercio?.nombre}. Si agregás algo de acá, '
                            'se empieza uno nuevo.',
                    style: gris,
                  ),
                  if (!carrito.vacio) ...[
                    const SizedBox(height: MySpacing.md),
                    MyBoton(
                      label: 'Ver ese pedido',
                      icon: Symbols.shopping_bag,
                      tipo: MyBotonTipo.secundario,
                      onPressed: () => context.go('/cliente/carrito'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return MyCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          encabezado,
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: MySpacing.lg),
              itemCount: carrito.items.length,
              separatorBuilder: (_, _) => const Divider(height: MySpacing.lg),
              itemBuilder: (_, n) {
                final i = carrito.items[n];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(i.producto.nombre, style: MyType.labelLg, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (i.elegidas.isNotEmpty)
                      Text(
                        i.elegidas.map((o) => o.nombre).join(', '),
                        style: MyType.bodySm.copyWith(color: MyColors.secondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: MySpacing.xs),
                    Row(
                      children: [
                        MyStepper(
                          valor: i.cantidad,
                          compacto: true,
                          conQuitar: true,
                          onChanged: (c) => notifier.cambiarCantidad(i.clave, c),
                        ),
                        const Spacer(),
                        Text(Formato.pesos(i.subtotal), style: MyType.labelLg),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: MySpacing.xl),
          Padding(
            padding: const EdgeInsets.fromLTRB(MySpacing.lg, 0, MySpacing.lg, MySpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sin dirección el envío no se sabe y "Productos" repetía el
                // mismo número que el total de abajo.
                if (cot != null) _Renglon('Productos', Formato.pesos(carrito.subtotal)),
                _Renglon(
                  'Envío',
                  cot == null
                      ? 'Según tu dirección'
                      : cot.envioGratis
                          ? 'Gratis con Plus'
                          : Formato.pesos(cot.costoEnvio),
                ),
                const SizedBox(height: MySpacing.xxs),
                Row(
                  children: [
                    Expanded(child: Text(cot == null ? 'Subtotal' : 'Total', style: MyType.headlineSm)),
                    MyNumeroAnimado(
                      valor: _totalConEnvio(carrito, cot),
                      formato: Formato.pesos,
                      style: MyType.headlineMd.copyWith(color: MyColors.tertiary),
                    ),
                  ],
                ),
                const SizedBox(height: MySpacing.md),
                MyBotonAccion(
                  label: 'Ir a pagar',
                  icon: Symbols.arrow_forward,
                  onPressed: () async => context.go('/cliente/carrito'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Renglon extends StatelessWidget {
  const _Renglon(this.concepto, this.valor);

  final String concepto;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: MySpacing.xxs),
        child: Row(
          children: [
            Expanded(child: Text(concepto, style: MyType.bodyMd.copyWith(color: MyColors.secondary))),
            Text(valor, style: MyType.labelLg),
          ],
        ),
      );
}

/// Un plato del menú en el celular: la foto grande arriba, y el nombre, la
/// descripción y el precio abajo.
class _TarjetaProducto extends StatelessWidget {
  const _TarjetaProducto({
    required this.producto,
    required this.habilitado,
    required this.cantidad,
    required this.onAbrir,
    required this.onMas,
    required this.onMenos,
  });

  final Producto producto;
  final bool habilitado;

  /// Cuántos hay en el pedido, sumando todas sus variantes.
  final int cantidad;

  /// Los dos reciben dónde está la foto, que es desde donde sale volando.
  final ValueChanged<Rect?> onAbrir;
  final ValueChanged<Rect?> onMas;
  final VoidCallback? onMenos;

  static const _altoFoto = 158.0;

  @override
  Widget build(BuildContext context) {
    final p = producto;
    // El recuadro de la foto, medido desde su propio contexto (de ahí el Builder).
    Rect? marco(BuildContext foto) {
      final caja = foto.findRenderObject() as RenderBox?;
      return caja == null || !caja.hasSize ? null : caja.localToGlobal(Offset.zero) & caja.size;
    }

    return Builder(
      builder: (deTarjeta) {
        Rect? desde() {
          final todo = marco(deTarjeta);
          return todo == null ? null : Rect.fromLTWH(todo.left, todo.top, todo.width, _altoFoto);
        }

        return Semantics(
          button: true,
          label: p.nombre,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onAbrir(desde()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: _altoFoto,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MyImagen(
                        url: p.fotoUrl,
                        radio: MyRadius.card,
                        icono: Symbols.restaurant,
                        fondo: MyColors.primaryFixed,
                      ),
                      if (p.descuento case final d?)
                        Positioned(
                          left: MySpacing.xs,
                          top: MySpacing.xs,
                          child: MyBadge('$d% OFF', icon: Symbols.sell),
                        ),
                      if (habilitado)
                        Positioned(
                          right: MySpacing.xs,
                          bottom: MySpacing.xs,
                          child: _Sumador(
                            nombre: p.nombre,
                            cantidad: cantidad,
                            onMas: () => onMas(desde()),
                            onMenos: onMenos,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: MySpacing.xs),
                Text(
                  Formato.conMayuscula(p.nombre),
                  style: MyType.headlineSm.copyWith(fontSize: 17, height: 1.2),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (p.descripcion != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    Formato.conMayuscula(p.descripcion!),
                    style: MyType.bodySm.copyWith(color: MyColors.secondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (p.tienePersonalizacion)
                  Text('Personalizable', style: MyType.labelSm.copyWith(color: MyColors.tertiary)),
                // Los dos precios de un renglón quedan a la misma altura.
                const Expanded(child: SizedBox(height: MySpacing.xxs)),
                MyPrecio(
                  precio: Formato.pesos(p.precio),
                  precioLista: p.enPromocion ? Formato.pesos(p.precioLista!) : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// El "+" sobre la foto. Con algo en el pedido se abre a "− 2 +", y al sacar
/// el último se pone rojo un instante antes de cerrarse.
class _Sumador extends StatefulWidget {
  const _Sumador({required this.nombre, required this.cantidad, required this.onMas, required this.onMenos});

  final String nombre;
  final int cantidad;
  final VoidCallback onMas;

  /// null: no se puede restar desde acá (el plato está pedido de varias formas).
  final VoidCallback? onMenos;

  @override
  State<_Sumador> createState() => _SumadorState();
}

class _SumadorState extends State<_Sumador> {
  var _sacando = false;

  Future<void> _menos() async {
    if (_sacando) return;
    if (widget.cantidad > 1 || MediaQuery.disableAnimationsOf(context)) {
      widget.onMenos!();
      return;
    }
    setState(() => _sacando = true);
    await Future<void>.delayed(const Duration(milliseconds: 240));
    if (!mounted) return;
    widget.onMenos!();
    setState(() => _sacando = false);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.cantidad;
    final resta = n > 0 && widget.onMenos != null;
    final color = _sacando ? MyColors.onError : MyColors.onPrimary;

    Widget boton(IconData icono, String que, VoidCallback alTocar) => SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: que,
            onPressed: alTocar,
            color: color,
            icon: Icon(icono, size: 22),
          ),
        );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      width: n == 0 ? 44 : (resta ? 120 : 80),
      height: 44,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _sacando ? MyColors.error : MyColors.primary,
        borderRadius: BorderRadius.circular(MyRadius.full),
        boxShadow: MyShadows.control,
      ),
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            if (resta)
              Positioned(
                left: 0,
                child: boton(n > 1 ? Symbols.remove : Symbols.delete, 'Quitar ${widget.nombre}', _menos),
              ),
            if (n > 0)
              Positioned(
                left: resta ? 40 : 10,
                right: 40,
                top: 0,
                bottom: 0,
                child: Center(
                  child: MyPop(
                    disparador: n,
                    child: Text('$n', style: MyType.headlineSm.copyWith(color: color)),
                  ),
                ),
              ),
            Positioned(right: 0, child: boton(Symbols.add, 'Agregar ${widget.nombre}', widget.onMas)),
          ],
        ),
      ),
    );
  }
}

class _TarjetaProductoAncha extends StatelessWidget {
  const _TarjetaProductoAncha({required this.producto, required this.habilitado, required this.onAgregar});

  final Producto producto;
  final bool habilitado;
  final VoidCallback onAgregar;

  @override
  Widget build(BuildContext context) {
    final p = producto;
    return MyCard(
      padding: EdgeInsets.zero,
      onTap: onAgregar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MyImagen(url: p.fotoUrl, alto: 160, radio: MyRadius.card, icono: Symbols.restaurant),
          Padding(
            padding: const EdgeInsets.fromLTRB(MySpacing.md, MySpacing.sm, MySpacing.md, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nombre, style: MyType.headlineSm, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (p.descripcion != null)
                  Text(p.descripcion!, style: MyType.bodySm.copyWith(color: MyColors.secondary), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(MySpacing.md),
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
                      ),
                      if (p.tienePersonalizacion) Text('Personalizable', style: MyType.labelSm.copyWith(color: MyColors.secondary)),
                    ],
                  ),
                ),
                if (habilitado)
                  MyCircleIconButton(
                    icon: Symbols.add,
                    size: 42,
                    background: MyColors.primary,
                    foreground: MyColors.onPrimary,
                    onTap: onAgregar,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra flotante del celular y la tableta: cuánto lleva y el botón para
/// verlo. Está mientras haya algo de este local en el carrito.
class _BarraPedido extends StatelessWidget {
  const _BarraPedido({required this.carrito, required this.cot, required this.golpe, this.bolsa});

  final Carrito carrito;
  final CotizacionPedido? cot;

  /// Cambia cada vez que cae un plato: la bolsa rebota.
  final int golpe;
  final Key? bolsa;

  @override
  Widget build(BuildContext context) {
    return MyApareceEn(
      desplazamiento: 40,
      duracion: const Duration(milliseconds: 420),
      child: Semantics(
        button: true,
        label: 'Ver pedido',
        child: MyPressable(
          escala: 0.97,
          onTap: () => context.go('/cliente/carrito'),
          child: Material(
            color: MyColors.dock,
            shape: const StadiumBorder(),
            elevation: 10,
            shadowColor: MyColors.primary.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: MySpacing.md, vertical: MySpacing.sm),
              child: Row(
                children: [
                  BolsaDelPedido(key: bolsa, cantidad: carrito.cantidad, golpe: golpe),
                  const SizedBox(width: MySpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Ver pedido',
                          style: MyType.headlineSm.copyWith(color: MyColors.inverseOnSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // Sin dirección no se sabe el envío: que no se lea el
                        // subtotal como si fuera lo que se va a pagar.
                        Text(
                          cot == null ? 'Sin contar el envío' : 'Total con envío',
                          style: MyType.bodySm.copyWith(color: MyColors.primary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: MySpacing.xs),
                  MyNumeroAnimado(
                    // Con el primer plato todavía en el aire no se muestra el
                    // envío solo, que parecía un cobro de la nada.
                    valor: carrito.vacio ? 0 : _totalConEnvio(carrito, cot),
                    formato: Formato.pesos,
                    style: MyType.headlineSm.copyWith(color: MyColors.primary),
                  ),
                  Icon(Symbols.chevron_right, color: MyColors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo cuadrado del local con un borde fino, como en la tarjeta del inicio.
class _Logo extends StatelessWidget {
  const _Logo({required this.url, required this.lado});

  final String? url;
  final double lado;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: MyColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(MyRadius.lg + 2),
          border: Border.all(color: MyColors.outlineVariant),
        ),
        child: MyImagen(url: url, ancho: lado, alto: lado, radio: MyRadius.lg, icono: Symbols.storefront),
      );
}
