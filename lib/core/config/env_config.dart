enum AppEnvironment { dev, staging, prod }

class EnvConfig {
  EnvConfig._();

  static const String _envString = String.fromEnvironment(
    'ENV',
    defaultValue: 'dev',
  );

  static AppEnvironment get environment => switch (_envString) {
    'prod' => AppEnvironment.prod,
    'staging' => AppEnvironment.staging,
    _ => AppEnvironment.dev,
  };

  static String get baseUrl => switch (environment) {
    AppEnvironment.dev => 'https://dev-api.example.com/v1',
    AppEnvironment.staging => 'https://staging-api.example.com/v1',
    AppEnvironment.prod => 'https://api.example.com/v1',
  };

  static bool get enableLogging => environment != AppEnvironment.prod;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
