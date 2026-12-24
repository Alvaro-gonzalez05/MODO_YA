import 'package:supabase_flutter/supabase_flutter.dart';

import '../backend.dart';
import '../models/models.dart';

/// Lo que cobró Mercado Pago por un pedido y cuánto se devolvió.
///
/// Va aparte del pedido porque solo le importa a la administración, y porque
/// `v_pedidos` no distingue "nunca se acreditó" de "ya se devolvió": la ficha de
/// un pedido devuelto decía que el pago todavía no había entrado.
class PagoDePedido {
  const PagoDePedido({
    required this.id,
    required this.monto,
    required this.estado,
    this.devuelto = 0,
    this.devolucionPedidaEn,
    this.devueltoEn,
    this.error,
  });

  final String id;
  final int monto;

  /// `pendiente`, `acreditado`, `rechazado` o `reembolsado`.
  final String estado;
  final int devuelto;

  /// La devolución entera, la que sale sola al rechazar o cancelar.
  final DateTime? devolucionPedidaEn;
  final DateTime? devueltoEn;
  final String? error;

  bool get cobrado => estado == 'acreditado' || estado == 'reembolsado';
  bool get devueltoEntero => estado == 'reembolsado';

  /// Se está devolviendo entero y todavía no salió.
  bool get devolviendo => devolucionPedidaEn != null && devueltoEn == null && !devueltoEntero;

  /// Lleva más de lo normal: sale en un minuto o algo pasa.
  bool get trabada =>
      devolviendo && DateTime.now().difference(devolucionPedidaEn!) > const Duration(minutes: 10);

  factory PagoDePedido.fromRow(Map<String, dynamic> f) => PagoDePedido(
        id: Fila.texto(f, 'id'),
        monto: Fila.entero(f, 'monto'),
        estado: Fila.texto(f, 'estado'),
        devuelto: Fila.entero(f, 'monto_reembolsado'),
        devolucionPedidaEn: Fila.fechaOpcional(f, 'reembolso_pedido_en'),
        devueltoEn: Fila.fechaOpcional(f, 'reembolsado_en'),
        error: Fila.textoOpcional(f, 'reembolso_error'),
      );
}

/// Una devolución que decidió la administración, de una parte o de todo (0085).
class Devolucion {
  const Devolucion({
    required this.id,
    required this.pagoId,
    required this.pedidoId,
    required this.monto,
    required this.cargoLocal,
    required this.motivo,
    required this.pedidaEn,
    this.devueltaEn,
    this.error,
  });

  final String id;
  final String pagoId;
  final String pedidoId;
  final int monto;

  /// Cuánto de eso se le descuenta al local. 0 = lo pone MODO YA.
  final int cargoLocal;
  final String motivo;
  final DateTime pedidaEn;
  final DateTime? devueltaEn;
  final String? error;

  bool get salio => devueltaEn != null;

  /// Mercado Pago dijo que no, o hace rato que no contesta.
  bool get trabada =>
      !salio && (error != null || DateTime.now().difference(pedidaEn) > const Duration(minutes: 10));

  factory Devolucion.fromRow(Map<String, dynamic> f) => Devolucion(
        id: Fila.texto(f, 'id'),
        pagoId: Fila.texto(f, 'pago_id'),
        pedidoId: Fila.texto(f, 'pedido_id'),
        monto: Fila.entero(f, 'monto'),
        cargoLocal: Fila.entero(f, 'cargo_local'),
        motivo: Fila.texto(f, 'motivo'),
        pedidaEn: Fila.fecha(f, 'pedida_en'),
        devueltaEn: Fila.fechaOpcional(f, 'devuelta_en'),
        error: Fila.textoOpcional(f, 'error'),
      );
}

/// Una devolución que no salió, para la lista de lo que hay que resolver.
/// Es de un pedido o, si tiene [envioId], de un mandado.
typedef DevolucionTrabada = ({String? pedidoId, String? envioId, String codigo, String cliente, int monto});

/// Qué le falta a un local para poder vender.
class EstadoDeLocal {
  const EstadoDeLocal({required this.conHorarios, required this.productos, this.motivo});

  final bool conHorarios;
  final int productos;

  /// Por qué se lo suspendió o no se lo aprobó.
  final String? motivo;

