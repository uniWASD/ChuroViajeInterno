import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../controllers/sesion_controller.dart';

/// Abre un enlace en el navegador del teléfono. Devuelve falso si no se pudo.
typedef AbrirEnlace = Future<bool> Function(Uri enlace);

Future<bool> abrirEnNavegador(Uri enlace) =>
    launchUrl(enlace, mode: LaunchMode.externalApplication);

/// Vista Inicio de sesión: la única disponible sin sesión (RN-08.1, RN-08.2). Desde aquí, antes de entrar, se puede
/// leer la política de privacidad (T-104, RNF-16).
class InicioSesionScreen extends StatelessWidget {
  const InicioSesionScreen({super.key, this.abrirEnlace = abrirEnNavegador});

  final AbrirEnlace abrirEnlace;

  Future<void> _abrirPolitica(BuildContext context) async {
    final mensajes = ScaffoldMessenger.of(context);
    var abierta = false;
    try {
      abierta = await abrirEnlace(Uri.parse(AppConfig.politicaPrivacidadUrl));
    } catch (_) {
      abierta = false;
    }
    if (!abierta) {
      mensajes.showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo abrir la política de privacidad. Está en churoviaje.orelqu.com/privacidad',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionController>();
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.alt_route, size: 72, color: tema.colorScheme.primary),
                const SizedBox(height: 16),
                Text('ChuroViaje', style: tema.textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text(
                  'Rutas, eventos viales y combustible en Tarija.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  key: const Key('boton-google'),
                  onPressed: sesion.ocupado ? null : sesion.iniciarConGoogle,
                  icon: sesion.ocupado
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: const Text('Iniciar sesión con Google'),
                ),
                if (sesion.error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    sesion.error!,
                    key: const Key('error-sesion'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tema.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  'Antes de entrar puedes leer qué datos usamos y por cuánto tiempo.',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodySmall,
                ),
                TextButton(
                  key: const Key('enlace-privacidad'),
                  onPressed: () => _abrirPolitica(context),
                  child: const Text('Política de privacidad'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lo que se ve mientras se lee la sesión guardada al abrir la app.
class CargandoSesion extends StatelessWidget {
  const CargandoSesion({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
