import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:my_core/my_core.dart';
import 'package:my_ui/my_ui.dart';

import '../navegacion/camino.dart';
import '../navegacion/mapa_vivo.dart';
import '../navegacion/pantalla_con_mapa.dart';
import 'deslizar.dart';
import 'notificaciones.dart';
import 'ubicacion.dart';

/// Lo que ganó hoy, de la misma función que arma la liquidación.
final miHoyProvider = Provider<PendienteRider?>((ref) {
  final ahora = DateTime.now();
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  return ref.watch(miLiquidacionDeRiderProvider((desde: hoy, hasta: hoy))).value;
});

/// Inicio del rider (B2): el mapa, conectarse, y la espera de pedidos. Las
/// ofertas las atiende el contenedor (`RepartidorShell`).
class InicioRepartidorPage extends ConsumerStatefulWidget {
  const InicioRepartidorPage({super.key});

  @override
  ConsumerState<InicioRepartidorPage> createState() => _InicioRepartidorPageState();
}

class _InicioRepartidorPageState extends ConsumerState<InicioRepartidorPage> {
  Future<void> _cambiarConexion(bool conectar) async {
    final ubicacion = ref.read(ubicacionRiderProvider.notifier);
    try {
      if (conectar) {
        if (!await ubicacion.tieneTodoElTiempo() && !await _avisoDeUbicacion()) return;
        final l = await ubicacion.enviar();
        if (l is LecturaPermisoBloqueado) {
          await _pedirTodoElTiempo();
          return;
        }
        if (l is LecturaError) {
          if (mounted) mostrarError(context, l.mensaje);
          return;
        }
        if (l is LecturaSinSegundoPlano) {
          await _pedirTodoElTiempo();
          return;
        }
        await ref.read(repartidoresRepositoryProvider).setConectado(true);
        ubicacion.empezar();
      } else {
        await ref.read(repartidoresRepositoryProvider).setConectado(false);
        ubicacion.parar();
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  /// El aviso que Google Play exige **antes** de pedir la ubicación en segundo
  /// plano ("divulgación destacada"): qué se junta, para qué, y que sigue con
  /// la app cerrada. Sin este cartel, y con este texto, rechaza la publicación.
  /// Apple pide lo mismo en la revisión. Devuelve si acepta seguir.
  Future<bool> _avisoDeUbicacion() async {
    if (!mounted) return false;
    return confirmar(
      context,
      titulo: 'Tu ubicación mientras estás conectado',
      mensaje: 'MODO YA Rider recopila tu ubicación para ofrecerte los envíos más cercanos y '
          'para que el local y el cliente vean por dónde vas, incluso cuando la app está '
          'cerrada o no la estás usando. Solo mientras estás conectado: al desconectarte '
          'deja de recopilarla.',
      aceptar: 'Entendido, seguir',
    );
  }

  /// Sin "Permitir todo el tiempo" no se conecta: con la pantalla apagada su
  /// ubicación se congela, el motor le sigue ofreciendo envíos como si
  /// estuviera ahí y el local espera a alguien que quizás ya se fue.
  Future<void> _pedirTodoElTiempo() async {
    if (!mounted) return;
    final ir = await confirmar(
      context,
      titulo: 'Permití la ubicación todo el tiempo',
      mensaje: 'Para recibir envíos, MODO YA Rider necesita tu ubicación también con la '
          'pantalla apagada. En Ubicación elegí "Permitir todo el tiempo" y volvé a conectarte.',
      aceptar: 'Abrir ajustes',
    );
    if (ir && mounted) await ref.read(ubicacionRiderProvider.notifier).abrirAjustes();
  }

  /// Le sacaron el permiso estando conectado: se lo desconecta para que no le
  /// lleguen ofertas que no va a poder seguir.
  Future<void> _desconectarSinPermiso() async {
    try {
      await ref.read(repartidoresRepositoryProvider).setConectado(false);
      ref.read(ubicacionRiderProvider.notifier).parar();
      if (mounted) {
        mostrarError(context, 'Te desconectamos: sin la ubicación todo el tiempo no te podemos ofrecer envíos.');
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rider = ref.watch(repartidorActualProvider).value;
    final enCurso = ref.watch(enviosEnCursoProvider).value ?? const <Envio>[];
    final lectura = ref.watch(ubicacionRiderProvider);
    final conectado = rider?.conectado ?? false;
    final carpeta = ref.watch(miCarpetaProvider).value;

    // Si la base dice que esta conectado (por ejemplo, reabrio la app), se
    // retoma el envio periodico de la ubicacion.
    final ubic = ref.read(ubicacionRiderProvider.notifier);
    if (conectado && !ubic.activo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ubic.enviar();
        ubic.empezar();
      });
    }

    // Y al revés: si la base lo desconectó (0078: media hora sin señales), se
    // deja de mandar la ubicación. La app promete que solo se comparte
    // mientras está conectado. Se mira el paso de conectado a desconectado y
    // no el estado: al conectarse, la base tarda un instante en avisarlo y en
    // ese rato el rider todavía figura desconectado.
    ref.listen(repartidorActualProvider, (antes, ahora) {
      if (antes?.value?.conectado == true && ahora.value?.conectado == false && ubic.activo) {
        ubic.parar();
      }
    });

    // Vale también para el que reabre la app ya conectado: la primera lectura
    // dice si sigue teniendo el permiso.
    ref.listen(ubicacionRiderProvider, (antes, ahora) {
      if (conectado && ahora is LecturaSinSegundoPlano && antes is! LecturaSinSegundoPlano) {
        _desconectarSinPermiso();
      }
    });

    final l = lectura is LecturaOk ? lectura : null;

    return PantallaConMapa(
      abajo: MySpacing.dockClearance,
      mapa: (tapado) => ValueListenableBuilder(
        valueListenable: ubic.posicion,
        builder: (context, p, _) => MapaVivo(
          vista: VistaMapa.yo,
          yo: p != null
              ? aMetros(LatLng(p.latitude, p.longitude))
              : l == null
                  ? null
                  : aMetros(LatLng(l.lat, l.lng)),
          rumbo: 0.5,
          zoom: conectado ? 0.62 : 1,
          arriba: 150,
          abajo: tapado,
          radar: conectado && enCurso.isEmpty,
          apagado: !conectado,
        ),
      ),
      encima: (_) => [
        Align(
          alignment: Alignment.topCenter,
          child: _Cabecera(nombre: rider?.nombre ?? '', hoy: ref.watch(miHoyProvider)),
        ),
      ],
      hoja: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rider != null && !rider.aprobacion.puedeOperar)
            TituloDeHoja(
              'Tu cuenta está ${rider.aprobacion.label.toLowerCase()}',
              bajada: 'Hablalo con la administración.',
            )
          else if (!conectado)
            const TituloDeHoja('Estás desconectado', bajada: 'Conectate y te empiezan a llegar pedidos.')
          else if (enCurso.isEmpty)
            const TituloDeHoja(
              'Buscando pedidos…',
              bajada: 'Guardá el celular tranquilo: cuando haya uno, suena.',
            ),
          if (enCurso.isNotEmpty) ...[
            if (!conectado) const SizedBox(height: MySpacing.md),
            TituloDeHoja(enCurso.length > 1 ? 'Llevás ${enCurso.length} envíos' : 'Tu envío en curso'),
            for (final e in enCurso) ...[
              const SizedBox(height: MySpacing.sm),
              _ServicioEnCurso(
                envio: e,
                orden: enCurso.length > 1 ? '${enCurso.indexOf(e) + 1} de ${enCurso.length}' : null,
              ),
            ],
            // Desde 0077 al que reparte le pueden llegar ofertas, hasta dos
            // envíos a la vez: que no se sorprenda con una a mitad de camino,
            // ni espere una que no va a llegar.
            if (conectado) ...[
              const SizedBox(height: MySpacing.sm),
              Text(
                enCurso.length >= 2
                    ? 'Con dos envíos encima no te llegan ofertas nuevas hasta que entregues uno.'
                    : 'Mientras repartís te puede llegar otro envío. Llevás hasta dos a la vez.',
                style: MyType.bodyMd.copyWith(color: MyColors.onSurfaceVariant),
              ),
            ],
          ],

          // Va en el inicio porque el perfil casi nadie lo abre, y sin los
          // papeles al día no puede trabajar.
          if (carpeta != null)
            if (_avisoDePapeles(carpeta) case (final titulo, final texto)?)
              AvisoDeHoja(
                icono: Symbols.badge,
                titulo: titulo,
                texto: texto,
                onTap: () => context.go('/perfil'),
              ),

          if (conectado && lectura != null) _EstadoUbicacion(lectura: lectura),

          if (permitirSimularUbicacion)
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              value: ubic.simular,
              onChanged: (v) => setState(() => ubic.simular = v),
              title: Text('Simular ubicación (solo desarrollo)', style: MyType.labelMd),
            ),
        ],
      ),
      pie: rider != null && !rider.aprobacion.puedeOperar
          ? null
          : conectado
              ? Deslizar(
                  key: const ValueKey('desconectar'),
                  texto: 'Deslizá para desconectarte',
                  oscuro: true,
                  onListo: () => _cambiarConexion(false),
                )
              : Deslizar(
                  key: const ValueKey('conectar'),
                  texto: 'Deslizá para conectarte',
                  onListo: () => _cambiarConexion(true),
                ),
    );
  }

  /// Lo que falta, o lo que está por vencer: si se entera el día que venció,
  /// ese día no trabaja.
  static (String, String)? _avisoDePapeles(CarpetaRider c) {
    if (!c.completa && c.total > 0) {
      return (c.titular, 'Sin la documentación al día no podés trabajar.');
    }
    final hoy = DateTime.now();
    for (final r in c.exigidos) {
      final vence = r.documento?.venceEn;
      if (vence == null) continue;
      final dias = DateTime(vence.year, vence.month, vence.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
      if (dias < 0 || dias > 15) continue;
      final cuando = switch (dias) { 0 => 'vence hoy', 1 => 'vence mañana', _ => 'vence en $dias días' };
      return ('${r.tipo}: $cuando', 'Sacale una foto al nuevo.');
    }
    return null;
  }
}

