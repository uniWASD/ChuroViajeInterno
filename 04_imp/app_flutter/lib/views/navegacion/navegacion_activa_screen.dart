import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/eventos_controller.dart';
import '../../controllers/guia_voz_controller.dart';
import '../../controllers/map_controller.dart';
import '../../controllers/navegacion_controller.dart';
import '../../models/coordenada.dart';
import '../../models/navegacion.dart';
import '../../models/ruta.dart';
import '../../models/trafico.dart';
import '../../services/rutas/servicio_rutas.dart';
import '../../services/sesion/almacen_local.dart';
import '../../services/voz/motor_voz.dart';
import '../map/map_screen.dart';
import '../map/mapa_base.dart';
import '../tema/tema.dart';

/// Vista Navegación activa (CU-03): sigue la posición del conductor y muestra la calle que sigue con el sentido del
/// giro, y la distancia y el tiempo que faltan (RN-03.17, D-22). Se abre al tocar «Iniciar» en Cómo llegar. Una voz
/// dice lo mismo que la pantalla, y un botón la silencia (T-128, RN-03.21, RN-03.22).
class NavegacionActivaScreen extends StatelessWidget {
  const NavegacionActivaScreen({super.key});

  static Route<void> ruta(
    BuildContext context, {
    required RutaCalculada ruta,
    required Coordenada destino,
    List<Coordenada> paradas = const [],
  }) {
    final mapa = context.read<MapController>();
    final rutas = context.read<ServicioRutas>();
    final eventos = context.read<EventosController>();
    final motorVoz = context.read<MotorVoz>();
    final almacen = context.read<AlmacenLocal>();
    return MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => NavegacionController(
          ruta: ruta,
          destino: destino,
          paradas: paradas,
          mapa: mapa,
          rutas: rutas, // CU-04: revisa la ruta Activa cada 5 segundos
          eventos: () => eventos.eventos,
        ),
        // T-128: la guía por voz sigue a la navegación desde que empieza.
        child: ChangeNotifierProvider(
          lazy: false,
          create: (context) => GuiaVozController(
            navegacion: context.read<NavegacionController>(),
            motor: motorVoz,
            almacen: almacen,
            nombreTipo: (tipo) => eventos.catalogos?.tipo(tipo)?.nombre,
          ),
          child: const NavegacionActivaScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final construirMapa = context.read<ConstructorMapa>();
    final mapa = context.watch<MapController>();
    final nav = context.watch<NavegacionController>();
    final eventos = context.watch<EventosController>();
    final congestiones = eventos.congestiones;
    final falta = nav.trazadoQueFalta;
    return PopScope(
      // Volver atrás también termina la ruta: una ruta Activa sin su vista no se sigue (D-05).
      onPopInvokedWithResult: (salio, _) {
        if (salio) nav.cancelar();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Navegación')),
        body: Stack(
          children: [
            Positioned.fill(
              child: KeyedSubtree(
                key: ValueKey(mapa.intentoMapa),
                child: construirMapa(
                  context,
                  DatosMapa(
                    // #191 (punto 7): abre en el conductor o, si todavía no hay posición, al comienzo de la ruta;
                    // nunca en el destino. Después la cámara lo sigue.
                    centro: mapa.posicion ?? (falta.isNotEmpty ? falta.first : nav.destino),
                    mostrarUbicacion: mapa.siguiendoUbicacion,
                    seguirUbicacion: true,
                    marcas: [
                      for (final p in nav.paradasQueFaltan) MarcaMapa(p, TipoMarca.parada),
                      MarcaMapa(nav.destino, TipoMarca.destino),
                    ],
                    // #172: lo ya recorrido desaparece, como en Google Maps.
                    trazado: falta,
                    // #191: lo que falta de la ruta, de amarillo o de rojo donde hay congestión.
                    trafico: pintarRutaPorTrafico(falta, congestiones),
                    // RN-04.18: el evento queda a la vista, se acepte o se rechace la alternativa.
                    eventos: marcasDeEventos(eventos, congestiones: congestiones),
                    alTocar: (_) {},
                    alFallar: mapa.informarErrorMapa,
                  ),
                ),
              ),
            ),
            if (mapa.errorMapa != null) Positioned.fill(child: AvisoErrorMapa(controller: mapa)),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: nav.activa ? _Indicacion(nav: nav) : const SizedBox.shrink(),
            ),
            // #172: el resumen va en una hoja inferior con asa, como en el diseño.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // T-128: el botón de la voz va sobre la hoja, a la derecha, como en Google Maps.
                  if (nav.activa)
                    const Align(
                      alignment: Alignment.centerRight,
                      child: Padding(padding: EdgeInsets.fromLTRB(0, 0, 12, 12), child: _BotonVoz()),
                    ),
                  HojaInferior(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    child: SafeArea(
                      top: false,
                      child: nav.activa
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (nav.aviso != null) _Aviso(nav: nav, aviso: nav.aviso!, eventos: eventos),
                                _Resumen(nav: nav, sinUbicacion: mapa.posicion == null),
                              ],
                            )
                          : _Fin(nav: nav),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La calle que sigue y el sentido del giro; si no hay más cambios, la calle hasta el destino.
class _Indicacion extends StatelessWidget {
  final NavegacionController nav;

  const _Indicacion({required this.nav});

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final maniobra = nav.siguienteManiobra;
    final distancia = nav.distanciaASiguienteM;
    final calle = nav.calleActual;
    final (icono, titulo, detalle) = nav.fueraDeRuta
        // P-45: la voz dice lo mismo («Te saliste de la ruta»).
        ? (Icons.wrong_location_outlined, 'Te saliste de la ruta', 'Vuelve a la ruta para seguir las indicaciones')
        : maniobra == null
        ? (Icons.flag, 'Sigue hasta el destino', calle == null || calleSinNombre(calle) ? null : calle)
        : (
            switch (maniobra.giro) {
              Giro.derecha => Icons.turn_right,
              Giro.izquierda => Icons.turn_left,
              Giro.recto => Icons.straight,
            },
            textoManiobra(maniobra),
            'En ${textoDistanciaCorta(distancia!)}',
          );
    return Card(
      key: const Key('indicacion-navegacion'),
      color: esquema.primaryContainer,
      child: ListTile(
        leading: Icon(icono, size: 40, color: esquema.onPrimaryContainer),
        title: Text(
          titulo,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: esquema.onPrimaryContainer),
        ),
        subtitle: detalle == null ? null : Text(detalle, style: TextStyle(color: esquema.onPrimaryContainer)),
      ),
    );
  }
}

/// T-128: silencia o activa la voz (RN-03.22). Sin voz en español queda apagado, y la primera vez lo explica.
class _BotonVoz extends StatelessWidget {
  static const String mensajeSinVoz =
      'Tu teléfono no tiene voz en español. Puedes instalarla en los ajustes de texto a voz del teléfono.';

  const _BotonVoz();

  @override
  Widget build(BuildContext context) {
    final voz = context.watch<GuiaVozController>();
    if (voz.tomarAvisoSinVoz()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) _avisarSinVoz(context);
      });
    }
    final disponible = voz.disponible;
    final silenciada = voz.silenciada;
    final esquema = Theme.of(context).colorScheme;
    return FloatingActionButton.small(
      key: const Key('boton-voz'),
      heroTag: 'guia-voz',
      tooltip: !disponible
          ? 'Voz no disponible'
          : silenciada
          ? 'Activar la voz'
          : 'Silenciar la voz',
      shape: const CircleBorder(),
      backgroundColor: Colors.white,
      foregroundColor: disponible && !silenciada ? esquema.primary : Colors.grey.shade600,
      onPressed: () {
        if (disponible) {
          voz.alternarSilencio();
        } else if (voz.disponibilidad == DisponibilidadVoz.sinEspanol) {
          _avisarSinVoz(context);
        }
      },
      child: Icon(
        !disponible
            ? Icons.voice_over_off
            : silenciada
            ? Icons.volume_off
            : Icons.volume_up,
      ),
    );
  }

  static void _avisarSinVoz(BuildContext context) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(key: Key('aviso-sin-voz'), content: Text(mensajeSinVoz)),
    );
  }
}

