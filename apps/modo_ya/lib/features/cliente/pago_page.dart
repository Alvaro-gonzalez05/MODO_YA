import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../../comun/formulario_tarjeta.dart';
import 'pedir_mandado_page.dart';

/// Lo que hay que cobrar: un pedido o un mandado (0088). Para el cliente es la
/// misma pantalla; cambia qué dice y a dónde vuelve.
class _Cobro {
  _Cobro.pedido(Pedido p)
      : nombre = 'el pedido',
        total = p.total,
        espera = p.estado == EstadoPedido.pendientePago,
        cancelado = p.estado == EstadoPedido.cancelado,
        alAprobar = 'el pedido le llega a ${p.comercioNombre}',
        aprobado = 'Ya le avisamos a ${p.comercioNombre}.',
        ruta = '/cliente/pedidos/${p.id}',
        resumen = _Resumen(pedido: p);

  _Cobro.mandado(Envio e)
      : nombre = 'el mandado',
        total = e.total,
        espera = e.esperaElPago,
        cancelado = e.estado == EstadoEnvio.cancelado,
        alAprobar = 'te buscamos un rider',
        aprobado = null,
        ruta = '/cliente/mandados',
        resumen = _ResumenMandado(mandado: e);

  final String nombre;
  final int total;
  final bool espera;
  final bool cancelado;

  /// "Si lo aprueba, …".
  final String alAprobar;

  /// Null en un mandado: ahí se muestra que ya estamos buscando rider.
  final String? aprobado;
  final String ruta;
  final Widget resumen;
}

/// Pago con tarjeta, dentro de la app.
///
/// El pedido (o el mandado) ya está creado y esperando el pago: si la tarjeta
/// rebota, el local no llega a verlo, o no sale ningún rider, y se puede probar
/// con otra.
class PagoPage extends ConsumerWidget {
  const PagoPage({super.key, required this.id, this.esMandado = false});

  final String id;
  final bool esMandado;

