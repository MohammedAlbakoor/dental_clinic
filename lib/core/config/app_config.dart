import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'environment.dart';

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.requestTimeout,
  });

  final Environment environment;
  final String apiBaseUrl;
  final Duration requestTimeout;

  factory AppConfig.fromEnvironment() {
    return AppConfig(
      environment: Environment.fromName(
        const String.fromEnvironment('APP_ENV', defaultValue: 'development'),
      ),
      apiBaseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8000',
      ),
      requestTimeout: const Duration(seconds: 30),
    );
  }
}

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});
