import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:app_flutter/app_providers.dart';
import 'package:app_flutter/controllers/guia_voz_controller.dart';
import 'package:app_flutter/models/coordenada.dart';
import 'package:app_flutter/services/api/api_client.dart';
import 'package:app_flutter/services/voz/motor_voz.dart';
import 'package:app_flutter/views/map/map_screen.dart';

import 'dobles/dobles_mapa.dart';
import 'dobles/dobles_sesion.dart';
import 'dobles/dobles_voz.dart';
import 'dobles/rutas_de_navegacion.dart';

/// T-128 (#207): la guía por voz en la vista Navegación activa.
void main() {
  late UbicacionFalsa ubicacion;
  late MapaFalso mapa;
  late AlmacenFalso almacen;
  late MotorVozFalso motor;

  setUp(() {
    almacen = AlmacenFalso.conSesionVigente();
    motor = MotorVozFalso();
  });

  Widget app() {
    ubicacion = UbicacionFalsa();
    mapa = MapaFalso();
    return MultiProvider(
      providers: createAppProviders(
        apiClient: ApiClient(client: MockClient(sinEventos((_) async => http.Response('{}', 200)))),
        ubicacion: ubicacion,
        servicioRutas: ServicioRutasFalso(respuesta: rutaZigzag),
        constructorMapa: mapa.construir,
        almacen: almacen,
        google: GoogleFalso(),
        cola: ColaFalsa(),
        conectividad: ConectividadFalsa(),
        motorVoz: motor,
      ),
      child: const MaterialApp(home: Scaffold(body: MapScreen())),
    );
  }

  Future<void> iniciarNavegacion(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    ubicacion.emitir(esquinaA);
    await tester.pump();
    mapa.ultimo!.alTocar(esquinaZigzagD);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('como-llegar-lugar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('iniciar-navegacion')));
    await tester.pumpAndSettle();
  }

  Future<void> ir(WidgetTester tester, Coordenada p) async {
    ubicacion.emitir(p);
    await tester.pump();
    await tester.pump();
  }

  Future<void> volverAlMapa(WidgetTester tester) async {
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  }

  testWidgets('al empezar la navegación la voz da la primera indicación', (tester) async {
    await iniciarNavegacion(tester);
    expect(motor.dichas, ['Sigue por Calle Sucre']);
    await ir(tester, desplazar(esquinaA, esteM: 100));
    expect(motor.dichas.last, 'En 200 metros, gira a la derecha en Avenida Las Américas');
    // La pantalla dice lo mismo, con el nombre como viene en la ruta.
    expect(find.text('Gira a la derecha en Av. Las Américas'), findsOneWidget);
  });

  testWidgets('CP-220: el botón silencia y activa la voz, y se recuerda en la siguiente navegación', (tester) async {
    await iniciarNavegacion(tester);
    final boton = find.byKey(const Key('boton-voz'));
    expect(boton, findsOneWidget);
    expect(find.descendant(of: boton, matching: find.byIcon(Icons.volume_up)), findsOneWidget);
    expect(find.byTooltip('Silenciar la voz'), findsOneWidget);

    await tester.tap(boton);
    await tester.pump();
    expect(find.descendant(of: boton, matching: find.byIcon(Icons.volume_off)), findsOneWidget);
    expect(find.byTooltip('Activar la voz'), findsOneWidget);
    expect(almacen.datos[GuiaVozController.claveSilencio], '1');
    await ir(tester, desplazar(esquinaA, esteM: 100));
    expect(motor.dichas, ['Sigue por Calle Sucre'], reason: 'silenciada no avisa la esquina');

    // Otra navegación: empieza silenciada y no dice la primera indicación.
    await volverAlMapa(tester);
    motor.dichas.clear();
    mapa.ultimo!.alTocar(esquinaZigzagD);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('como-llegar-lugar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('iniciar-navegacion')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('boton-voz')), matching: find.byIcon(Icons.volume_off)),
        findsOneWidget);
    expect(motor.dichas, isEmpty);
  });

  testWidgets('CP-221: con la app en segundo plano la voz calla y no habla', (tester) async {
    motor.instantaneo = false;
    await iniciarNavegacion(tester);
    expect(motor.dichas, ['Sigue por Calle Sucre']);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(motor.vecesCallado, 1);
    await ir(tester, desplazar(esquinaA, esteM: 100));
    expect(motor.dichas, ['Sigue por Calle Sucre']);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await ir(tester, desplazar(esquinaA, esteM: 260));
    expect(motor.dichas.last, 'Ahora, gira a la derecha en Avenida Las Américas');
    expect(motor.dichas.where((f) => f.startsWith('En 200 metros')), isEmpty, reason: 'no repite lo que calló');
  });

  testWidgets('CP-222: sin voz en español, el botón queda apagado y la app lo avisa una sola vez', (tester) async {
    motor.disponibilidad = DisponibilidadVoz.sinEspanol;
    await iniciarNavegacion(tester);
    expect(find.byKey(const Key('aviso-sin-voz')), findsOneWidget);
    expect(find.textContaining('no tiene voz en español'), findsOneWidget);
    final boton = find.byKey(const Key('boton-voz'));
    expect(find.descendant(of: boton, matching: find.byIcon(Icons.voice_over_off)), findsOneWidget);
    expect(find.byTooltip('Voz no disponible'), findsOneWidget);
    // La navegación sigue igual, sin voz.
    await ir(tester, desplazar(esquinaA, esteM: 260));
    expect(find.text('Gira a la derecha en Av. Las Américas'), findsOneWidget);
    expect(motor.dichas, isEmpty);
    // El aviso se cierra solo y no vuelve con cada posición.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await ir(tester, desplazar(esquinaA, esteM: 280));
    expect(find.byKey(const Key('aviso-sin-voz')), findsNothing);
  });

  testWidgets('CP-223 y CP-218: fuera de la ruta y en la calle sin nombre, la pantalla dice lo mismo que la voz',
      (tester) async {
    await iniciarNavegacion(tester);
    await ir(tester, desplazar(esquinaA, esteM: 290));
    await ir(tester, desplazar(esquinaZigzagB, esteM: 50));
    expect(find.text('Te saliste de la ruta'), findsOneWidget);
    expect(motor.dichas.last, 'Te saliste de la ruta');

    await ir(tester, desplazar(esquinaZigzagB, surM: 30));
    expect(find.text('Te saliste de la ruta'), findsNothing);
    expect(find.text('Gira a la izquierda'), findsOneWidget, reason: 'una calle sin nombre se dice solo con el giro');
    expect(find.textContaining('Sin nombre'), findsNothing);
  });
}
