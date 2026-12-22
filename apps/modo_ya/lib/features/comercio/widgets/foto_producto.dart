import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:my_ui/my_ui.dart';

/// Abre la galería y devuelve la foto achicada, con su extensión. Null si no
/// eligió nada o no se pudo abrir (el error ya se mostró).
///
/// La usan el formulario del producto y el botón "Agregá foto" del menú: las
/// mismas reglas de tamaño en los dos lados.
Future<({Uint8List bytes, String extension})?> elegirFotoDeProducto(BuildContext context) async {
  try {
    final archivo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 82,
    );
    if (archivo == null) return null;
    final bytes = await archivo.readAsBytes();
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      if (context.mounted) mostrarError(context, 'La foto pesa más de 5 MB. Elegí una más liviana.');
      return null;
    }
    final ext = archivo.name.split('.').last.toLowerCase();
    return (bytes: bytes, extension: ext == 'png' ? 'png' : 'jpg');
  } catch (e) {
    if (context.mounted) mostrarError(context, 'No se pudo abrir la foto: $e');
    return null;
  }
}
