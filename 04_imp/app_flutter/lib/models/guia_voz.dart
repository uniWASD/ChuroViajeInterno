import 'navegacion.dart';

/// Guía por voz de la navegación (T-128, RN-03.21, RN-04.27): qué se dice y cuándo. No sabe nada del motor de voz ni
/// del teléfono; recibe cómo va la navegación y devuelve las frases nuevas. Las frases salen de la misma maniobra
/// que muestra la vista Navegación activa (D-22), así que la voz dice lo mismo que la pantalla.

/// P-42: el aviso con anticipación se da a 200 m de la esquina.
const double avisoAnticipadoM = 200;

/// P-42: si la esquina ya está a menos de 80 m cuando pasa a ser la siguiente (cuadras cortas), no hay aviso con
/// anticipación: se espera al de «Ahora».
const double anticipadoMinimoM = 80;

/// P-43: el aviso de «Ahora» se da a 50 m de la esquina.
const double avisoAhoraM = 50;

/// Los metros sobre el trazado se suman con decimales: 200 m pueden quedar en 200,00001. Medio metro de tolerancia
/// en cada comparación evita que un aviso espere una lectura más.
const double _toleranciaM = 0.5;

/// Cómo va la navegación en un momento: lo que la guía necesita saber.
class MomentoNavegacion {
  final bool activa;

  /// La navegación terminó porque el conductor llegó al destino.
  final bool llego;

  /// Cambia cuando la ruta Activa cambia (alternativa aceptada o recálculo).
  final int versionRuta;

  /// Ya llegó al menos una posición del conductor.
  final bool conPosicion;

  /// P-45: el conductor se alejó de la ruta.
  final bool fueraDeRuta;

  /// A cuántos metros del trazado está el conductor.
  final double? distanciaALaRutaM;

  /// Metros que avanzó desde la última esquina que pasó, o null si todavía no pasó ninguna.
  final double? metrosDesdeEsquinaAnterior;

  final String? calleActual;
  final Maniobra? siguiente;
  final double? distanciaASiguienteM;

  /// El aviso de la revisión de la ruta a la vista (CU-04), si hay uno.
  final int? avisoEventoId;

  /// El código del tipo del evento (`ACCIDENTE`, `OTRO`…) y su nombre en el catálogo, si la app lo conoce.
  final String? avisoTipo;
  final String? avisoNombreTipo;
  final bool avisoConAlternativa;

  const MomentoNavegacion({
    required this.activa,
    this.llego = false,
    this.versionRuta = 1,
    this.conPosicion = true,
    this.fueraDeRuta = false,
    this.distanciaALaRutaM = 0,
    this.metrosDesdeEsquinaAnterior,
    this.calleActual,
    this.siguiente,
    this.distanciaASiguienteM,
    this.avisoEventoId,
    this.avisoTipo,
    this.avisoNombreTipo,
    this.avisoConAlternativa = false,
  });
}

/// Una frase para decir. Las urgentes («Ahora…», «Te saliste de la ruta», «Llegaste…») cortan a las demás.
class Frase {
  final String texto;
  final bool urgente;

  /// La esquina de la que habla, si es de una esquina: un «Ahora» quita de la cola el aviso con anticipación de la
  /// misma esquina que todavía no se dijo.
  final String? esquina;

  const Frase(this.texto, {this.urgente = false, this.esquina});

  @override
  String toString() => texto;
}

/// Decide las frases. Cada una se dice una sola vez: lo que ya se dijo (o se calló porque la voz estaba silenciada o
/// la app en segundo plano) no se repite.
class GuiaVoz {
  final Set<String> _dichas = {};
  bool _inicio = false;
  bool _fuera = false;

