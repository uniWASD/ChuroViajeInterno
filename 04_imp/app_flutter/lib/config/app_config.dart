enum AppEnvironment { development, testing, production }

class AppConfig {
  static const String _environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String _developmentUrl = String.fromEnvironment(
    'API_URL_DEV',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const String _testingUrl = String.fromEnvironment(
    'API_URL_TEST',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const String _productionUrl = String.fromEnvironment(
    'API_URL_PROD',
    defaultValue: '',
  );

  /// Token público de Mapbox. No va en el repositorio: se pasa con
  /// `--dart-define=MAPBOX_ACCESS_TOKEN=pk...` al compilar o ejecutar la app.
  static const String mapboxToken = String.fromEnvironment(
    'MAPBOX_ACCESS_TOKEN',
  );

  static bool get tieneTokenMapbox => mapboxToken.isNotEmpty;

  /// T-104 (#81): la política de privacidad, publicada en el dominio del proyecto. Es la misma para todos los
  /// ambientes; se puede cambiar con `--dart-define=POLITICA_PRIVACIDAD_URL=...`.
  static const String politicaPrivacidadUrl = String.fromEnvironment(
    'POLITICA_PRIVACIDAD_URL',
    defaultValue: 'https://churoviaje.orelqu.com/privacidad',
  );

  /// Client ID web del proyecto de Google Cloud: el token de identidad sale para él y es el que valida el backend
  /// (`GOOGLE_CLIENT_ID`). Se pasa con `--dart-define=GOOGLE_SERVER_CLIENT_ID=...apps.googleusercontent.com`.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// Con `--dart-define=MAPA_TEXTURA=true`, en Android el mapa se dibuja como textura (Texture Layer Hybrid
  /// Composition) en lugar de Hybrid Composition: las listas y hojas que se desplazan sobre el mapa (Surtidores,
  /// Eventos) suelen ir más fluidas, a cambio de que el mapa copie cada cuadro. Es para comparar en el teléfono; sin
  /// la opción, el mapa queda como siempre.
  static const bool mapaEnTextura = bool.fromEnvironment(
    'MAPA_TEXTURA',
    defaultValue: false,
  );

  static const bool _rutaDeEjemplo = bool.fromEnvironment(
    'RUTA_DE_EJEMPLO',
    defaultValue: false,
  );

  /// Desde HU-10 la app inicia sesión y pide la ruta al backend. Con `--dart-define=RUTA_DE_EJEMPLO=true` la vista
  /// Cómo llegar usa la ruta de ejemplo, para probar sin backend. En producción, siempre al backend.
  static bool get usarRutaDeEjemplo => _rutaDeEjemplo && !isProduction;

  static AppEnvironment get environment {
    switch (_environment) {
      case 'testing':
        return AppEnvironment.testing;
      case 'production':
        return AppEnvironment.production;
      default:
        return AppEnvironment.development;
    }
  }

  static String get apiBaseUrl {
    switch (environment) {
      case AppEnvironment.development:
        return _developmentUrl;
      case AppEnvironment.testing:
        return _testingUrl;
      case AppEnvironment.production:
        return _productionUrl;
    }
  }

  static bool get isProduction => environment == AppEnvironment.production;

  static void validar() {
    final uri = Uri.tryParse(apiBaseUrl);

    if (apiBaseUrl.isEmpty || uri == null || !uri.hasAuthority) {
      throw StateError(
        'Falta una dirección válida del backend para el ambiente $_environment.',
      );
    }

    if (isProduction && uri.scheme != 'https') {
      throw StateError(
        'En producción la dirección del backend debe usar HTTPS.',
      );
    }
  }
}
