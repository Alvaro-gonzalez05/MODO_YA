import 'package:intl/intl.dart';

/// Formateo consistente de plata, distancias y tiempos para las tres apps.
abstract final class Formato {
  // NumberFormat.currency con locale es_AR deja el simbolo detras
  // ("3.500 $"). En Argentina se escribe antes, asi que fijamos el patron.
  static final _moneda = NumberFormat(r"$#,##0", 'es_AR');

  static final _hora = DateFormat('HH:mm', 'es_AR');
  static final _fechaHora = DateFormat("d 'de' MMMM, HH:mm", 'es_AR');
  static final _fechaCorta = DateFormat('dd/MM/yy', 'es_AR');
  static final _fechaLarga = DateFormat("d 'de' MMMM", 'es_AR');

  /// `$3.500`
  static String pesos(num monto) => _moneda.format(monto).trim();

  /// `2,4 km`
  static String km(double valor) =>
      '${valor.toStringAsFixed(1).replaceAll('.', ',')} km';

  /// `10%`, `8,5%`. Sin decimales cuando el porcentaje es redondo.
  static String porcentaje(num valor) {
    final redondo = valor == valor.roundToDouble();
    return '${redondo ? valor.round() : valor.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  /// `12 min`
  static String minutos(int valor) => '$valor min';

  /// `18:42`
  static String hora(DateTime d) => _hora.format(d);

  /// `13 de septiembre, 18:42`
  static String fechaHora(DateTime d) => _fechaHora.format(d);

  /// `13/09/26`
  /// "lomo a la parrilla" → "Lomo a la parrilla". Cada local carga su menú como
  /// le sale, y mezclar mayúsculas y minúsculas hace ver descuidada a la app.
  static String conMayuscula(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

  static String fechaCorta(DateTime d) => _fechaCorta.format(d);

  /// `13 de septiembre`
  static String fechaLarga(DateTime d) => _fechaLarga.format(d);

  /// Antiguedad legible: `hace 2 min`, `hace 3 h`.
  /// Un teléfono escrito como sea, en el formato que entiende WhatsApp
  /// (549 + característica + número). Vacío si no hay con qué armarlo.
  ///
  /// La gente lo escribe de todas las formas: "0260 15 412-3456", "+54 260…",
  /// "2604123456". Con el 0 o el 15 adentro, WhatsApp dice que el número no
  /// existe.
  static String whatsapp(String telefono) {
    var n = telefono.replaceAll(RegExp(r'\D'), '');
    if (n.startsWith('00')) n = n.substring(2);
    if (n.startsWith('54')) n = n.substring(2);
    if (n.startsWith('9') && n.length == 11) n = n.substring(1);
    if (n.startsWith('0')) n = n.substring(1);
    // El 15 va después de la característica, que acá es de tres (260) y puede
    // ser de dos (11) o de cuatro.
    if (n.length == 12) {
      for (final c in const [3, 2, 4]) {
        if (n.startsWith('15', c)) {
          n = n.substring(0, c) + n.substring(c + 2);
          break;
        }
      }
    }
    return n.length < 8 ? '' : '549$n';
  }

  static String haceCuanto(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'recien';
    if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'hace ${diff.inHours} h';
    return 'hace ${diff.inDays} d';
  }

  /// Cuenta regresiva `0:24` para la ventana de aceptacion del cadete.
  static String cuentaRegresiva(Duration d) {
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$s';
  }
}