  List<Frase> evaluar(MomentoNavegacion m) {
    final frases = <Frase>[];
    if (m.llego) {
      if (_dichas.add('llegada')) frases.add(const Frase('Llegaste a tu destino', urgente: true));
      return frases;
    }
    if (!m.activa || !m.conPosicion) return frases;

    final evento = m.avisoEventoId;
    if (evento != null && _dichas.add('evento:$evento')) {
      frases.add(Frase(fraseAvisoRuta(
        tipo: m.avisoTipo,
        nombreTipo: m.avisoNombreTipo,
        conAlternativa: m.avisoConAlternativa,
      )));
    }

    // P-45: fuera de la ruta se dice una vez y no se anuncian esquinas hasta volver.
    if (m.fueraDeRuta) {
      if (!_fuera) frases.add(const Frase('Te saliste de la ruta', urgente: true));
      _fuera = true;
      return frases;
    }
    _fuera = false;

    final s = m.siguiente;
    if (!_inicio) {
      _inicio = true;
      final calle = m.calleActual;
      final sigue = calle == null || calleSinNombre(calle) ? 'Sigue por esta calle' : 'Sigue por ${paraVoz(calle)}';
      if (s == null) {
        _dichas.add('fin:${m.versionRuta}');
        frases.add(Frase('$sigue hasta el destino'));
        return frases;
      }
      frases.add(Frase(sigue));
    }

    // P-45: una esquina nueva solo se anuncia cerca de la ruta y después de avanzar por la calle nueva. Recién pasada
    // una esquina sin doblar, el conductor todavía no está «fuera», pero la siguiente esquina ya no es la suya.
    final cerca = (m.distanciaALaRutaM ?? 0) <= vueltaARutaM;
    final desde = m.metrosDesdeEsquinaAnterior;
    if (!cerca || (desde != null && desde + _toleranciaM < confirmarGiroM)) return frases;

    if (s == null) {
      if (_dichas.add('fin:${m.versionRuta}')) frases.add(const Frase('Sigue hasta el destino'));
      return frases;
    }
    final d = m.distanciaASiguienteM ?? 0;
    final esquina = '${m.versionRuta}@${s.recorridoM.toStringAsFixed(1)}';
    final dicho = textoGiro(s.giro, paraVoz(s.calle));

    if (s.giro == Giro.recto) {
      // Seguir de frente no se dice, salvo que cambie el nombre de la calle.
      if (!calleSinNombre(s.calle) && d <= avisoAhoraM + _toleranciaM && _dichas.add('ahora:$esquina')) {
        frases.add(Frase(dicho, esquina: esquina));
      }
      return frases;
    }
    if (d <= avisoAhoraM + _toleranciaM) {
      if (_dichas.add('ahora:$esquina')) {
        _dichas.add('antes:$esquina');
        frases.add(Frase('Ahora, ${_minuscula(dicho)}', urgente: true, esquina: esquina));
      }
    } else if (d <= avisoAnticipadoM + _toleranciaM &&
        d + _toleranciaM >= anticipadoMinimoM &&
        _dichas.add('antes:$esquina')) {
      frases.add(Frase('En ${textoDistanciaVoz(d)}, ${_minuscula(dicho)}', esquina: esquina));
    }
    return frases;
  }
}

String _minuscula(String s) => s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

/// P-44: la distancia para decir, redondeada y sin decimales: de 10 en 10 m por debajo de 100 m, de 50 en 50 m hasta
/// 1 km, y de medio en medio kilómetro desde ahí.
String textoDistanciaVoz(double metros) {
  if (metros < 95) return '${(metros / 10).round() * 10} metros';
  final redondeo = (metros / 50).round() * 50;
  if (redondeo < 1000) return '$redondeo metros';
  final medios = (metros / 500).round();
  final km = medios ~/ 2;
  final ymedio = medios.isOdd ? ' y medio' : '';
  return km == 1 ? '1 kilómetro$ymedio' : '$km kilómetros$ymedio';
}

/// RN-04.27: el aviso de la revisión de la ruta en una frase corta. El tipo «Otro» o desconocido es «un evento».
String fraseAvisoRuta({String? tipo, String? nombreTipo, required bool conAlternativa}) {
  final que = tipo == null || tipo == 'OTRO' || nombreTipo == null || nombreTipo.trim().isEmpty
      ? 'Hay un evento adelante'
      : '$nombreTipo adelante';
  return conAlternativa ? '$que. Hay una ruta mejor; acéptala en la pantalla' : que;
}

/// El nombre de una calle como se dice: las abreviaturas, completas («Av.» se lee «Avenida»).
String paraVoz(String calle) {
  var s = calle.trim();
  for (final (abreviatura, completa) in _abreviaturas) {
    s = s.replaceAllMapped(
      RegExp('(^|\\s)${RegExp.escape(abreviatura)}(?=\\s|\$)', caseSensitive: false),
      (m) => '${m[1]}$completa',
    );
  }
  return s;
}

const _abreviaturas = [
  ('Av.', 'Avenida'),
  ('Avda.', 'Avenida'),
  ('Pje.', 'Pasaje'),
  ('Pza.', 'Plaza'),
  ('Gral.', 'General'),
  ('Cnel.', 'Coronel'),
  ('Dr.', 'Doctor'),
];
