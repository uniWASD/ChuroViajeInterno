import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:app_flutter/config/app_config.dart';
import 'package:app_flutter/controllers/sesion_controller.dart';
import 'package:app_flutter/services/api/api_client.dart';
import 'package:app_flutter/services/catalogos/servicio_catalogos.dart';
import 'package:app_flutter/services/sesion/servicio_sesion.dart';
import 'package:app_flutter/views/sesion/inicio_sesion_screen.dart';

import 'dobles/dobles_sesion.dart';

/// T-104 (#81), CP-133: la política de privacidad se abre desde la vista Inicio de sesión, sin cuenta.
void main() {
  late List<Uri> abiertos;
  late List<String> pedidosAlBackend;

  Widget pantalla({bool abre = true}) {
    abiertos = [];
    pedidosAlBackend = [];
    final api = ApiClient(
      client: MockClient((pedido) async {
        pedidosAlBackend.add(pedido.url.path);
        return http.Response('{}', 200);
      }),
    );
    final almacen = AlmacenFalso();
    return ChangeNotifierProvider(
      create: (_) => SesionController(
        servicio: ServicioSesion(api),
        google: GoogleFalso(),
        almacen: almacen,
        catalogos: ServicioCatalogos(api, almacen),
      ),
      child: MaterialApp(
        home: InicioSesionScreen(
          abrirEnlace: (enlace) async {
            abiertos.add(enlace);
            return abre;
          },
        ),
      ),
    );
  }

  testWidgets('CP-133: sin cuenta, el enlace abre la política del dominio en el navegador', (tester) async {
    await tester.pumpWidget(pantalla());
    expect(find.text('Política de privacidad'), findsOneWidget);

    await tester.tap(find.byKey(const Key('enlace-privacidad')));
    await tester.pump();

    expect(abiertos, [Uri.parse('https://churoviaje.orelqu.com/privacidad')]);
    expect(abiertos.single.toString(), AppConfig.politicaPrivacidadUrl);
    expect(pedidosAlBackend, isEmpty, reason: 'leer la política no pide nada al backend ni una sesión');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Si el teléfono no puede abrir el enlace, lo dice y muestra la dirección', (tester) async {
    await tester.pumpWidget(pantalla(abre: false));
    await tester.tap(find.byKey(const Key('enlace-privacidad')));
    await tester.pump();

    expect(find.textContaining('churoviaje.orelqu.com/privacidad'), findsOneWidget);
  });

  test('CP-133: la página publicada menciona al proveedor del LLM y a ANH, y lo que pide RNF-16', () {
    final pagina = File('../../06_proyect/servidor/web/privacidad/index.html').readAsStringSync();
    for (final texto in [
      'Gemini', // proveedor del LLM (Visión 6.3, D-17)
      'revisores humanos',
      'Agencia Nacional de Hidrocarburos (ANH)', // RN-09.3
      'solo con la app abierta', // RNF-13
      'No guardamos el historial', // RNF-17
      'Cuánto tiempo guardamos cada dato', // 06_base_de_datos.md
      'nunca con tu nombre', // RNF-10
    ]) {
      expect(pagina, contains(texto), reason: texto);
    }
  });
}
