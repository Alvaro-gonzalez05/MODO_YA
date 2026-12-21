import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import 'carrito.dart';
import 'direcciones_page.dart';

/// Carrito y checkout (D3).
///
/// Del diseño no están la propina ni el cupón (no existen en el sistema). El
/// cliente elige con qué paga y el pedido le llega al local en el momento; el
/// cobro lo registra después la administración (ver migración 0027).
class CarritoPage extends ConsumerStatefulWidget {
  const CarritoPage({super.key});

  @override
  ConsumerState<CarritoPage> createState() => _CarritoPageState();
}

class _CarritoPageState extends ConsumerState<CarritoPage> {
  late final _nota = TextEditingController(text: ref.read(carritoProvider).nota);
  // Si queda un solo medio de pago, no tiene sentido hacerlo elegir algo que
  // ya está decidido: viene marcado.
  MetodoPago? _metodo =
      MetodoPago.delCliente.length == 1 ? MetodoPago.delCliente.first : null;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    final carrito = ref.read(carritoProvider);
    final direccion = ref.read(direccionActualProvider);
    if (direccion == null) {
      mostrarError(context, 'Elegí a dónde te lo llevamos.');
      return;
    }
    final metodo = _metodo;
    if (metodo == null) {
      mostrarError(context, 'Elegí cómo vas a pagar.');
      return;
    }
    final clave = (comercioId: carrito.comercio!.id, direccionId: direccion.id);
    final cot = ref.read(cotizacionEnvioProvider(clave)).value;
    if (cot == null) {
      mostrarError(context, 'Todavía estamos calculando el envío. Esperá un segundo.');
      return;
    }
    try {
      final id = await ref.read(pedidosRepositoryProvider).crear(
            comercioId: carrito.comercio!.id,
            direccionId: direccion.id,
            items: carrito.items,
            metodo: metodo,
            nota: _nota.text,
            // El envío que el cliente está viendo en el resumen. Si cambió en
            // el medio (el fondo de Plus del local se consumió con otro
            // pedido), el servidor corta y acá se vuelve a cotizar: el total
            // no le puede cambiar en silencio camino a la pantalla de pago.
            envioEsperado: cot.costoEnvio,
          );
      ref.read(carritoProvider.notifier).vaciar();
      if (!mounted) return;

      // Con tarjeta el pedido queda esperando el pago: recién le llega al
      // local cuando la tarjeta aprueba.
      if (metodo == MetodoPago.mercadoPago) {
        context.go('/cliente/pagar/$id');
        return;
      }

      MySonidos.tocar(MySonido.pedidoConfirmado);
      await mostrarExito(
        context,
        titulo: '¡Pedido confirmado!',
        mensaje: 'Ya lo enviamos a ${carrito.comercio!.nombre}.',
      );
      if (mounted) context.go('/cliente/pedidos/$id');
    } catch (e) {
      // MY007: el envío cambió entre la cotización y el "Confirmar". Se vuelve
      // a cotizar antes de mostrar el error, así el resumen ya tiene el número
      // nuevo cuando el cliente lee el mensaje y vuelve a tocar.
      if (e is ErrorModoYa && e.codigo == 'MY007') {
        ref.invalidate(cotizacionEnvioProvider(clave));
      }
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final carrito = ref.watch(carritoProvider);
    final notifier = ref.read(carritoProvider.notifier);
    final direccion = ref.watch(direccionActualProvider);

    void volver() => context.canPop()
        ? context.pop()
        : context.go(carrito.comercio == null ? '/cliente' : '/cliente/local/${carrito.comercio!.id}');

    if (carrito.vacio) {
      return MyPantallaClara(
        child: MyPagina(
          volver: () => context.go('/cliente'),
          titulo: 'Tu pedido',
          conDock: false,
          children: [
            MyEmptyState(
              icon: Symbols.shopping_bag,
              title: 'Tu carrito está vacío',
              message: 'Entrá a un local y agregá lo que quieras.',
              action: MyBoton(
                label: 'Ver locales',
                icon: Symbols.storefront,
                onPressed: () => context.go('/cliente'),
              ),
            ),
          ],
        ),
      );
    }

    final cotAsync = direccion == null
        ? null
        : ref.watch(cotizacionEnvioProvider((comercioId: carrito.comercio!.id, direccionId: direccion.id)));
    final cot = cotAsync?.value;

    final productos = MyCard(
      padding: const EdgeInsets.symmetric(horizontal: MySpacing.md, vertical: MySpacing.xs),
      child: Column(
        children: [
          for (final i in carrito.items) ...[
            _RenglonDelPedido(
              key: ValueKey(i.clave),
              item: i,
              onCantidad: (c) => notifier.cambiarCantidad(i.clave, c),
            ),
            if (i != carrito.items.last) const Divider(height: 1),
          ],
        ],
      ),
    );

    final entrega = direccion == null
        ? MyCard(
            onTap: () => context.go('/cliente/direcciones'),
            child: Row(
              children: [
                const MyIconoCaja(Symbols.add_location, circular: true),
                const SizedBox(width: MySpacing.sm),
                Expanded(child: Text('Agregá tu dirección', style: MyType.labelLg)),
                Icon(Symbols.chevron_right, color: MyColors.claroTextoSecundario),
              ],
            ),
          )
        : MyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(iconoDeAlias(direccion.alias), color: MyColors.primary, fill: 1),
                    const SizedBox(width: MySpacing.xs),
                    Expanded(
                      child: Text(direccion.calle, style: MyType.headlineSm, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: MySpacing.xs),
                    MyBadge(direccion.alias, tone: MyBadgeTone.info),
                  ],
                ),
                if (direccion.referencia != null)
                  Padding(
                    padding: const EdgeInsets.only(top: MySpacing.xxs, left: 28),
                    child: Text('"${direccion.referencia}"', style: MyType.bodySm.copyWith(color: MyColors.claroTextoSecundario)),
                  ),
                // En el celular el mapa empujaba el total abajo de todo, y la
                // dirección ya está escrita y elegida.
                if (!context.esMovil) ...[
                  const SizedBox(height: MySpacing.sm),
                  MyMapaVista(alto: 130, marcadores: [MyMarcador(punto: LatLng(direccion.lat, direccion.lng), icono: Symbols.home)]),
                ],
              ],
            ),
          );

    final nota = TextField(
      controller: _nota,
      onChanged: notifier.setNota,
      maxLines: 2,
      minLines: 1,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: 'Ej.: tocá timbre, el portero no anda',
        prefixIcon: Icon(Symbols.edit_note, size: 20),
        fillColor: MyColors.claroSuperficieAlt,
      ),
    );

    final pago = MyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('¿Cómo pagás?', style: MyType.headlineSm),
          const SizedBox(height: MySpacing.sm),
          for (final m in MetodoPago.delCliente) ...[
            _OpcionPago(metodo: m, elegido: _metodo == m, onTap: () => setState(() => _metodo = m)),
            if (m != MetodoPago.delCliente.last) const SizedBox(height: MySpacing.xs),
          ],
        ],
      ),
    );

    // El local regala el envío a los clientes con Plus, y este todavía no lo
    // tiene: se le muestra cuánto se ahorraría.
    final ofertaPlus = cot != null && cot.puedeAhorrar
        ? MyCard(
            color: MyColors.dock,
            child: Row(
              children: [
                Icon(Symbols.local_shipping, color: MyColors.primary, fill: 1),
                const SizedBox(width: MySpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Con MODO YA Plus este envío te salía gratis',
                        style: MyType.labelLg.copyWith(color: MyColors.inverseOnSurface),
                      ),
                      Text(
                        'Te ahorrabas ${Formato.pesos(cot.costoEnvioReal)} en este pedido.',
                        style: MyType.bodySm.copyWith(color: MyColors.inverseOnSurface.withValues(alpha: 0.72)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: MySpacing.sm),
                MyBoton(label: 'Ver Plus', onPressed: () => context.go('/cliente/plus')),
              ],
            ),
          )
        : null;

    final resumen = MyCard(
      child: Column(
        children: [
          _Linea('Productos', Formato.pesos(carrito.subtotal)),
          _Linea(
            'Envío MODO YA',
            cotAsync == null
                ? '—'
                : cotAsync.isLoading
                    ? '…'
                    : cot == null
                        ? 'No disponible'
                        : cot.envioGratis
                            ? 'Gratis con Plus'
                            : Formato.pesos(cot.costoEnvio),
          ),
          if (cot != null) _Linea('Llega en', '~${cot.minutosEstimados} min'),
          const Divider(height: MySpacing.lg),
          Row(
            children: [
              Text('Total', style: MyType.headlineMd),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: MyNumeroAnimado(
                    valor: carrito.subtotal + (cot?.costoEnvio ?? 0),
                    formato: Formato.pesos,
                    style: MyType.priceHero.copyWith(color: MyColors.onSurface),
                  ),
                ),
              ),
            ],
          ),
          if (cotAsync?.hasError ?? false)
            Padding(
              padding: const EdgeInsets.only(top: MySpacing.xs),
              child: Text('${cotAsync!.error}', style: MyType.bodySm.copyWith(color: MyColors.claroError)),
            ),
        ],
      ),
    );

    // Por qué el botón está apagado, al lado del botón: antes solo se decía
    // cuando el local había cerrado, y sin dirección no se entendía nada.
    final motivo = !(carrito.comercio?.abierto ?? true)
        ? 'El local cerró. Probá más tarde.'
        : direccion == null
            ? 'Elegí a dónde te lo llevamos.'
            : cot == null && !(cotAsync?.hasError ?? false)
                ? 'Calculando el envío…'
                : null;
    final confirmar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MyBotonAccion(
          label: 'Confirmar pedido',
          icon: Symbols.shopping_bag,
          onPressed: (direccion == null || cot == null || !(carrito.comercio?.abierto ?? false)) ? null : _confirmar,
        ),
        if (motivo != null)
          Padding(
            padding: const EdgeInsets.only(top: MySpacing.xs),
            child: Text(
              motivo,
              style: MyType.bodySm.copyWith(
                color: carrito.comercio?.abierto ?? true ? MyColors.claroTextoSecundario : MyColors.claroError,
              ),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );

    Widget titulo(String t, {String? accion, VoidCallback? onAccion}) => Padding(
          padding: const EdgeInsets.only(bottom: MySpacing.sm),
          child: MySectionHeader(title: t, actionLabel: accion, onAction: onAccion),
        );

    const espacio = SizedBox(height: MySpacing.lg);
    final movil = context.esMovil;
    final izquierda = [
      titulo('Productos (${carrito.cantidad})', accion: 'Agregar más', onAccion: volver),
      productos,
      espacio,
      titulo(
        'Dirección de entrega',
        accion: direccion == null ? null : 'Cambiar',
        onAccion: () => mostrarElegirDireccion(context),
      ),
      entrega,
      espacio,
      titulo('Nota (opcional)'),
      nota,
    ];
    final derecha = [
      if (ofertaPlus != null) ...[ofertaPlus, espacio],
      titulo('Resumen'),
      resumen,
      const SizedBox(height: MySpacing.md),
      pago,
      // En el celular el botón va en la barra fija de abajo.
      if (!movil) ...[espacio, confirmar],
    ];

    final pagina = MyPagina(
      volver: volver,
      rotulo: carrito.comercio!.nombre,
      titulo: 'Tu pedido',
      bajada: movil ? null : 'Revisá y confirmá',
      anchoMaximo: 1180,
      conDock: false,
      children: movil
          ? [...izquierda, espacio, ...derecha]
          : [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: izquierda)),
                  const SizedBox(width: MySpacing.lg),
                  Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: derecha)),
                ],
              ),
            ],
    );

    if (!movil) return MyPantallaClara(child: pagina);

    // El celular: el pedido es largo (productos, mapa, nota, resumen) y el
    // botón quedaba al final de todo. Ahora el total y "Confirmar pedido"
    // están siempre a la vista.
    return MyPantallaClara(
      child: Column(
        children: [
          Expanded(child: pagina),
          DecoratedBox(
            decoration: BoxDecoration(
              color: MyColors.claroSuperficie,
              border: Border(top: BorderSide(color: MyColors.claroBorde)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(MySpacing.screenEdge, MySpacing.sm, MySpacing.screenEdge, MySpacing.sm),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Total', style: MyType.headlineSm)),
                        MyNumeroAnimado(
                          valor: carrito.subtotal + (cot?.costoEnvio ?? 0),
                          formato: Formato.pesos,
                          style: MyType.headlineMd.copyWith(color: MyColors.claroAcento),
                        ),
                      ],
                    ),
                    const SizedBox(height: MySpacing.xs),
                    confirmar,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un plato del pedido. Al sacarlo —con el tacho o deslizándolo con el dedo—
/// se pone rojo, se va hacia la izquierda y los de abajo suben.
class _RenglonDelPedido extends StatefulWidget {
  const _RenglonDelPedido({super.key, required this.item, required this.onCantidad});

  final ItemCarrito item;
  final ValueChanged<int> onCantidad;

  @override
  State<_RenglonDelPedido> createState() => _RenglonDelPedidoState();
}

class _RenglonDelPedidoState extends State<_RenglonDelPedido> {
  final _borrable = GlobalKey<MyBorrableState>();

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    return MyBorrable(
      key: _borrable,
      alBorrar: () => widget.onCantidad(0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MySpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MyImagen(url: i.producto.fotoUrl, ancho: 84, alto: 84, radio: 20, icono: Symbols.restaurant),
            const SizedBox(width: MySpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Formato.conMayuscula(i.producto.nombre),
                    style: MyType.labelLg,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (i.elegidas.isNotEmpty)
                    Text(
                      i.elegidas.map((o) => o.nombre).join(', '),
                      style: MyType.bodySm.copyWith(color: MyColors.claroTextoSecundario),
                    ),
                  if (i.nota != null)
                    Text('"${i.nota}"', style: MyType.bodySm.copyWith(fontStyle: FontStyle.italic)),
                  const SizedBox(height: MySpacing.xs),
                  Row(
                    children: [
                      MyStepper(
                        valor: i.cantidad,
                        compacto: true,
                        conQuitar: true,
                        onChanged: (c) => c > 0 ? widget.onCantidad(c) : _borrable.currentState?.borrar(),
                      ),
                      const SizedBox(width: MySpacing.xs),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(Formato.pesos(i.subtotal), style: MyType.headlineSm),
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
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea(this.label, this.valor);

  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: MySpacing.xs),
        child: Row(
          children: [
            Text(label, style: MyType.bodyMd.copyWith(color: MyColors.claroTextoSecundario)),
            const Spacer(),
            Text(valor, style: MyType.labelLg),
          ],
        ),
      );
}

/// Una opción de pago: tarjeta grande y tocable, marcada en amarillo cuando
/// está elegida.
class _OpcionPago extends StatelessWidget {
  const _OpcionPago({required this.metodo, required this.elegido, required this.onTap});

  final MetodoPago metodo;
  final bool elegido;
  final VoidCallback onTap;

  IconData get _icono => switch (metodo) {
        MetodoPago.mercadoPago => Symbols.credit_card,
        MetodoPago.efectivo => Symbols.payments,
        MetodoPago.tarjeta => Symbols.point_of_sale,
        MetodoPago.transferencia => Symbols.account_balance,
        _ => Symbols.wallet,
      };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: elegido ? MyColors.primaryFixed : MyColors.claroSuperficieAlt,
      borderRadius: BorderRadius.circular(MyRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MyRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(MySpacing.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MyRadius.lg),
            border: Border.all(color: elegido ? MyColors.primary : Colors.transparent, width: 2),
          ),
          child: Row(
            children: [
              Icon(_icono, color: elegido ? MyColors.onPrimaryFixed : MyColors.claroTextoSecundario),
              const SizedBox(width: MySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(metodo.label, style: MyType.labelLg),
                    Text(metodo.detalle, style: MyType.bodySm.copyWith(color: MyColors.claroTextoSecundario)),
                  ],
                ),
              ),
              Icon(
                elegido ? Symbols.radio_button_checked : Symbols.radio_button_unchecked,
                color: elegido ? MyColors.onPrimaryFixed : MyColors.claroTextoSecundario,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
