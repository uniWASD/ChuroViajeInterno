import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Si el teléfono puede hablar en español.
enum DisponibilidadVoz {
  disponible,

  /// Hay motor de voz, pero ninguna voz en español: la app lo avisa y navega sin voz (RN-03.22, D-51).
  sinEspanol,

  /// La plataforma no tiene motor de voz (escritorio o pruebas): se navega sin voz y sin avisar.
  sinMotor,
}

/// El motor que dice las frases de la guía por voz (T-128). La guía decide qué y cuándo; el motor solo habla. Así la
/// guía se prueba con un motor falso.
abstract class MotorVoz {
  /// El aviso de «no hay voz en español» se muestra una vez por cada vez que se abre la app.
  bool avisoSinVozMostrado = false;

  /// Elige la voz en español. Se llama al empezar cada navegación; la respuesta se puede guardar.
  Future<DisponibilidadVoz> preparar();

  /// Dice la frase. Termina cuando la terminó de decir o cuando se la calló.
  Future<void> hablar(String frase);

  /// Calla lo que está diciendo.
  Future<void> callar();
}

/// D-51: la voz del propio teléfono con `flutter_tts` (TextToSpeech en Android, AVSpeechSynthesizer en iOS). No usa
/// ningún servicio en la nube, así que habla sin conexión.
class MotorVozTts extends MotorVoz {
  /// D-51: el orden de preferencia de las voces. Bolivia no suele tener voz propia; las de Latinoamérica suenan más
  /// cerca que la de España.
  static const List<String> preferencias = ['es-US', 'es-419', 'es-MX', 'es-ES'];

  FlutterTts? _tts;
  DisponibilidadVoz? _disponibilidad;

  @override
  Future<DisponibilidadVoz> preparar() async {
    final ya = _disponibilidad;
    if (ya != null) return ya;
    try {
      final tts = _tts ??= FlutterTts();
      final voz = elegirVoz(await tts.getVoices as List<dynamic>? ?? const []);
      if (voz != null) {
        await tts.setVoice({'name': voz['name']!, 'locale': voz['locale']!});
        await tts.setLanguage(voz['locale']!);
      } else if (!await _algunIdiomaDisponible(tts)) {
        return _disponibilidad = DisponibilidadVoz.sinEspanol;
      }
      await tts.awaitSpeakCompletion(true);
      if (Platform.isAndroid) {
        // Baja la música mientras habla, como un navegador.
        await tts.setAudioAttributesForNavigation();
      } else if (Platform.isIOS) {
        await tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.duckOthers,
            IosTextToSpeechAudioCategoryOptions.interruptSpokenAudioAndMixWithOthers,
          ],
          IosTextToSpeechAudioMode.voicePrompt,
        );
      }
      return _disponibilidad = DisponibilidadVoz.disponible;
    } on MissingPluginException {
      return _disponibilidad = DisponibilidadVoz.sinMotor;
    } on Object catch (e) {
      debugPrint('No se pudo preparar la voz: $e');
      // Sin una respuesta segura, se vuelve a intentar en la siguiente navegación.
      return DisponibilidadVoz.sinEspanol;
    }
  }

  Future<bool> _algunIdiomaDisponible(FlutterTts tts) async {
    for (final idioma in preferencias) {
      if (await tts.isLanguageAvailable(idioma) == true) {
        await tts.setLanguage(idioma);
        return true;
      }
    }
    return false;
  }

  @override
  Future<void> hablar(String frase) async {
    final tts = _tts;
    if (tts == null) return;
    try {
      await tts.speak(frase, focus: true);
    } on Object catch (e) {
      debugPrint('No se pudo decir «$frase»: $e');
    }
  }

  @override
  Future<void> callar() async {
    try {
      await _tts?.stop();
    } on Object catch (e) {
      debugPrint('No se pudo callar la voz: $e');
    }
  }
}

/// D-51: la voz en español que se usa, de las que trae el teléfono: primero por [MotorVozTts.preferencias], después
/// cualquier otra en español; entre dos iguales, la que no necesita conexión. Devuelve null si no hay ninguna.
Map<String, String>? elegirVoz(List<dynamic> voces) {
  Map<String, String>? mejor;
  var mejorPuntos = -1;
  for (final v in voces) {
    if (v is! Map) continue;
    final nombre = v['name']?.toString();
    final locale = v['locale']?.toString().replaceAll('_', '-');
    if (nombre == null || locale == null || !locale.toLowerCase().startsWith('es')) continue;
    final orden = MotorVozTts.preferencias.indexWhere((p) => p.toLowerCase() == locale.toLowerCase());
    // Más puntos, mejor: la preferencia del idioma pesa más que no necesitar red.
    var puntos = (orden == -1 ? 0 : MotorVozTts.preferencias.length - orden) * 2;
    if (v['network_required']?.toString() != '1') puntos += 1;
    if (puntos > mejorPuntos) {
      mejorPuntos = puntos;
      mejor = {'name': nombre, 'locale': locale};
    }
  }
  return mejor;
}
