import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../controllers/sesion_controller.dart';
import '../tema/tema.dart';
import 'logo_google.dart';

/// Abre un enlace en el navegador del teléfono. Devuelve falso si no se pudo.
typedef AbrirEnlace = Future<bool> Function(Uri enlace);

Future<bool> abrirEnNavegador(Uri enlace) => launchUrl(enlace, mode: LaunchMode.externalApplication);

/// Vista Inicio de sesión: la única disponible sin sesión (RN-08.1, RN-08.2). Desde aquí, antes de entrar, se puede
/// leer la política de privacidad (T-104, RNF-16).
///
/// El aspecto sigue el diseño de T-129 (03_des/DisenoUI): «Bienvenido, Iniciemos», el logo, el nombre y el botón
/// guindo de Google. El enlace a la política no está en el diseño, pero se mantiene por RNF-16.
class InicioSesionScreen extends StatelessWidget {
  const InicioSesionScreen({super.key, this.abrirEnlace = abrirEnNavegador});

  final AbrirEnlace abrirEnlace;

  /// La proporción del logo (assets/imagenes/logo_churoviaje.png), para reservar su lugar antes de que cargue.
  static const double _proporcionLogo = 756 / 574;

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
          content: Text('No se pudo abrir la política de privacidad. Está en churoviaje.orelqu.com/privacidad'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionController>();
    final tema = Theme.of(context);
    const estiloTitulo = TextStyle(fontFamily: fuenteChuro, fontSize: 26, fontWeight: FontWeight.w700, height: 1.25);
    return Scaffold(
      backgroundColor: Colors.white,
      // El logo es lo único que se achica: en una pantalla baja todo lo demás (el botón y el enlace a la política)
      // sigue a la vista sin tener que desplazar.
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 64, 28, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bienvenido,',
                    textAlign: TextAlign.center,
                    style: estiloTitulo.copyWith(color: ColoresChuro.guindo),
                  ),
                  Text(
                    'Iniciemos',
                    textAlign: TextAlign.center,
                    style: estiloTitulo.copyWith(color: ColoresChuro.negroTitulo),
                  ),
                  const Spacer(),
                  Flexible(
                    flex: 8,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: AspectRatio(
                        aspectRatio: _proporcionLogo,
                        child: Image.asset(
                          'assets/imagenes/logo_churoviaje.png',
                          key: const Key('logo-churoviaje'),
                          fit: BoxFit.contain,
                          semanticLabel: 'Logo de ChuroViaje',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'ChuroViaje',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: fuenteMarca, fontSize: 30, color: ColoresChuro.dorado),
                  ),
                  const Spacer(flex: 2),
                  const SizedBox(height: 24),
                  _BotonGoogle(ocupado: sesion.ocupado, alPresionar: sesion.iniciarConGoogle),
                  if (sesion.error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      sesion.error!,
                      key: const Key('error-sesion'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tema.colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    'Antes de entrar puedes leer qué datos usamos y por cuánto tiempo.',
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodySmall?.copyWith(color: ColoresChuro.textoSecundario),
                  ),
                  Center(
                    child: TextButton(
                      key: const Key('enlace-privacidad'),
                      style: TextButton.styleFrom(foregroundColor: ColoresChuro.guindo),
                      onPressed: () => _abrirPolitica(context),
                      child: const Text('Política de privacidad'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El botón guindo y redondeado con la G de Google. Mientras se inicia sesión queda deshabilitado y muestra la carga
/// en lugar de la G.
class _BotonGoogle extends StatelessWidget {
  const _BotonGoogle({required this.ocupado, required this.alPresionar});

  final bool ocupado;
  final VoidCallback alPresionar;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('boton-google'),
      onPressed: ocupado ? null : alPresionar,
      style: FilledButton.styleFrom(
        backgroundColor: ColoresChuro.guindo,
        foregroundColor: Colors.white,
        disabledBackgroundColor: ColoresChuro.guindo.withValues(alpha: 0.6),
        disabledForegroundColor: Colors.white,
        minimumSize: const Size.fromHeight(46),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: fuenteChuro, fontSize: 16, fontWeight: FontWeight.w700),
      ),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 26,
            child: Center(
              child: ocupado
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const LogoGoogle(tamano: 26),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(child: Text('Iniciar sesión con Google', overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// Lo que se ve mientras se lee la sesión guardada al abrir la app.
class CargandoSesion extends StatelessWidget {
  const CargandoSesion({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