/// RN-04.17: el aviso no tapa la indicación ni el mapa. Con alternativa, «Aceptar» y «Rechazar»; sin ella, solo
/// informa. Se cierra solo a los 15 segundos (RN-04.21) y lo dice.
class _Aviso extends StatelessWidget {
  final NavegacionController nav;
  final AvisoRuta aviso;
  final EventosController eventos;

  const _Aviso({required this.nav, required this.aviso, required this.eventos});

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final evento = aviso.evento;
    final tipo = evento == null ? null : eventos.catalogos?.tipo(evento.tipo)?.nombre ?? evento.tipo;
    final que = tipo == null ? 'Un evento afecta tu ruta.' : '$tipo en tu ruta.';
    final alternativa = aviso.alternativa;
    return Card(
      key: const Key('aviso-ruta'),
      color: esquema.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: esquema.onTertiaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(que, style: Theme.of(context).textTheme.titleMedium),
                ),
                Text('${aviso.segundosRestantes} s', key: const Key('aviso-segundos')),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              alternativa == null
                  ? 'No hay un camino mejor: sigue por esta ruta.'
                  : 'Hay una ruta mejor: ${textoTiempo(alternativa.tiempoS)} · ${textoDistancia(alternativa.distanciaM)}.',
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: alternativa == null
                  ? [TextButton(onPressed: nav.cerrarAviso, child: const Text('Entendido'))]
                  : [
                      TextButton(onPressed: nav.rechazarAlternativa, child: const Text('Rechazar')),
                      const SizedBox(width: 8),
                      FilledButton(onPressed: nav.aceptarAlternativa, child: const Text('Aceptar')),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Lo que falta y el botón «Cancelar».
class _Resumen extends StatelessWidget {
  final NavegacionController nav;
  final bool sinUbicacion;

  const _Resumen({required this.nav, required this.sinUbicacion});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${textoTiempo(nav.tiempoRestanteS)} · ${textoDistancia(nav.distanciaRestanteM.round())}',
                    key: const Key('falta-navegacion'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
                    nav.cancelar();
                    Navigator.of(context).maybePop();
                  },
                  child: const Text('Cancelar'),
                ),
              ],
            ),
            if (sinUbicacion)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Esperando tu ubicación…'),
              ),
          ],
        ),
      ),
    );
  }
}

/// La ruta terminó al llegar: el conductor vuelve al mapa.
class _Fin extends StatelessWidget {
  final NavegacionController nav;

  const _Fin({required this.nav});

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('fin-navegacion'),
      child: ListTile(
        leading: const Icon(Icons.where_to_vote, color: Colors.green, size: 36),
        title: Text(nav.fin == FinNavegacion.llegada ? 'Llegaste a tu destino' : 'Navegación terminada'),
        trailing: FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Volver al mapa'),
        ),
      ),
    );
  }
}
