import 'package:supabase_flutter/supabase_flutter.dart';

import '../backend.dart';
import '../models/estados.dart';
import '../models/models.dart';

/// Envios (el tramo con rider).
///
/// Todo lo que cambia estado va por RPC: la base valida las transiciones y
/// calcula el precio. Aca no se escribe `envios` directamente nunca.
class EnviosRepository {
  const EnviosRepository();

  SupabaseClient get _db => Backend.db;

  static const _activos = [
    'buscando_repartidor', 'asignado', 'en_local', 'retirado', 'en_camino',
  ];

  List<Envio> _lista(List<Map<String, dynamic>> filas) => filas.map(Envio.fromRow).toList();

  Stream<List<Envio>> watchDelComercio(String comercioId) => enVivo(
        canal: 'envios-comercio',
        tablas: const ['envios'],
        leer: () async => _lista(await _db
            .from('v_envios')
            .select()
            .eq('comercio_id', comercioId)
            .order('creado_en', ascending: false)
            .limit(100)),
      );

  Stream<List<Envio>> watchActivos() => enVivo(
        canal: 'envios-activos',
        tablas: const ['envios'],
        leer: () async => _lista(await _db
            .from('v_envios')
            .select()
            .inFilter('estado', _activos)
            .order('creado_en', ascending: false)),
      );

  /// Los últimos envíos de todos, también los que ya terminaron, para la
  /// administración. Con los de los pedidos adentro: el que busca "¿quién
  /// llevó esto?" no sabe si fue un pedido, un mandado o un rider suelto.
  Stream<List<Envio>> watchTodos() => enVivo(
        canal: 'envios-admin',
        tablas: const ['envios'],
        leer: () async =>
            _lista(await _db.from('v_envios').select().order('creado_en', ascending: false).limit(300)),
      );

  Stream<List<Envio>> watchDelRepartidor(String repartidorId) => enVivo(
        canal: 'envios-rider',
        tablas: const ['envios'],
        leer: () async => _lista(await _db
            .from('v_envios')
            .select()
            .eq('repartidor_id', repartidorId)
            .order('creado_en', ascending: false)
            .limit(100)),
      );

  Stream<Envio?> watchPorId(String id) => enVivo(
        canal: 'envio-$id',
        tablas: const ['envios'],
        leer: () async {
          final f = await _db.from('v_envios').select().eq('id', id).maybeSingle();
          return f == null ? null : Envio.fromRow(f);
        },
      );

  /// Ofertas abiertas para el rider logueado. RLS ya filtra las suyas.
  Stream<List<OfertaServicio>> watchOfertas() => enVivo(
        canal: 'ofertas',
        tablas: const ['ofertas'],
        leer: () async => (await _db.from('ofertas_abiertas').select().order('ofrecida_en', ascending: true))
            .map(OfertaServicio.fromRow)
            .toList(),
      );

  /// Cotiza un envio de cadeteria desde el local hasta un punto.
  Future<Cotizacion> cotizar({required double lat, required double lng}) => intentar(() async {
        final r = await _db.rpc('cotizar_desde_mi_comercio', params: {'p_lat': lat, 'p_lng': lng});
        return Cotizacion.fromJson(Map<String, dynamic>.from(r as Map));
      });

  /// Cuánto sale un mandado, antes de pedirlo.
  Future<({int total, double distanciaKm, int minutos})> cotizarMandado({
    required double origenLat,
    required double origenLng,
    required double destinoLat,
    required double destinoLng,
  }) =>
      intentar(() async {
        final r = await _db.rpc('cotizar_mandado', params: {
          'p_origen_lat': origenLat,
          'p_origen_lng': origenLng,
          'p_destino_lat': destinoLat,
          'p_destino_lng': destinoLng,
        }) as List;
        final f = Map<String, dynamic>.from(r.first as Map);
        return (
          total: Fila.entero(f, 'total'),
          distanciaKm: Fila.decimal(f, 'distancia_km'),
          minutos: Fila.entero(f, 'minutos_estimados'),
        );
      });

