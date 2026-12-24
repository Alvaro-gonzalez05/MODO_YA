import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// La voz de la navegación. Usa la del celular: no necesita internet.
///
/// Nunca rompe nada: si el celular no tiene voz en castellano o el motor falla,
/// las indicaciones se siguen leyendo en pantalla.
class Voz {
  final _tts = FlutterTts();
  late final Future<void> _lista = _preparar();

  /// Se acuerda mientras la app esté abierta: el que la calló no quiere volver
  /// a callarla en cada entrega.
  static final callada = ValueNotifier(false);

  Future<void> _preparar() async {
    for (final idioma in const ['es-AR', 'es-US', 'es-MX', 'es-ES']) {
      if (await _tts.isLanguageAvailable(idioma) == true) {
        await _tts.setLanguage(idioma);
        break;
      }
    }
    if (kIsWeb) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _tts.setAudioAttributesForNavigation();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      // Baja la música mientras habla en vez de cortarla, y habla aunque el
      // celular esté en silencio.
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [IosTextToSpeechAudioCategoryOptions.duckOthers, IosTextToSpeechAudioCategoryOptions.interruptSpokenAudioAndMixWithOthers],
        IosTextToSpeechAudioMode.voicePrompt,
      );
    }
  }

  Future<void> decir(String texto) async {
    if (callada.value) return;
    try {
      await _lista;
      await _tts.stop();
      await _tts.speak(texto, focus: true);
    } catch (e) {
      debugPrint('Sin voz: $e');
    }
  }

  Future<void> callar() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Sin motor de voz no hay nada que callar.
    }
  }
}