  bool get puedeVender => conHorarios && productos > 0;

  factory EstadoDeLocal.fromRow(Map<String, dynamic> f) {
    int cuantos(String tabla) =>
        ((f[tabla] as List?)?.firstOrNull as Map?)?['count'] as int? ?? 0;
    return EstadoDeLocal(
      conHorarios: cuantos('horarios_comercio') > 0,
      productos: cuantos('productos'),
      motivo: Fila.textoOpcional(f, 'motivo_rechazo'),
    );
  }
}

/// Un aviso de los que le llegan a la administración (0085): el mismo que
/// sonó en el celular.
class AvisoDelPanel {
  const AvisoDelPanel({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.cuerpo,
    required this.creadoEn,
    required this.leido,
    this.ruta,
  });

  final String id;
  final String tipo;
  final String titulo;
  final String cuerpo;
  final DateTime creadoEn;
  final bool leido;
  final String? ruta;

  factory AvisoDelPanel.fromRow(Map<String, dynamic> f) => AvisoDelPanel(
        id: Fila.texto(f, 'id'),
        tipo: Fila.texto(f, 'tipo'),
        titulo: Fila.texto(f, 'titulo'),
        cuerpo: Fila.texto(f, 'cuerpo'),
        creadoEn: Fila.fecha(f, 'creado_en'),
        leido: f['leido_en'] != null,
        ruta: Fila.textoOpcional(f, 'ruta'),
      );
}

/// Los avisos que se pueden apagar. `tipo` es el de `avisos.tipo` en la base:
/// si se agrega uno en `avisos_del_panel()`, va también acá.
enum TipoDeAviso {
  reclamo('reclamo', 'Reclamos'),
  web('web', 'Alguien se anota en la web'),
  solicitud('solicitud', 'Un local pide sumar un rider'),
  sinAceptar('sin_aceptar', 'Un local no acepta un pedido'),
  documento('documento', 'Papeles de riders'),
  abandono('abandono', 'Un rider se baja de un envío'),
  devolucion('devolucion', 'Una devolución que no sale');

  const TipoDeAviso(this.wire, this.rotulo);
  final String wire;
  final String rotulo;
}

/// Cada cuánto le paga la administración a un local.
enum CadaCuanto {
  semana('Semana'),
  quincena('Quincena'),
  mes('Mes');

  const CadaCuanto(this.rotulo);
  final String rotulo;

  /// El último día del período que ya se cerró: hasta ahí es lo que toca pagar.
  DateTime cierre(DateTime hoy) => switch (this) {
        semana => DateTime(hoy.year, hoy.month, hoy.day - hoy.weekday),
        // Del 1 al 15 y del 16 a fin de mes.
        quincena => hoy.day > 15 ? DateTime(hoy.year, hoy.month, 15) : DateTime(hoy.year, hoy.month, 0),
        mes => DateTime(hoy.year, hoy.month, 0),
      };

  /// Cuándo le vuelve a tocar.
  DateTime proximoPago(DateTime hoy) => switch (this) {
        semana => DateTime(hoy.year, hoy.month, hoy.day + 8 - hoy.weekday),
        quincena => hoy.day > 15 ? DateTime(hoy.year, hoy.month + 1) : DateTime(hoy.year, hoy.month, 16),
        mes => DateTime(hoy.year, hoy.month + 1),
      };

  static CadaCuanto fromWire(String? v) => values.asNameMap()[v] ?? semana;
}

/// Lo de hoy en números, para el inicio.
typedef HoyEnPlata = ({int pedidos, int vendido, int paraModoYa});

/// Lo que solo usa el panel de la administración.
class PanelRepository {
  const PanelRepository();

  SupabaseClient get _db => Backend.db;

  /// La app se publica en las tiendas y la base se actualiza por separado: hasta
  /// que se aplique 0085 estas tablas no existen, y eso no puede tirar abajo la
  /// pantalla. Cualquier otro error sigue siendo un error.
  static Future<T> _siExiste<T>(Future<T> Function() leer, T vacio) async {
    try {
      return await leer();
    } on PostgrestException catch (e) {
      if (const {'PGRST205', 'PGRST202', '42P01', '42703'}.contains(e.code)) return vacio;
      rethrow;
    }
  }