  Future<String?> _pagar(BuildContext context, WidgetRef ref, _Cobro cobro, DatosTarjeta d) async {
    try {
      final repo = ref.read(pagosRepositoryProvider);
      final r = d.guardada != null
          ? await repo.pagarConTarjetaGuardada(
              id: id,
              esMandado: esMandado,
              tarjeta: d.guardada!,
              codigo: d.codigo,
              cuotas: d.cuotas,
            )
          : await repo.pagarConTarjetaNueva(
              id: id,
              esMandado: esMandado,
              numero: d.numero,
              titular: d.titular,
              mes: d.mes,
              anio: d.anio,
              codigo: d.codigo,
              documento: d.documento,
              cuotas: d.cuotas,
              guardar: d.guardar,
              marca: d.marca,
            );

      if (r.enRevision) {
        // El cobro **ya se hizo** y el banco lo está mirando. Antes esto caía
        // en la tarjeta roja de error con el botón habilitado: el cliente lo
        // leía como un fallo, volvía a tocar "Pagar" y se le cobraba dos veces
        // (hallazgo A3). Al invalidar, la pantalla se rearma mostrando que el
        // pago está en revisión en lugar de pedir la tarjeta otra vez.
        ref.invalidate(estadoDelPagoProvider(id));
        return null;
      }
      if (!r.aprobado) return r.detalle ?? 'El pago fue rechazado.';
      if (!context.mounted) return null;

      MySonidos.tocar(MySonido.pedidoConfirmado);
      if (cobro.aprobado case final aprobado?) {
        await mostrarExito(
          context,
          titulo: '¡Pago aprobado!',
          mensaje: r.simulado
              ? 'Pago de prueba: todavía no están las credenciales de Mercado Pago.'
              : aprobado,
        );
      } else {
        await mostrarBuscandoRider(context);
      }
      if (context.mounted) context.go(cobro.ruta);
      return null;
    } catch (e) {
      return e is ErrorModoYa ? e.mensaje : 'No se pudo completar el pago.';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cobro = esMandado
        ? ref.watch(envioProvider(id)).whenData((e) => e == null ? null : _Cobro.mandado(e))
        : ref.watch(pedidoProvider(id)).whenData((p) => p == null ? null : _Cobro.pedido(p));
    final pagoEnRevision = ref.watch(estadoDelPagoProvider(id)).value == 'en_revision';

    return MyPantallaClara(
      child: MyPagina(
        volver: () => context.go(esMandado ? '/cliente/mandados' : '/cliente'),
        rotulo: 'Pago seguro',
        titulo: 'Pagar con tarjeta',
        conDock: false,
        anchoMaximo: 560,
        children: [
          MyAsync(
            valor: cobro,
            onReintentar: () => ref.invalidate(esMandado ? envioProvider(id) : pedidoProvider(id)),
            datos: (cobro) {
              if (cobro == null) {
                return const MyCard(
                  child: MyEmptyState(icon: Symbols.error, title: 'No encontramos lo que ibas a pagar', message: ''),
                );
              }
              if (!cobro.espera) {
                // Ya se pagó (o se canceló): no hay nada que cobrar.
                return MyCard(
                  child: MyEmptyState(
                    icon: cobro.cancelado ? Symbols.cancel : Symbols.check_circle,
                    title: cobro.cancelado ? 'Se canceló ${cobro.nombre}' : 'Ya está pago',
                    message: 'Podés ver cómo viene en "${esMandado ? 'Mis mandados' : 'Mis pedidos'}".',
                    action: MyBoton(
                      label: 'Ver ${cobro.nombre}',
                      onPressed: () => context.go(cobro.ruta),
                    ),
                  ),
                );
              }
              if (pagoEnRevision) {
                // Hay un cobro hecho y el banco no contestó todavía. Volver a
                // mostrar el formulario es invitar a pagar dos veces el mismo
                // pedido, y la base ya no lo permitiría igual
                // (`tomar_el_cobro`). Cuando el pago se resuelve cambia de
                // estado y esta pantalla se va sola: el provider está en vivo.
                return MyCard(
                  child: MyEmptyState(
                    icon: Symbols.hourglass_top,
                    title: 'El banco está revisando tu pago',
                    // "Ya cobramos" y "si no sale no se te cobra" juntos se
                    // contradecían: lo que hay es un cobro que el banco todavía
                    // puede rechazar.
                    message: 'No lo pagues de nuevo: el cobro de ${Formato.pesos(cobro.total)} ya está '
                        'hecho y el banco lo está revisando. Si lo aprueba, ${cobro.alAprobar}; '
                        'si no, no se te cobra nada.',
                    action: MyBoton(
                      label: 'Ver ${cobro.nombre}',
                      onPressed: () => context.go(cobro.ruta),
                    ),
                  ),
                );
              }
              return FormularioTarjeta(
                etiquetaBoton: 'Pagar ${Formato.pesos(cobro.total)}',
                debajoDelTotal: cobro.resumen,
                onPagar: (d) => _pagar(context, ref, cobro, d),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    return MyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Productos', style: MyType.bodyMd)),
              Text(Formato.pesos(pedido.subtotal), style: MyType.bodyMd),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(child: Text('Envío', style: MyType.bodyMd)),
              if (pedido.envioCubierto > 0)
                const MyBadge('Gratis con Plus', tone: MyBadgeTone.success)
              else
                Text(Formato.pesos(pedido.costoEnvio), style: MyType.bodyMd),
            ],
          ),
          const Divider(),
          Row(
            children: [
              Expanded(child: Text('Total', style: MyType.headlineSm)),
              Text(Formato.pesos(pedido.total), style: MyType.headlineMd.copyWith(color: MyColors.tertiary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResumenMandado extends StatelessWidget {
  const _ResumenMandado({required this.mandado});

  final Envio mandado;

  @override
  Widget build(BuildContext context) {
    final e = mandado;
    return MyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if ((e.origen.referencia ?? '').isNotEmpty) ...[
            Text(e.origen.referencia!, style: MyType.labelLg),
            const SizedBox(height: 2),
          ],
          Text(
            'De ${e.origen.calle} a ${e.destino.calle}',
            style: MyType.bodyMd.copyWith(color: MyColors.secondary),
          ),
          const Divider(),
          Row(
            children: [
              Expanded(child: Text('Total', style: MyType.headlineSm)),
              Text(Formato.pesos(e.total), style: MyType.headlineMd.copyWith(color: MyColors.tertiary)),
            ],
          ),
          const SizedBox(height: MySpacing.xs),
          Text(
            'Si no conseguimos un rider te devolvemos la plata a la tarjeta.',
            style: MyType.bodySm.copyWith(color: MyColors.secondary),
          ),
        ],
      ),
    );
  }
}
