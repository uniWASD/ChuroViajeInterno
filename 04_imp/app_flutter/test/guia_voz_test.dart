import 'dart:ui' show AppLifecycleState;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/controllers/guia_voz_controller.dart';
import 'package:app_flutter/controllers/map_controller.dart';
import 'package:app_flutter/controllers/navegacion_controller.dart';
import 'package:app_flutter/models/coordenada.dart';
import 'package:app_flutter/models/evento_vial.dart';
import 'package:app_flutter/models/guia_voz.dart';
import 'package:app_flutter/models/navegacion.dart';
import 'package:app_flutter/models/revision_ruta.dart';
import 'package:app_flutter/models/ruta.dart';
import 'package:app_flutter/services/voz/motor_voz.dart';

import 'dobles/dobles_mapa.dart';
import 'dobles/dobles_sesion.dart';
import 'dobles/dobles_voz.dart';
import 'dobles/rutas_de_navegacion.dart';

/// T-128 (#207): la guía por voz, con un motor falso y posiciones simuladas a lo largo de la ruta.

/// Una cuadra corta de 70 m entre los dos giros, como las del centro de Tarija.
final Coordenada _c70 = desplazar(esquinaZigzagB, surM: 70);
final RutaCalculada rutaCuadraCorta = RutaCalculada(
  estado: EstadoRuta.encontrada,
  distanciaM: 670,
  tiempoS: 140,
  trazado: [esquinaA, esquinaZigzagB, _c70, desplazar(_c70, esteM: 300)],
  tramos: const [TramoRuta('a', 'Calle Sucre'), TramoRuta('b', 'Calle Colón'), TramoRuta('c', 'Calle Bolívar')],
);

/// Empieza por una calle sin nombre.
final RutaCalculada rutaSinNombreAlComienzo = RutaCalculada(
  estado: EstadoRuta.encontrada,
  distanciaM: 500,
  tiempoS: 100,
  trazado: [esquinaA, esquinaZigzagB, desplazar(esquinaZigzagB, norteM: 200)],
  tramos: const [TramoRuta('a', 'Sin nombre'), TramoRuta('b', 'Pje. Los Álamos')],
);

final EventoVial accidente = EventoVial(
  id: 153,
  tipo: 'ACCIDENTE',
  ubicacion: desplazar(esquinaZigzagB, surM: 100),
  momentoOcurrencia: DateTime.utc(2026, 11, 30, 14),
  estado: 'ACTIVO',
  confirmado: false,
  origen: 'CONDUCTOR',
);

final EventoVial otroEvento = EventoVial(
  id: 160,
  tipo: 'OTRO',
  ubicacion: desplazar(esquinaZigzagC, esteM: 100),
  momentoOcurrencia: DateTime.utc(2026, 11, 30, 14),
  estado: 'ACTIVO',
  confirmado: false,
  origen: 'CONDUCTOR',
);

const _nombres = {'ACCIDENTE': 'Accidente', 'CONTROL_POLICIAL': 'Control policial', 'OTRO': 'Otro'};

/// La navegación y la guía con la ubicación, la voz y el reloj falsos.
class Escenario {
  final FakeAsync tiempo;
  final RutaCalculada ruta;
  final UbicacionFalsa ubicacion = UbicacionFalsa();
  final ServicioRutasFalso rutas = ServicioRutasFalso();
  late final MapController mapa = MapController(ubicacion);
  late final NavegacionController nav;
  late final GuiaVozController voz;
  final MotorVozFalso motor;
  final AlmacenFalso almacen;
  late final Trazado trazado = Trazado(ruta.trazado);
  List<EventoVial> eventos = [];
  double _recorrido = 0;