  static const _pago = 'id, codigo, cliente_nombre, pagos!pedidos_pago_id_fkey(*)';

  Stream<PagoDePedido?> watchPago(String pedidoId) => enVivo(
        canal: 'pago-de-$pedidoId',
        tablas: const ['pagos'],
        leer: () async {
          final f = await _db.from('pedidos').select(_pago).eq('id', pedidoId).maybeSingle();
          final p = f?['pagos'] as Map?;
          return p == null ? null : PagoDePedido.fromRow(Map<String, dynamic>.from(p));
        },
      );

  Stream<List<Devolucion>> watchDevoluciones(String pedidoId) => enVivo(
        canal: 'devoluciones-$pedidoId',
        tablas: const ['devoluciones', 'pagos'],
        leer: () => _siExiste(
          () async => (await _db.from('devoluciones').select().eq('pedido_id', pedidoId).order('pedida_en'))
              .map(Devolucion.fromRow)
              .toList(),
          const [],
        ),
      );

  /// Las que no salieron: las enteras (rechazo, cancelación) y las que decidió
  /// la administración.
  Stream<List<DevolucionTrabada>> watchTrabadas() => enVivo(
        canal: 'devoluciones-trabadas',
        tablas: const ['pagos', 'devoluciones'],
        refrescarCada: const Duration(minutes: 5),
        leer: () async {
          final limite = DateTime.now().toUtc().subtract(const Duration(minutes: 10)).toIso8601String();
          final enteras = await _db
              .from('pedidos')
              .select('id, codigo, cliente_nombre, pagos!pedidos_pago_id_fkey!inner(monto, reembolso_pedido_en, reembolsado_en)')
              .not('pagos.reembolso_pedido_en', 'is', null)
              .isFilter('pagos.reembolsado_en', null)
              .lt('pagos.reembolso_pedido_en', limite);
          final mandados = await _db
              .from('pagos')
              .select('envio_id, monto, envios!inner(codigo, cliente_nombre)')
              .not('reembolso_pedido_en', 'is', null)
              .isFilter('reembolsado_en', null)
              .lt('reembolso_pedido_en', limite);
          final partes = await _siExiste(
            () => _db
                .from('devoluciones')
                .select('pedido_id, monto, pedidos(codigo, cliente_nombre)')
                .isFilter('devuelta_en', null)
                .or('error.not.is.null,pedida_en.lt.$limite'),
            const <Map<String, dynamic>>[],
          );
          return [
            for (final f in enteras)
              (
                pedidoId: Fila.texto(f, 'id'),
                envioId: null,
                codigo: Fila.texto(f, 'codigo'),
                cliente: Fila.textoOpcional(f, 'cliente_nombre') ?? 'un cliente',
                monto: Fila.entero(Map<String, dynamic>.from(f['pagos'] as Map), 'monto'),
              ),
            for (final f in mandados)
              (
                pedidoId: null,
                envioId: Fila.texto(f, 'envio_id'),
                codigo: '${(f['envios'] as Map)['codigo']}',
                cliente: '${(f['envios'] as Map)['cliente_nombre']}',
                monto: Fila.entero(f, 'monto'),
              ),
            for (final f in partes)
              (
                pedidoId: Fila.texto(f, 'pedido_id'),
                envioId: null,
                codigo: '${(f['pedidos'] as Map?)?['codigo'] ?? ''}',
                cliente: '${(f['pedidos'] as Map?)?['cliente_nombre'] ?? 'un cliente'}',
                monto: Fila.entero(f, 'monto'),
              ),
          ];
        },
      );

  /// Le devuelve [monto] al cliente. La base controla que no sea más de lo que
  /// queda; la plata la mueve la función `reembolsar`.
  Future<void> devolver({
    required String pedidoId,
    required int monto,
    required String motivo,
    required bool laPagaElLocal,
    String? reclamoId,
  }) =>
      intentar(() => _db.rpc('admin_devolver', params: {
            'p_pedido': pedidoId,
            'p_monto': monto,
            'p_motivo': motivo.trim(),
            'p_paga_local': laPagaElLocal,
            'p_reclamo': reclamoId,
          }));