/// "Hola, Nico. Hoy ganaste $6.000".
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.nombre, required this.hoy});

  final String nombre;
  final PendienteRider? hoy;

  @override
  Widget build(BuildContext context) {
    final viajes = hoy?.envios ?? 0;
    final chico = MyType.bodyMd.copyWith(color: MyColors.onPrimary, fontWeight: FontWeight.w500);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // La hora y la batería en negro: sobre el amarillo el blanco no se lee.
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          MySpacing.screenEdge,
          MediaQuery.paddingOf(context).top + MySpacing.sm,
          MySpacing.screenEdge,
          MySpacing.lg,
        ),
        decoration: BoxDecoration(
          color: MyColors.primary,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(MyRadius.hero)),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 6))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${nombre.isEmpty ? '' : 'Hola, ${nombre.split(' ').first}. '}Hoy ganaste',
                    style: chico,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  MyNumeroAnimado(
                    valor: hoy?.ganancias ?? 0,
                    formato: Formato.pesos,
                    style: MyType.displayLg.copyWith(
                      color: MyColors.onPrimary,
                      fontSize: 40,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('$viajes ${viajes == 1 ? 'viaje' : 'viajes'}', style: chico),
                ],
              ),
            ),
            // Lo que manda la administración a los riders.
            const MiCampanita(size: 46),
          ],
        ),
      ),
    );
  }
}

