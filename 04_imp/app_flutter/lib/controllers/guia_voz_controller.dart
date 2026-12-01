import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/guia_voz.dart';
import '../services/sesion/almacen_local.dart';
import '../services/voz/motor_voz.dart';
import 'navegacion_controller.dart';

/// Controlador de la guía por voz (T-128): escucha la navegación, le pregunta a [GuiaVoz] qué decir y se lo pasa al
/// motor, de a una frase. Calla con la voz silenciada y con la app fuera de la pantalla (RN-03.22, RNF-13); lo que
/// no se dijo entonces no se dice después.
class GuiaVozController extends ChangeNotifier with WidgetsBindingObserver {
  /// Dónde se recuerda si el conductor silenció la voz.
  static const String claveSilencio = 'guia_voz_silenciada';

  final NavegacionController _navegacion;
  final MotorVoz _motor;
  final AlmacenLocal _almacen;
  final String? Function(String tipo)? _nombreTipo;
  final GuiaVoz _guia = GuiaVoz();

  final List<Frase> _cola = [];
  Frase? _diciendo;
  int _turno = 0;
  bool _listo = false;
  bool _silenciada = false;
  bool _enPantalla = true;
  bool _disposed = false;
  DisponibilidadVoz? _disponibilidad;

  GuiaVozController({
    required this._navegacion,
    required this._motor,
    required this._almacen,
    /// El nombre del tipo de un evento en el catálogo («Accidente»), para los avisos de CU-04.
    this._nombreTipo,
  }) {
    final estado = WidgetsBinding.instance.lifecycleState;
    _enPantalla = estado == null || estado == AppLifecycleState.resumed || estado == AppLifecycleState.inactive;
    WidgetsBinding.instance.addObserver(this);
    _navegacion.addListener(_evaluar);
    unawaited(_preparar());
  }

  Future<void> _preparar() async {
    final disponibilidad = await _motor.preparar();
    String? guardado;
    try {
      guardado = await _almacen.leer(claveSilencio);
    } on Object catch (e) {
      debugPrint('No se pudo leer si la voz está silenciada: $e');
    }
    if (_disposed) return;
    _disponibilidad = disponibilidad;
    _silenciada = guardado == '1';
    _listo = true;
    _avisar();
    _evaluar();
  }

  /// Null mientras se prepara la voz.
  DisponibilidadVoz? get disponibilidad => _disponibilidad;
  bool get disponible => _disponibilidad == DisponibilidadVoz.disponible;
  bool get silenciada => _silenciada;

  /// La frase que se está diciendo, para las pruebas y la depuración.
  String? get diciendo => _diciendo?.texto;

  /// True la primera vez que se pregunta, en esta apertura de la app, si el teléfono no tiene voz en español.
  bool tomarAvisoSinVoz() {
    if (_disponibilidad != DisponibilidadVoz.sinEspanol || _motor.avisoSinVozMostrado) return false;
    _motor.avisoSinVozMostrado = true;
    return true;
  }

  /// El botón de la vista: silencia o activa la voz, y lo recuerda para la próxima vez (RN-03.22).
  Future<void> alternarSilencio() async {
    _silenciada = !_silenciada;
    if (_silenciada) _vaciar();
    _avisar();
    try {
      await _almacen.guardar(claveSilencio, _silenciada ? '1' : '0');
    } on Object catch (e) {
      debugPrint('No se pudo recordar el silencio de la voz: $e');
    }
  }

  bool get _puedeHablar => disponible && !_silenciada && _enPantalla;

  void _evaluar() {
    if (!_listo || _disposed) return;
    final n = _navegacion;
    final aviso = n.aviso;
    final tipo = aviso?.evento?.tipo;
    final frases = _guia.evaluar(MomentoNavegacion(
      activa: n.activa,
      llego: n.fin == FinNavegacion.llegada,
      versionRuta: n.versionRuta,
      conPosicion: n.posicion != null,
      fueraDeRuta: n.fueraDeRuta,
      distanciaALaRutaM: n.distanciaALaRutaM,
      metrosDesdeEsquinaAnterior: n.metrosDesdeEsquinaAnterior,
      calleActual: n.calleActual,
      siguiente: n.siguienteManiobra,
      distanciaASiguienteM: n.distanciaASiguienteM,
      avisoEventoId: aviso?.eventoId,
      avisoTipo: tipo,
      avisoNombreTipo: tipo == null ? null : _nombreTipo?.call(tipo),
      avisoConAlternativa: aviso?.conAlternativa ?? false,
    ));
    // Cancelada, no queda nada que decir.
    if (!n.activa && n.fin != FinNavegacion.llegada) {
      _vaciar();
      return;
    }
    // Silenciada o fuera de la pantalla, las frases se dan por dichas y no se guardan para después.
    if (!_puedeHablar) return;
    for (final f in frases) {
      _encolar(f);
    }
    _decirSiguiente();
  }

  void _encolar(Frase f) {
    if (!f.urgente) {
      _cola.add(f);
      return;
    }
    // Un «Ahora» deja sin efecto el aviso con anticipación de la misma esquina que no llegó a decirse.
    if (f.esquina != null) _cola.removeWhere((p) => p.esquina == f.esquina);
    final despuesDeUrgentes = _cola.indexWhere((p) => !p.urgente);
    _cola.insert(despuesDeUrgentes == -1 ? _cola.length : despuesDeUrgentes, f);
    final actual = _diciendo;
    if (actual != null && !actual.urgente) _cortar();
  }

  /// Corta la frase que se está diciendo; la siguiente de la cola empieza enseguida.
  void _cortar() {
    _turno++;
    _diciendo = null;
    unawaited(_motor.callar());
  }

  void _decirSiguiente() {
    if (_diciendo != null || _cola.isEmpty || !_puedeHablar || _disposed) return;
    final frase = _cola.removeAt(0);
    final turno = ++_turno;
    _diciendo = frase;
    unawaited(_motor.hablar(frase.texto).whenComplete(() {
      if (turno != _turno) return; // la cortó otra frase o se calló todo
      _diciendo = null;
      _decirSiguiente();
    }));
  }

  void _vaciar() {
    _cola.clear();
    if (_diciendo != null) _cortar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _enPantalla = true;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // RNF-13: solo habla con la app en la pantalla.
        _enPantalla = false;
        _vaciar();
      case AppLifecycleState.inactive:
        break;
    }
  }

  void _avisar() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _navegacion.removeListener(_evaluar);
    _cola.clear();
    if (_diciendo != null) {
      _turno++;
      _diciendo = null;
      unawaited(_motor.callar());
    }
    super.dispose();
  }
}