  /// El cliente pide un rider para un mandado: retirar algo y llevárselo.
  ///
  /// Queda esperando el pago: sale a buscar rider cuando la tarjeta aprueba
  /// (0088). Devuelve el id, que es lo que se le pasa a la pantalla de pago.
  Future<String> pedirMandado({
    required String origenCalle,
    required double origenLat,
    required double origenLng,
    required String destinoCalle,
    required double destinoLat,
    required double destinoLng,
    required String queRetirar,
    String? destinoReferencia,
  }) =>
      intentar(() async {
        final creado = await _db.rpc('pedir_mandado', params: {
          'p_origen_calle': origenCalle,
          'p_origen_lat': origenLat,
          'p_origen_lng': origenLng,
          'p_destino_calle': destinoCalle,
          'p_destino_lat': destinoLat,
          'p_destino_lng': destinoLng,
          'p_que_retirar': queRetirar.trim(),
          'p_destino_referencia': destinoReferencia,
        });
        return Fila.texto(Map<String, dynamic>.from(creado as Map), 'id');
      });

  /// Los mandados del cliente que está usando la app.
  Stream<List<Envio>> watchMisMandados() => enVivo(
        canal: 'mis-mandados',
        tablas: const ['envios'],
        leer: () async => (await _db
                .from('v_envios')
                .select()
                .not('cliente_id', 'is', null)
                .order('creado_en', ascending: false)
                .limit(30))
            .map(Envio.fromRow)
            .toList(),
      );

  /// Crea el envio y arranca la busqueda de rider.
  ///
  /// Una sola llamada: antes eran `crear_envio` y `confirmar_envio` seguidas,
  /// sin transaccion, y si se cortaba entre las dos el envio quedaba en
  /// `cotizado` sin salida (0067).
  Future<String> crearYBuscar({
    required String calle,
    required double lat,
    required double lng,
    required String clienteNombre,
    required String clienteTelefono,
    required QuienPaga paga,
    String? referencia,
    String? indicaciones,
  }) =>
      intentar(() async {
        final creado = await _db.rpc('pedir_envio', params: {
          'p_destino_calle': calle,
          'p_destino_lat': lat,
          'p_destino_lng': lng,
          'p_cliente_nombre': clienteNombre,
          'p_cliente_telefono': clienteTelefono,
          'p_paga': paga.wire,
          'p_destino_referencia': referencia,
          'p_cliente_indicaciones': indicaciones,
        });
        return Fila.texto(Map<String, dynamic>.from(creado as Map), 'id');
      });

  /// Saca a buscar rider un envio que quedo en `cotizado`.
  ///
  /// Es la salida de los que quedaron trabados con la version vieja de la app,
  /// antes de que el cron los venza.
  Future<void> confirmarBusqueda(String envioId) => intentar(
        () => _db.rpc('confirmar_envio', params: {'p_envio': envioId}),
      );

  Future<void> responderOferta(String ofertaId, {required bool acepta}) => intentar(
        () => _db.rpc('responder_oferta', params: {'p_oferta': ofertaId, 'p_acepta': acepta}),
      );

  Future<void> avanzar(String envioId, EstadoEnvio nuevo) => intentar(
        () => _db.rpc('avanzar_estado', params: {'p_envio': envioId, 'p_nuevo': nuevo.wire}),
      );

  Future<void> confirmarEntrega(String envioId, String codigo) => intentar(
        () => _db.rpc('confirmar_entrega', params: {'p_envio': envioId, 'p_codigo': codigo}),
      );

  Future<void> cancelar(String envioId, String motivo) => intentar(
        () => _db.rpc('cancelar_envio', params: {'p_envio': envioId, 'p_motivo': motivo}),
      );

  /// El rider se baja de un envio que ya habia aceptado.
  ///
  /// No es cancelar: el envio vuelve a la busqueda y sigue su curso (0061).
  /// La base solo lo deja antes de retirar; con la comida encima lo resuelve
  /// una persona.
  Future<void> abandonar(String envioId, String motivo) => intentar(
        () => _db.rpc('abandonar_envio', params: {'p_envio': envioId, 'p_motivo': motivo}),
      );
}