  Future<void> reintentarDevolucion(String pagoId) =>
      intentar(() => _db.rpc('admin_reintentar_devolucion', params: {'p_pago': pagoId}));

  /// Qué tiene cargado cada local, por id.
  Stream<Map<String, EstadoDeLocal>> watchEstadoDeLocales() => enVivo(
        canal: 'estado-de-locales',
        tablas: const ['comercios', 'horarios_comercio', 'productos'],
        leer: () async => {
          for (final f in await _db
              .from('comercios')
              .select('id, motivo_rechazo, horarios_comercio(count), productos(count)'))
            Fila.texto(f, 'id'): EstadoDeLocal.fromRow(f),
        },
      );

  /// Por qué se suspendió a cada rider. Los que no tienen motivo no están.
  Future<Map<String, String>> motivosDeRiders() => intentar(() async => {
        for (final f in await _db.from('repartidores').select('id, motivo_rechazo').not('motivo_rechazo', 'is', null))
          Fila.texto(f, 'id'): Fila.texto(f, 'motivo_rechazo'),
      });

  Stream<Map<String, CadaCuanto>> watchAcuerdos() => enVivo(
        canal: 'acuerdos-de-pago',
        tablas: const ['acuerdos_de_pago'],
        leer: () => _siExiste(
          () async => {
            for (final f in await _db.from('acuerdos_de_pago').select())
              Fila.texto(f, 'comercio_id'): CadaCuanto.fromWire(f['cada'] as String?),
          },
          const {},
        ),
      );

  Future<void> acordar(String comercioId, CadaCuanto cada) => intentar(() => _db
      .from('acuerdos_de_pago')
      .upsert({'comercio_id': comercioId, 'cada': cada.name, 'actualizado_en': DateTime.now().toUtc().toIso8601String()}));

  Stream<HoyEnPlata> watchHoy() => enVivo(
        canal: 'hoy-en-plata',
        tablas: const ['pedidos', 'envios'],
        leer: () async {
          final ahora = DateTime.now();
          final desde = DateTime(ahora.year, ahora.month, ahora.day).toUtc().toIso8601String();
          final pedidos = await _db
              .from('pedidos')
              .select('subtotal, comision')
              .eq('estado', 'entregado')
              .gte('entregado_en', desde);
          final envios =
              await _db.from('envios').select('comision').eq('estado', 'entregado').gte('entregado_en', desde);
          int suma(List<Map<String, dynamic>> l, String c) => l.fold(0, (s, f) => s + Fila.entero(f, c));
          return (
            pedidos: pedidos.length,
            vendido: suma(pedidos, 'subtotal'),
            paraModoYa: suma(pedidos, 'comision') + suma(envios, 'comision'),
          );
        },
      );

  // ---- Avisos ----------------------------------------------------------------

  /// Los de la última semana (después se borran solos, 0080). `avisos` no está
  /// en Realtime porque la mueve cada pedido: se relee cuando cambia algo de lo
  /// que avisa, y cada minuto por lo que nace del reloj.
  Stream<List<AvisoDelPanel>> watchAvisos() => enVivo(
        canal: 'avisos-del-panel',
        tablas: const ['reclamos', 'preinscripciones', 'solicitudes_rider', 'documentos_repartidor'],
        refrescarCada: const Duration(minutes: 1),
        leer: () async => (await _db.from('avisos').select().order('creado_en', ascending: false).limit(50))
            .map(AvisoDelPanel.fromRow)
            .toList(),
      );

  Future<void> leerAvisos() => _siExiste(() async => _db.rpc('leer_mis_avisos'), null);

  /// Saca de la campanita un aviso, o todos si no se dice cuál.
  Future<void> borrarAvisos([String? id]) =>
      intentar(() => _db.rpc('borrar_mis_avisos', params: {'p_aviso': id}));

  Future<Set<String>> avisosApagados() => intentar(() => _siExiste(
        () async => {for (final f in await _db.from('avisos_apagados').select('tipo')) Fila.texto(f, 'tipo')},
        const <String>{},
      ));

  Future<void> prenderAviso(TipoDeAviso tipo, bool prendido) => intentar(() => prendido
      ? _db.from('avisos_apagados').delete().eq('tipo', tipo.wire)
      : _db.from('avisos_apagados').upsert({'tipo': tipo.wire}));
}
