import 'dart:async';

import 'package:app_flutter/services/voz/motor_voz.dart';

/// Un motor de voz que anota lo que dice en vez de hablar (T-128).
class MotorVozFalso extends MotorVoz {
  DisponibilidadVoz disponibilidad;

  /// Si es false, cada frase dura hasta que la prueba llama a [terminarFrase] (o hasta que se la calla).
  bool instantaneo;

  /// Las frases que empezó a decir, en orden.
  final List<String> dichas = [];
  int vecesCallado = 0;
  int vecesPreparado = 0;
  Completer<void>? _actual;

  MotorVozFalso({this.disponibilidad = DisponibilidadVoz.disponible, this.instantaneo = true});

  @override
  Future<DisponibilidadVoz> preparar() async {
    vecesPreparado++;
    return disponibilidad;
  }

  @override
  Future<void> hablar(String frase) {
    dichas.add(frase);
    if (instantaneo) return Future.value();
    return (_actual = Completer<void>()).future;
  }

  /// La frase en curso terminó de decirse.
  void terminarFrase() {
    final c = _actual;
    _actual = null;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  Future<void> callar() async {
    vecesCallado++;
    terminarFrase();
  }
}
