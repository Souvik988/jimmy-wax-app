import 'package:flutter/foundation.dart';

/// Public, non-secret build configuration. Only public identifiers and
/// publishable keys belong here; secrets live on the server.
enum AppEnvironment { development, staging, production }

enum DataSource { preview, expressApi, unconfigured }

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.dataSource,
    this.apiOrigin,
    this.previewToken = '',
    this.configurationError,
  });

  final AppEnvironment environment;
  final DataSource dataSource;
  final Uri? apiOrigin;
  final String previewToken;
  final String? configurationError;

  /// Short-lived Experience Studio preview token (`--dart-define=EXPERIENCE_PREVIEW_TOKEN=...`, created in the dashboard under
  /// Studio -> App -> Preview). Empty in normal builds. Never accepted in production builds.
  static String get experiencePreviewToken =>
      const String.fromEnvironment('EXPERIENCE_PREVIEW_TOKEN');

  /// Build-time values (`--dart-define` / `--dart-define-from-file`).
  static AppConfig fromEnvironment() => AppConfig.resolve(
    appEnv: const String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'development',
    ),
    apiOrigin: const String.fromEnvironment('API_ORIGIN'),
    previewCatalog: const bool.fromEnvironment('ENABLE_PREVIEW_CATALOG'),
    previewToken: experiencePreviewToken,
    releaseMode: kReleaseMode,
    debugMode: kDebugMode,
  );

  /// Pure resolver so the selection rules are unit-testable.
  ///
  /// Preview fixtures are used only when explicitly enabled and never in
  /// production. The API origin must be https outside development. Otherwise
  /// the app is unconfigured and shows the configuration screen, never silent
  /// sample data.
  static AppConfig resolve({
    required String appEnv,
    String apiOrigin = '',
    bool previewCatalog = false,
    String previewToken = '',
    bool releaseMode = false,
    bool debugMode = true,
  }) {
    final environmentName = appEnv.trim();
    final env = AppEnvironment.values.firstWhere(
      (e) => e.name == environmentName,
      orElse: () => AppEnvironment.development,
    );
    AppConfig rejected(String reason) => AppConfig(
      environment: env,
      dataSource: DataSource.unconfigured,
      configurationError: reason,
    );
    if (!AppEnvironment.values.any((e) => e.name == environmentName)) {
      return rejected('APP_ENV must be development, staging or production.');
    }
    final preview = previewToken.trim();
    if ((previewCatalog || preview.isNotEmpty) &&
        (env == AppEnvironment.production || releaseMode || !debugMode)) {
      return rejected(
        'Preview catalogue and Experience Studio preview tokens are permitted '
        'only in non-production debug builds. Remove ENABLE_PREVIEW_CATALOG '
        'and EXPERIENCE_PREVIEW_TOKEN from this build configuration.',
      );
    }
    final rawOrigin = apiOrigin.trim();
    final origin = rawOrigin.isEmpty ? null : Uri.tryParse(rawOrigin);
    final originOk =
        origin != null &&
        origin.hasAuthority &&
        origin.host.isNotEmpty &&
        origin.userInfo.isEmpty &&
        !origin.hasQuery &&
        !origin.hasFragment &&
        (origin.path.isEmpty || origin.path == '/') &&
        !RegExp(r'\s').hasMatch(rawOrigin) &&
        (origin.scheme == 'https' ||
            (env == AppEnvironment.development &&
                !releaseMode &&
                origin.scheme == 'http'));
    if (rawOrigin.isNotEmpty && !originOk) {
      return rejected(
        'API_ORIGIN must be an absolute HTTPS origin without credentials, '
        'path, query or fragment. HTTP is allowed only in development builds.',
      );
    }
    if (previewCatalog && preview.isEmpty) {
      return AppConfig(
        environment: env,
        dataSource: DataSource.preview,
        apiOrigin: originOk ? origin : null,
      );
    }
    if (originOk) {
      return AppConfig(
        environment: env,
        dataSource: DataSource.expressApi,
        apiOrigin: origin,
        previewToken: preview,
      );
    }
    return rejected('Set API_ORIGIN to the public commerce API origin.');
  }
}