  Escenario(this.tiempo, this.ruta, {MotorVozFalso? motor, AlmacenFalso? almacen, bool revisar = false})
    : motor = motor ?? MotorVozFalso(),
      almacen = almacen ?? AlmacenFalso() {
    mapa.activarUbicacion();
    tiempo.flushMicrotasks();
    nav = NavegacionController(
      ruta: ruta,
      destino: ruta.trazado.last,
      mapa: mapa,
      rutas: revisar ? rutas : null,
      eventos: () => eventos,
    );
    ir(ruta.trazado.first);
    voz = GuiaVozController(
      navegacion: nav,
      motor: this.motor,
      almacen: this.almacen,
      nombreTipo: (tipo) => _nombres[tipo],
    );
    tiempo.flushMicrotasks();
  }

  List<String> get dichas => motor.dichas;

  void ir(Coordenada c) {
    ubicacion.emitir(c);
    tiempo.flushMicrotasks();
  }

  /// Avanza sobre la ruta de 10 en 10 m, como un auto con una lectura del GPS por segundo, hasta [hastaM].
  void avanzar(double hastaM) {
    while (_recorrido + 10 <= hastaM) {
      _recorrido += 10;
      ir(trazado.puntoEn(_recorrido));
    }
  }

  void cerrar() {
    voz.dispose();
    nav.dispose();
    mapa.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CP-216: giros a los dos lados', () {
    test('dice la primera indicación y, en cada giro, el aviso a 200 m y el de «Ahora», una sola vez cada uno', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag);
        expect(e.dichas, ['Sigue por Calle Sucre']);

        e.avanzar(90);
        expect(e.dichas, hasLength(1), reason: 'a 210 m de la esquina todavía no avisa');
        e.avanzar(800);
        expect(e.dichas, [
          'Sigue por Calle Sucre',
          'En 200 metros, gira a la derecha en Avenida Las Américas',
          'Ahora, gira a la derecha en Avenida Las Américas',
          'En 200 metros, gira a la izquierda',
          'Ahora, gira a la izquierda',
          'Sigue hasta el destino',
          'Llegaste a tu destino',
        ]);
        e.cerrar();
      });
    });

    test('con una cuadra de 70 m entre dos giros, la segunda esquina solo tiene el aviso de «Ahora»', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaCuadraCorta);
        e.avanzar(670);
        expect(e.dichas, [
          'Sigue por Calle Sucre',
          'En 200 metros, gira a la derecha en Calle Colón',
          'Ahora, gira a la derecha en Calle Colón',
          'Ahora, gira a la izquierda en Calle Bolívar',
          'Sigue hasta el destino',
          'Llegaste a tu destino',
        ]);
        e.cerrar();
      });
    });

    test('un giro a la izquierda dice lo mismo que la pantalla', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaHaciaElNorte);
        e.avanzar(260);
        final m = e.nav.siguienteManiobra!;
        expect(textoManiobra(m), 'Gira a la izquierda en Calle Bolívar');
        expect(e.dichas.last, 'Ahora, gira a la izquierda en Calle Bolívar');
        e.cerrar();
      });
    });

    test('«Ahora» corta un aviso que se está diciendo y quita de la cola el anticipado de la misma esquina', () {
      fakeAsync((t) {
        final motor = MotorVozFalso(instantaneo: false);
        final e = Escenario(t, rutaZigzag, motor: motor);
        expect(e.voz.diciendo, 'Sigue por Calle Sucre');
        // La primera frase sigue sonando: el aviso a 200 m queda en la cola, y el «Ahora» lo reemplaza.
        e.avanzar(260);
        expect(e.voz.diciendo, 'Ahora, gira a la derecha en Avenida Las Américas');
        expect(motor.vecesCallado, 1);
        motor.terminarFrase();
        t.flushMicrotasks();
        expect(motor.dichas, ['Sigue por Calle Sucre', 'Ahora, gira a la derecha en Avenida Las Américas']);
        e.cerrar();
      });
    });
  });

  group('CP-217: de frente, el final y la llegada', () {
    test('donde la calle cambia de nombre sin girar dice «Sigue derecho por …» una vez', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaRecta);
        e.avanzar(400);
        expect(e.dichas, [
          'Sigue por Calle Sucre',
          'Sigue derecho por Calle Colón',
          'Sigue hasta el destino',
          'Llegaste a tu destino',
        ]);
        e.cerrar();
      });
    });

    test('sin giros en toda la ruta, la primera indicación ya dice que siga hasta el destino', () {
      fakeAsync((t) {
        final sinGiros = RutaCalculada(
          estado: EstadoRuta.encontrada,
          distanciaM: 300,
          tiempoS: 60,
          trazado: [esquinaA, desplazar(esquinaA, esteM: 300)],
          tramos: const [TramoRuta('a', 'Calle Sucre')],
        );
        final e = Escenario(t, sinGiros);
        e.avanzar(300);
        expect(e.dichas, ['Sigue por Calle Sucre hasta el destino', 'Llegaste a tu destino']);
        e.cerrar();
      });
    });

    test('al cancelar calla y no dice nada más', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag, motor: MotorVozFalso(instantaneo: false));
        e.nav.cancelar();
        t.flushMicrotasks();
        expect(e.voz.diciendo, isNull);
        expect(e.motor.vecesCallado, 1);
        expect(e.dichas, ['Sigue por Calle Sucre']);
        e.cerrar();
      });
    });
  });

  group('CP-218: calles sin nombre y distancias', () {
    test('una calle sin nombre se dice solo con el giro, en la voz y en la pantalla', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag);
        e.avanzar(400);
        expect(textoManiobra(e.nav.siguienteManiobra!), 'Gira a la izquierda');
        expect(e.dichas.where((f) => f.toLowerCase().contains('sin nombre')), isEmpty);
        e.cerrar();
      });
    });

    test('empezando por una calle sin nombre dice «Sigue por esta calle», y las abreviaturas se leen completas', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaSinNombreAlComienzo);
        e.avanzar(500);
        expect(e.dichas.take(3), [
          'Sigue por esta calle',
          'En 200 metros, gira a la izquierda en Pasaje Los Álamos',
          'Ahora, gira a la izquierda en Pasaje Los Álamos',
        ]);
        e.cerrar();
      });
    });

    test('ninguna frase tiene decimales ni el identificador de un tramo', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag);
        e.avanzar(800);
        for (final f in e.dichas) {
          expect(f, isNot(matches(RegExp(r'\d[.,]\d'))), reason: f);
          expect(f, isNot(contains('osm:')), reason: f);
        }
        e.cerrar();
      });
    });

    test('P-44: las distancias se redondean sin decimales', () {
      expect(textoDistanciaVoz(200), '200 metros');
      expect(textoDistanciaVoz(183.4), '200 metros');
      expect(textoDistanciaVoz(137), '150 metros');
      expect(textoDistanciaVoz(86.6), '90 metros');
      expect(textoDistanciaVoz(97), '100 metros');
      expect(textoDistanciaVoz(1234), '1 kilómetro');
      expect(textoDistanciaVoz(1600), '1 kilómetro y medio');
      expect(textoDistanciaVoz(2100), '2 kilómetros');
      expect(paraVoz('Av. Las Américas'), 'Avenida Las Américas');
      expect(paraVoz('Calle Gral. Trigo'), 'Calle General Trigo');
      expect(paraVoz('Calle Avaroa'), 'Calle Avaroa', reason: 'solo la abreviatura entera');
    });
  });

  group('CP-219: avisos de la revisión de la ruta (CU-04)', () {
    test('un accidente con alternativa se dice en una frase corta, una sola vez', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag, revisar: true);
        e.eventos = [accidente];
        e.avanzar(40);
        e.rutas.revision = RevisionRuta(estado: EstadoRevision.alternativa, eventoId: 153, alternativa: rutaZigzag);
        t.elapse(NavegacionController.cicloRevision);
        expect(e.dichas.last, 'Accidente adelante. Hay una ruta mejor; acéptala en la pantalla');
        // Mientras el aviso cuenta sus 15 segundos, la navegación avisa cada segundo; la voz no lo repite.
        t.elapse(const Duration(seconds: 15));
        expect(e.dichas.where((f) => f.startsWith('Accidente')), hasLength(1));
        e.cerrar();
      });
    });

    test('sin alternativa solo dice el evento; uno de tipo «Otro» es «un evento»', () {
      expect(fraseAvisoRuta(tipo: 'ACCIDENTE', nombreTipo: 'Accidente', conAlternativa: false), 'Accidente adelante');
      expect(fraseAvisoRuta(tipo: 'OTRO', nombreTipo: 'Otro', conAlternativa: false), 'Hay un evento adelante');
      expect(fraseAvisoRuta(conAlternativa: false), 'Hay un evento adelante');
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag, revisar: true);
        e.eventos = [otroEvento];
        e.avanzar(40);
        e.rutas.revision = const RevisionRuta(estado: EstadoRevision.sinAlternativa, eventoId: 160);
        t.elapse(NavegacionController.cicloRevision);
        expect(e.dichas.last, 'Hay un evento adelante');
        e.cerrar();
      });
    });

    test('al aceptar la alternativa sigue con la ruta nueva sin repetir la primera indicación', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag, revisar: true);
        e.eventos = [accidente];
        e.avanzar(40);
        final nueva = RutaCalculada(
          estado: EstadoRuta.encontrada,
          distanciaM: 460,
          tiempoS: 90,
          trazado: [
            desplazar(esquinaA, esteM: 40),
            desplazar(esquinaA, esteM: 100),
            desplazar(esquinaA, esteM: 100, norteM: 300),
          ],
          tramos: const [TramoRuta('x', 'Calle Sucre'), TramoRuta('y', 'Calle Colón')],
        );
        e.rutas.revision = RevisionRuta(estado: EstadoRevision.alternativa, eventoId: 153, alternativa: nueva);
        t.elapse(NavegacionController.cicloRevision);
        e.nav.aceptarAlternativa();
        t.flushMicrotasks();
        expect(e.nav.versionRuta, 2);
        // La esquina de la ruta nueva está a 60 m: no hay anticipado, sí «Ahora» al acercarse.
        e.ir(desplazar(esquinaA, esteM: 60));
        expect(e.dichas.last, 'Ahora, gira a la izquierda en Calle Colón');
        expect(e.dichas.where((f) => f == 'Sigue por Calle Sucre'), hasLength(1));
        e.cerrar();
      });
    });
  });

  group('CP-220: silencio', () {
    test('silenciar calla al instante y se recuerda en la siguiente navegación', () {
      fakeAsync((t) {
        final almacen = AlmacenFalso();
        final e = Escenario(t, rutaZigzag, motor: MotorVozFalso(instantaneo: false), almacen: almacen);
        expect(e.voz.diciendo, 'Sigue por Calle Sucre');
        e.voz.alternarSilencio();
        t.flushMicrotasks();
        expect(e.voz.silenciada, isTrue);
        expect(e.voz.diciendo, isNull);
        expect(e.motor.vecesCallado, 1);
        expect(almacen.datos[GuiaVozController.claveSilencio], '1');
        e.avanzar(800);
        expect(e.dichas, ['Sigue por Calle Sucre'], reason: 'silenciada no dice nada');
        e.cerrar();

        // Otra navegación, con lo guardado en el teléfono: empieza silenciada.
        final otra = Escenario(t, rutaZigzag, almacen: almacen);
        expect(otra.voz.silenciada, isTrue);
        expect(otra.dichas, isEmpty);
        // Al activarla no se dice lo que se calló, solo lo que viene.
        otra.voz.alternarSilencio();
        t.flushMicrotasks();
        expect(almacen.datos[GuiaVozController.claveSilencio], '0');
        otra.avanzar(260);
        expect(otra.dichas, [
          'En 200 metros, gira a la derecha en Avenida Las Américas',
          'Ahora, gira a la derecha en Avenida Las Américas',
        ]);
        otra.cerrar();
      });
    });
  });

  group('CP-221: solo con la app en la pantalla', () {
    test('en segundo plano calla, no habla, y al volver no repite lo que pasó', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag, motor: MotorVozFalso(instantaneo: false));
        e.voz.didChangeAppLifecycleState(AppLifecycleState.paused);
        expect(e.voz.diciendo, isNull, reason: 'la primera frase se corta');
        e.avanzar(280);
        expect(e.dichas, ['Sigue por Calle Sucre']);
        e.voz.didChangeAppLifecycleState(AppLifecycleState.resumed);
        e.motor.instantaneo = true;
        e.avanzar(800);
        expect(e.dichas, [
          'Sigue por Calle Sucre',
          'En 200 metros, gira a la izquierda',
          'Ahora, gira a la izquierda',
          'Sigue hasta el destino',
          'Llegaste a tu destino',
        ]);
        e.cerrar();
      });
    });
  });

  group('CP-222: sin conexión y sin voz en español', () {
    test('sin voz en español no dice nada, avisa una sola vez y la navegación sigue', () {
      fakeAsync((t) {
        final motor = MotorVozFalso(disponibilidad: DisponibilidadVoz.sinEspanol);
        final e = Escenario(t, rutaZigzag, motor: motor);
        expect(e.voz.disponible, isFalse);
        expect(e.voz.tomarAvisoSinVoz(), isTrue);
        expect(e.voz.tomarAvisoSinVoz(), isFalse, reason: 'el aviso se muestra una vez');
        e.avanzar(800);
        expect(motor.dichas, isEmpty);
        expect(e.nav.fin, FinNavegacion.llegada);
        e.cerrar();
        // Otra navegación en la misma apertura de la app no vuelve a avisar.
        final otra = Escenario(t, rutaZigzag, motor: motor);
        expect(otra.voz.tomarAvisoSinVoz(), isFalse);
        otra.cerrar();
      });
    });

    test('D-51: elige la voz en español del teléfono, primero la de Latinoamérica y la que no necesita red', () {
      expect(
        elegirVoz([
          {'name': 'es-es-x-eea-local', 'locale': 'es-ES', 'network_required': '0'},
          {'name': 'es-us-x-esd-network', 'locale': 'es-US', 'network_required': '1'},
          {'name': 'es-us-x-esc-local', 'locale': 'es-US', 'network_required': '0'},
          {'name': 'en-us-x-sfg-local', 'locale': 'en-US', 'network_required': '0'},
        ]),
        {'name': 'es-us-x-esc-local', 'locale': 'es-US'},
      );
      expect(elegirVoz([{'name': 'Mónica', 'locale': 'es_ES'}]), {'name': 'Mónica', 'locale': 'es-ES'});
      expect(elegirVoz([{'name': 'Samantha', 'locale': 'en-US'}]), isNull);
      expect(elegirVoz(const []), isNull);
    });
  });

  group('CP-223: fuera de la ruta', () {
    test('al pasarse de una esquina no anuncia la siguiente, dice una vez que se salió y sigue al volver', () {
      fakeAsync((t) {
        final e = Escenario(t, rutaZigzag);
        e.avanzar(290);
        final antes = e.dichas.length;
        // Sigue de frente por Calle Sucre en vez de girar a la derecha.
        for (var m = 10; m <= 80; m += 10) {
          e.ir(desplazar(esquinaZigzagB, esteM: m.toDouble()));
        }
        expect(e.nav.fueraDeRuta, isTrue);
        expect(e.dichas.skip(antes), ['Te saliste de la ruta']);
        // Vuelve a la esquina y dobla.
        for (var m = 70; m >= 0; m -= 10) {
          e.ir(desplazar(esquinaZigzagB, esteM: m.toDouble()));
        }
        expect(e.nav.fueraDeRuta, isFalse);
        e.ir(desplazar(esquinaZigzagB, surM: 30));
        expect(e.dichas.skip(antes), ['Te saliste de la ruta', 'En 150 metros, gira a la izquierda']);
        e.cerrar();
      });
    });
  });
}