class _EstadoUbicacion extends ConsumerWidget {
  const _EstadoUbicacion({required this.lectura});

  final Lectura lectura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = lectura;
    if (l is LecturaSinSegundoPlano) {
      // Con "solo mientras se usa la app", al apagar la pantalla deja de
      // mandar: no se puede conectar hasta que lo cambie.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Symbols.warning, size: 16, color: MyColors.error),
              const SizedBox(width: MySpacing.xs),
              Expanded(
                child: Text(
                  'Para conectarte, en Ubicación elegí "Permitir todo el tiempo".',
                  style: MyType.bodySm.copyWith(color: MyColors.error),
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () => ref.read(ubicacionRiderProvider.notifier).abrirAjustes(),
            child: const Text('Abrir ajustes'),
          ),
        ],
      );
    }
    // Si anda bien no hace falta decirlo: ya se ve en el mapa.
    if (l is LecturaOk && !l.simulada) return const SizedBox.shrink();
    final (icono, texto, color) = switch (l) {
      LecturaOk(simulada: true) => (Symbols.science, 'Ubicación simulada (centro de Malargüe)', MyColors.secondary),
      LecturaOk() => (Symbols.my_location, 'Ubicación enviada', MyColors.success),
      LecturaError(:final mensaje) => (Symbols.location_off, mensaje, MyColors.error),
    };
    return Row(
      children: [
        Icon(icono, size: 16, color: color),
        const SizedBox(width: MySpacing.xs),
        Expanded(child: Text(texto, style: MyType.bodySm.copyWith(color: color))),
      ],
    );
  }
}

/// Un envío en curso en el inicio: de dónde a dónde y qué le toca hacer ahora.
///
/// Con dos envíos encima lo que importa es cuál sigue: antes la tarjeta decía
/// el estado ("Asignado", "Retirado") y había que traducirlo a qué hacer.
class _ServicioEnCurso extends StatelessWidget {
  const _ServicioEnCurso({required this.envio, this.orden});

  final Envio envio;

  /// "1 de 2" cuando lleva más de uno.
  final String? orden;

  String get _ahora => switch (envio.estado) {
        EstadoEnvio.asignado => 'Andá a retirarlo a ${envio.origen.calle}',
        EstadoEnvio.enLocal => envio.esMandado ? 'Retiralo y salí' : 'Retirá el pedido en el local',
        EstadoEnvio.retirado => 'Salí para ${envio.destino.calle}',
        EstadoEnvio.enCamino => 'Llevalo a ${envio.destino.calle}',
        _ => envio.estado.label,
      };

  @override
  Widget build(BuildContext context) {
    final e = envio;
    return MyCard(
      onTap: () => context.push('/servicio/${e.id}'),
      color: MyColors.primaryFixed,
      padding: const EdgeInsets.all(MySpacing.md),
      child: Row(
        children: [
          MyIconoCaja(
            e.estado.index < EstadoEnvio.retirado.index ? Symbols.storefront : Symbols.home_pin,
            tamano: 44,
            circular: true,
          ),
          const SizedBox(width: MySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MyOverline(orden == null ? e.codigo : '${e.codigo} · $orden', color: MyColors.onPrimaryFixedVariant),
                Text(
                  e.nombreRetiro,
                  style: MyType.headlineSm.copyWith(color: MyColors.onPrimaryFixed),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _ahora,
                  style: MyType.bodySm.copyWith(color: MyColors.onPrimaryFixed),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: MySpacing.xs),
          Icon(Symbols.chevron_right, color: MyColors.onPrimaryFixed),
        ],
      ),
    );
  }
}
