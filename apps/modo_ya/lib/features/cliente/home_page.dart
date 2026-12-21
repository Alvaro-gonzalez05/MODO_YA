import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/notificaciones.dart';
import 'carrito.dart';
import 'comidas.dart';
import 'direcciones_page.dart';
import 'iconos_rubro.dart';

/// Home del cliente (D1): dirección, comidas y locales.
///
/// Del diseño quedaron afuera a propósito los puntos "Club MODO YA", los
/// cupones y las estrellas de los locales: la base no tiene esos datos y el
/// documento de la clienta excluye el programa de puntos. Mejor no mostrar
/// números inventados.
class HomeClientePage extends ConsumerStatefulWidget {
  const HomeClientePage({super.key});

  @override
  ConsumerState<HomeClientePage> createState() => _HomeClientePageState();
}

class _HomeClientePageState extends ConsumerState<HomeClientePage> {
  Comida? _comida;
  var _texto = '';

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionProvider);
    final direccion = ref.watch(direccionActualProvider);
    final rubros = ref.watch(rubrosProvider).value ?? const <Rubro>[];
    final locales = ref.watch(vidrieraProvider(null));
    final carrito = ref.watch(carritoProvider);
    final q = _texto.trim().toLowerCase();
    final primero = sesion.nombre.trim().split(' ').first;
    // Muchos se registran en minúscula: "Hola, alvaro" quedaba descuidado.
    final nombre = Formato.conMayuscula(primero);
    final venden = _comida == null ? const <String>{} : ref.watch(localesQueVendenProvider(_comida!)).value ?? const {};
    final hayDirecciones = ref.watch(direccionesProvider).value?.isNotEmpty ?? false;

    // Con direcciones guardadas se elige en el lugar; sin ninguna, hay que ir
    // a cargar la primera (marcar el pin en el mapa).
    void cambiarDireccion() =>
        hayDirecciones ? mostrarElegirDireccion(context) : context.go('/cliente/direcciones');

    final direccionCard = MyCard(
      padding: const EdgeInsets.all(MySpacing.sm),
      onTap: cambiarDireccion,
      child: Row(
        children: [
          MyIconoCaja(direccion == null ? Symbols.location_on : iconoDeAlias(direccion.alias), tamano: 40, circular: true),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(direccion?.calle ?? 'Agregá tu dirección', style: MyType.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  direccion == null ? 'Para ver cuánto sale el envío' : '${direccion.alias} · Malargüe',
                  style: MyType.bodySm.copyWith(color: MyColors.secondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(Symbols.keyboard_arrow_down, color: MyColors.secondary),
        ],
      ),
    );

    final buscador = MyBuscador(
      hint: '¿Qué se te antoja hoy?',
      onChanged: (t) => setState(() => _texto = t),
    );

    final cabecera = _CabeceraInicio(
      nombre: nombre,
      direccion: direccion?.calle ?? 'Agregá tu dirección',
      onDireccion: cambiarDireccion,
    );

    return MyPagina(
      cabecera: cabecera,
      rotulo: 'Malargüe',
      titulo: nombre.isEmpty ? '¿Qué pedimos hoy?' : 'Hola, $nombre',
      bajada: nombre.isEmpty ? null : '¿Qué pedimos hoy?',
      onRefresh: () async {
        ref.invalidate(vidrieraProvider(null));
        ref.invalidate(direccionesProvider);
      },
      children: [
        if (context.esMovil)
          buscador
        else
          Row(
            children: [
              Expanded(flex: 3, child: buscador),
              const SizedBox(width: MySpacing.md),
              Expanded(flex: 2, child: direccionCard),
            ],
          ),
        const SizedBox(height: MySpacing.md),
        // Los carteles quedan siempre: son la publicidad de la administración.
        // Antes el carrito les sacaba el lugar en cuanto tenía algo.
        const _Carteles(),
        if (!carrito.vacio) ...[
          const SizedBox(height: MySpacing.sm),
          MyApareceEn(child: _BannerCarrito(carrito: carrito)),
        ],
        const SizedBox(height: MySpacing.md),
        MyCard(
          onTap: () => context.go('/cliente/mandados/nuevo'),
          padding: const EdgeInsets.all(MySpacing.sm),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MyColors.primary,
                  borderRadius: BorderRadius.circular(MyRadius.card),
                ),
                child: Icon(Symbols.sports_motorsports, fill: 1, color: MyColors.onPrimary),
              ),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('¿Necesitás un mandado?', style: MyType.labelLg),
                    Text(
                      'Un rider te retira algo y te lo lleva',
                      style: MyType.bodySm.copyWith(color: MyColors.secondary),
                    ),
                  ],
                ),
              ),
              Icon(Symbols.chevron_right, color: MyColors.outline),
            ],
          ),
        ),
        const SizedBox(height: MySpacing.lg),
        const MySectionHeader(title: '¿Qué comemos?'),
        const SizedBox(height: MySpacing.sm),
        Builder(builder: (context) {
          final botones = [
            MyApareceEn(
              child: _BotonComida(
                nombre: 'Todo',
                icono: Symbols.apps,
                activo: _comida == null,
                onTap: () => setState(() => _comida = null),
              ),
            ),
            for (final (i, c) in comidas.indexed)
              MyApareceEn(
                retraso: Duration(milliseconds: 35 * (i + 1)),
                child: _BotonComida(
                  nombre: c.nombre,
                  imagen: c.asset,
                  activo: _comida == c,
                  onTap: () => setState(() => _comida = _comida == c ? null : c),
                ),
              ),
          ];
          // En la compu van todas a la vista: en una fila que se desliza, la
          // rueda del mouse no la mueve y la mitad de las comidas quedaba
          // escondida a la derecha.
          if (!context.esMovil) return Wrap(runSpacing: MySpacing.sm, children: botones);
          return SizedBox(
            height: 116,
            child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: botones),
          );
        }),
        // Ofertas del día: los locales que hoy tienen descuento en su menú.
        // Solo cuando se está mirando todo: si filtró o buscó, molesta.
        if (_comida == null && q.isEmpty) ...[
          Builder(builder: (context) {
            final ofertas = [...?locales.value?.where((c) => c.descuento != null)]
              ..sort((a, b) {
                final abierto = (b.abierto ? 1 : 0) - (a.abierto ? 1 : 0);
                return abierto != 0 ? abierto : b.descuento!.compareTo(a.descuento!);
              });
            if (ofertas.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: MySpacing.md),
                const MySectionHeader(
                  title: 'Ofertas de hoy',
                  subtitle: 'Descuentos que pusieron los locales',
                ),
                const SizedBox(height: MySpacing.sm),
                SizedBox(
                  height: 178,
                  // La fila de ofertas puede ser más ancha que la pantalla:
                  // en la compu se arrastra con el mouse como con el dedo.
                  child: MyArrastreConMouse(
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: ofertas.length,
                      separatorBuilder: (_, _) => const SizedBox(width: MySpacing.sm),
                      itemBuilder: (_, i) => MyApareceEn(
                        retraso: Duration(milliseconds: 40 * i.clamp(0, 8)),
                        child: _TarjetaOferta(comercio: ofertas[i]),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
        const SizedBox(height: MySpacing.md),
        MySectionHeader(
          title: _comida == null ? 'Locales en Malargüe' : _comida!.nombre,
          subtitle: _comida == null ? 'Abiertos primero' : 'Locales con ${_comida!.nombre.toLowerCase()}',
          actionLabel: _comida == null ? null : 'Ver todos',
          onAction: _comida == null ? null : () => setState(() => _comida = null),
        ),
        const SizedBox(height: MySpacing.md),
        MyAsync(
          valor: locales,
          onReintentar: () => ref.invalidate(vidrieraProvider(null)),
          cargando: const _LocalesCargando(),
          datos: (lista) {
            var visibles = lista;
            if (_comida != null) visibles = visibles.where((c) => _comida!.coincideCon(c, rubros) || venden.contains(c.id)).toList();
            if (q.isNotEmpty) {
              visibles = visibles.where((c) => c.nombre.toLowerCase().contains(q) || c.rubro.toLowerCase().contains(q)).toList();
            }
            if (visibles.isEmpty) {
              return MyCard(
                child: MyEmptyState(
                  icon: Symbols.storefront,
                  title: lista.isEmpty ? 'Todavía no hay locales' : 'No encontramos nada',
                  message: lista.isEmpty
                      ? 'Muy pronto vas a poder pedir a los locales de Malargüe.'
                      : _comida == null
                          ? 'Probá con otra palabra.'
                          : 'Todavía no hay locales de ${_comida!.nombre.toLowerCase()} en MODO YA. Probá con otra comida.',
                  action: _comida == null && q.isEmpty
                      ? null
                      : MyBoton(
                          label: 'Ver todos los locales',
                          tipo: MyBotonTipo.secundario,
                          onPressed: () => setState(() {
                            _comida = null;
                            _texto = '';
                          }),
                        ),
                ),
              );
            }
            return MyGrilla(
              anchoMinimo: 290,
              maxColumnas: 4,
              espacio: MySpacing.md,
              children: [
                for (final (i, c) in visibles.map(paraProbar).indexed)
                  MyApareceEn(
                    key: ValueKey(c.id),
                    retraso: Duration(milliseconds: 40 * (i.clamp(0, 8))),
                    child: _TarjetaLocal(comercio: c, direccionId: direccion?.id, comida: comidaDe(c, rubros)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Carteles del inicio: los escribe la administracion desde el panel y se
/// actualizan en vivo. Si hay mas de uno, se pasan deslizando; se muestran
/// mientras el carrito esta vacio.
class _Carteles extends ConsumerStatefulWidget {
  const _Carteles();

  @override
  ConsumerState<_Carteles> createState() => _CartelesState();
}

class _CartelesState extends ConsumerState<_Carteles> {
  final _pagina = PageController();
  var _actual = 0;

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Mientras carga (o si falla) se ve el cartel de siempre: el home nunca
    // queda con un hueco.
    final carteles = ref.watch(cartelesActivosProvider).value ??
        const [Cartel(id: '', titulo: 'El mejor sabor,\nen tu casa', subtitulo: 'Delivery rápido, simple y local')];
    if (carteles.isEmpty) return const SizedBox.shrink();
    if (carteles.length == 1) return _BannerMarca(cartel: carteles.first);

    final indice = _actual.clamp(0, carteles.length - 1);
    return Column(
      children: [
        SizedBox(
          height: 124,
          child: PageView.builder(
            controller: _pagina,
            itemCount: carteles.length,
            onPageChanged: (i) => setState(() => _actual = i),
            itemBuilder: (_, i) => _BannerMarca(cartel: carteles[i]),
          ),
        ),
        const SizedBox(height: MySpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < carteles.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == indice ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == indice ? MyColors.primary : MyColors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(MyRadius.full),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Banner negro de marca del home (como "El mejor sabor en tu casa" de la
/// referencia), con el texto de un [Cartel].
class _BannerMarca extends StatelessWidget {
  const _BannerMarca({required this.cartel});

  final Cartel cartel;

  @override
  Widget build(BuildContext context) {
    return MyHeroCard(
      padding: const EdgeInsets.fromLTRB(MySpacing.lg, MySpacing.md, MySpacing.md, MySpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cartel.titulo,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: MyType.headlineMd.copyWith(color: MyColors.inverseOnSurface, height: 1.15),
                ),
                if (cartel.subtitulo.trim().isNotEmpty) ...[
                  const SizedBox(height: MySpacing.xs),
                  Text(
                    cartel.subtitulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MyType.labelMd.copyWith(color: MyColors.primary),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: MySpacing.sm),
          const MyLogoMark(size: 84),
        ],
      ),
    );
  }
}

class _BannerCarrito extends StatelessWidget {
  const _BannerCarrito({required this.carrito});

  final Carrito carrito;

  @override
  Widget build(BuildContext context) {
    return MyPressable(
      escala: 0.98,
      onTap: () => context.go('/cliente/carrito'),
      child: MyHeroCard(
        padding: const EdgeInsets.symmetric(horizontal: MySpacing.md, vertical: MySpacing.sm),
        child: Row(
          children: [
            MyPop(
              disparador: carrito.cantidad,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: MyColors.primary, shape: BoxShape.circle),
                child: Icon(Symbols.shopping_bag, color: MyColors.onPrimary, fill: 1),
              ),
            ),
            const SizedBox(width: MySpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tu pedido en ${carrito.comercio!.nombre}',
                    style: MyType.labelLg.copyWith(color: MyColors.inverseOnSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${carrito.cantidad} ${carrito.cantidad == 1 ? 'producto' : 'productos'}',
                    style: MyType.bodySm.copyWith(color: MyColors.primary),
                  ),
                ],
              ),
            ),
            MyNumeroAnimado(
              valor: carrito.subtotal,
              formato: Formato.pesos,
              style: MyType.headlineSm.copyWith(color: MyColors.inverseOnSurface),
            ),
            Icon(Symbols.chevron_right, color: MyColors.primary),
          ],
        ),
      ),
    );
  }
}

/// Ficha de comida: la foto apoyada en el borde de abajo y el nombre entero.
///
/// Apoyada a propósito: las fotos de la lámina vienen cortadas rectas abajo, y
/// flotando dentro de un círculo ese corte se veía.
class _BotonComida extends StatelessWidget {
  const _BotonComida({required this.nombre, required this.activo, required this.onTap, this.imagen, this.icono});

  final String nombre;
  final String? imagen;
  final IconData? icono;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: MySpacing.sm),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: MyPressable(
          onTap: onTap,
          child: SizedBox(
            width: 92,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  height: 80,
                  clipBehavior: Clip.antiAlias,
                  alignment: imagen == null ? Alignment.center : Alignment.bottomCenter,
                  decoration: BoxDecoration(
                    color: activo ? MyColors.primary : MyColors.primaryFixed,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: imagen == null
                      ? Icon(icono, size: 30, color: activo ? MyColors.onPrimary : MyColors.onPrimaryFixed, fill: 1)
                      : AnimatedScale(
                          scale: activo ? 1.13 : 1,
                          alignment: Alignment.bottomCenter,
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutBack,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 76, maxHeight: 66),
                            child: Image.asset(
                              imagen!,
                              package: 'my_ui',
                              fit: BoxFit.contain,
                              alignment: Alignment.bottomCenter,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: MySpacing.xs),
                // Se achica antes que cortarse: "Supermercado" no entra a 13 px
                // en todos los celulares, y "Supermer…" no dice nada.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: MyType.labelMd.copyWith(
                      color: activo ? MyColors.onSurface : MyColors.onSurfaceVariant,
                      fontWeight: activo ? FontWeight.w700 : FontWeight.w600,
                    ),
                    child: Text(nombre, maxLines: 1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaLocal extends ConsumerWidget {
  const _TarjetaLocal({required this.comercio, required this.direccionId, required this.comida});

  final Comercio comercio;
  final String? direccionId;

  /// Para dibujarlo si no subió portada.
  final Comida? comida;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cot = direccionId == null
        ? null
        : ref.watch(cotizacionEnvioProvider((comercioId: comercio.id, direccionId: direccionId!))).value;

    final gris = MyType.bodyMd.copyWith(color: MyColors.secondary);

    return MyCard(
      padding: EdgeInsets.zero,
      onTap: () => context.go('/cliente/local/${comercio.id}'),
      child: Opacity(
        opacity: comercio.abierto ? 1 : 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // La portada en la proporción en la que se carga (7:4), para no
            // comerle el teléfono o la dirección que muchos le escriben. Sin
            // portada, una franja baja con el dibujo del rubro: un bloque gris
            // del mismo alto pesaba más que un local con foto.
            _MarcoPortada(
              conFoto: comercio.portadaUrl != null,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (comercio.portadaUrl != null)
                    MyImagen(url: comercio.portadaUrl, radio: MyRadius.card, icono: iconoDeRubro(null))
                  else
                    _PortadaDibujada(comida: comida),
                  // Con borde derecho: sin él el Wrap no tenía ancho y, con
                  // tres chapitas en un celular, se salían de la foto y se
                  // pisaban con "Destacado".
                  Positioned(
                    left: MySpacing.sm,
                    top: MySpacing.sm,
                    right: MySpacing.sm,
                    child: Wrap(
                      spacing: MySpacing.xxs,
                      runSpacing: MySpacing.xxs,
                      children: [
                        if (comercio.destacado) const MyBadge('Destacado', tone: MyBadgeTone.ember, icon: Symbols.star),
                        MyBadge(
                          comercio.abierto ? 'Abierto' : 'Cerrado',
                          tone: comercio.abierto ? MyBadgeTone.success : MyBadgeTone.dark,
                          dot: true,
                        ),
                        // El local paga el envío de los clientes con Plus. Dice
                        // "con Plus" porque la vidriera no conoce la dirección
                        // y entonces no sabe cuánto sale el envío ni si la
                        // campaña del local puede pagarlo: el número lo
                        // compromete el carrito, no esta chapita.
                        if (comercio.plus) const MyBadge('Envío gratis con Plus', tone: MyBadgeTone.info),
                        // Descuento que el local puso en su propio menú.
                        if (comercio.descuento != null)
                          MyBadge('${comercio.descuento}% OFF', icon: Symbols.sell),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(MySpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo cuadrado con borde, como en las apps de delivery. Sin
                  // logo no se pone nada: el casillero vacío no aportaba.
                  if (comercio.logoUrl != null) Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: MyColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(MyRadius.lg + 2),
                      border: Border.all(color: MyColors.outlineVariant),
                    ),
                    child: MyImagen(
                      url: comercio.logoUrl,
                      ancho: 60,
                      alto: 60,
                      radio: MyRadius.lg,
                      icono: Symbols.storefront,
                    ),
                  ),
                  if (comercio.logoUrl != null) const SizedBox(width: MySpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(comercio.nombre, style: MyType.headlineSm, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(
                          comercio.rubro,
                          style: MyType.bodySm.copyWith(color: MyColors.secondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: MySpacing.xxs),
                        Row(
                          children: [
                            Icon(Symbols.schedule, size: 16, color: MyColors.secondary),
                            const SizedBox(width: MySpacing.xxs),
                            Text(
                              cot == null ? '${comercio.demoraEstimadaMin} min' : '${cot.minutosEstimados} min',
                              style: gris,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Symbols.sports_motorsports, size: 16, color: MyColors.tertiary),
                            const SizedBox(width: MySpacing.xxs),
                            Flexible(
                              child: Text(
                                cot == null
                                ? 'Envío según tu dirección'
                                : cot.envioGratis
                                    ? 'Envío gratis con Plus'
                                    : 'Envío ${Formato.pesos(cot.costoEnvio)}',
                                style: MyType.bodyMd.copyWith(
                                  color: cot == null ? MyColors.secondary : MyColors.tertiary,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarcoPortada extends StatelessWidget {
  const _MarcoPortada({required this.conFoto, required this.child});

  final bool conFoto;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      conFoto ? AspectRatio(aspectRatio: 7 / 4, child: child) : SizedBox(height: 92, child: child);
}

/// La "portada" de un local que todavía no subió la suya.
class _PortadaDibujada extends StatelessWidget {
  const _PortadaDibujada({required this.comida});

  final Comida? comida;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MyColors.primaryFixed,
        borderRadius: BorderRadius.circular(MyRadius.card),
      ),
      padding: const EdgeInsets.only(right: MySpacing.xl),
      alignment: Alignment.bottomRight,
      child: comida == null
          ? Padding(
              padding: const EdgeInsets.only(bottom: MySpacing.lg),
              child: Icon(Symbols.storefront, size: 40, color: MyColors.onPrimaryFixed),
            )
          : Image.asset(
              comida!.asset,
              package: 'my_ui',
              height: 80,
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
              filterQuality: FilterQuality.high,
            ),
    );
  }
}

/// La silueta de dos locales mientras llegan.
class _LocalesCargando extends StatelessWidget {
  const _LocalesCargando();

  @override
  Widget build(BuildContext context) => MyGrilla(
        anchoMinimo: 290,
        maxColumnas: 4,
        espacio: MySpacing.md,
        children: const [
          MyHueso(alto: 260, radio: MyRadius.card),
          MyHueso(alto: 260, radio: MyRadius.card),
        ],
      );
}

/// Cabecera amarilla del inicio: a dónde se lleva, las novedades y el saludo
/// con una comida que va cambiando.
class _CabeceraInicio extends StatelessWidget {
  const _CabeceraInicio({required this.nombre, required this.direccion, required this.onDireccion});

  final String nombre;
  final String direccion;
  final VoidCallback onDireccion;

  static final _platos = [
    for (final p in ['hamburguesa', 'pizza', 'lomo', 'empanadas', 'helado'])
      AssetImage('assets/platos/$p.webp', package: 'my_ui'),
  ];

  @override
  Widget build(BuildContext context) {
    final negro = MyColors.onPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onDireccion,
                borderRadius: BorderRadius.circular(MyRadius.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Entregar en', style: MyType.bodySm.copyWith(color: negro.withValues(alpha: 0.8))),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            direccion,
                            style: MyType.headlineSm.copyWith(color: negro),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(Symbols.keyboard_arrow_down, color: negro),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: MySpacing.sm),
            const MiCampanita(size: 44),
          ],
        ),
        const SizedBox(height: MySpacing.sm),
        SizedBox(
          height: 104,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Un nombre largo se achica antes que cortarse.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        nombre.isEmpty ? '¡Hola!' : 'Hola, $nombre',
                        style: MyType.displayLg.copyWith(color: negro, fontSize: 32),
                        maxLines: 1,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('¿Qué pedimos hoy?', style: MyType.bodyLg.copyWith(color: negro)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MySpacing.xs),
              SizedBox(width: 132, height: 104, child: MyFotosQueRotan(imagenes: _platos)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tarjeta chica del carrusel de ofertas: la foto, el descuento y poco más.
///
/// No repite la tarjeta grande a propósito: acá lo que vende es el número, y
/// el local completo está más abajo en la lista de siempre.
class _TarjetaOferta extends StatelessWidget {
  const _TarjetaOferta({required this.comercio});

  final Comercio comercio;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 186,
      child: MyCard(
        padding: EdgeInsets.zero,
        onTap: () => context.go('/cliente/local/${comercio.id}'),
        child: Opacity(
          opacity: comercio.abierto ? 1 : 0.6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 104,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MyImagen(
                      url: comercio.portadaUrl ?? comercio.logoUrl,
                      radio: MyRadius.card,
                      icono: Symbols.restaurant,
                    ),
                    Positioned(
                      left: MySpacing.xs,
                      top: MySpacing.xs,
                      child: MyBadge('${comercio.descuento}% OFF', icon: Symbols.sell),
                    ),
                    if (!comercio.abierto)
                      const Positioned(
                        right: MySpacing.xs,
                        top: MySpacing.xs,
                        child: MyBadge('Cerrado', tone: MyBadgeTone.dark, dot: true),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(MySpacing.sm, MySpacing.sm, MySpacing.sm, MySpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(comercio.nombre, style: MyType.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      comercio.rubro,
                      style: MyType.bodySm.copyWith(color: MyColors.secondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
