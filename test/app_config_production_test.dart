import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/app/config/app_config.dart';

void main() {
  group('production configuration guard', () {
    test(
      'rejects both previews even with an otherwise valid production API',
      () {
        for (final preview in ['catalogue', 'studio']) {
          final config = AppConfig.resolve(
            appEnv: 'production',
            apiOrigin: 'https://api.example.com',
            previewCatalog: preview == 'catalogue',
            previewToken: preview == 'studio' ? 'test-preview-placeholder' : '',
          );
          expect(config.dataSource, DataSource.unconfigured);
          expect(config.configurationError, contains('non-production debug'));
          expect(config.previewToken, isEmpty);
        }
      },
    );

    test('release cannot bypass preview checks with APP_ENV development', () {
      final config = AppConfig.resolve(
        appEnv: 'development',
        apiOrigin: 'https://api.example.com',
        previewToken: 'test-preview-placeholder',
        releaseMode: true,
      );
      expect(config.dataSource, DataSource.unconfigured);
      expect(config.previewToken, isEmpty);
    });

    test('profile builds also refuse draft access', () {
      expect(
        AppConfig.resolve(
          appEnv: 'staging',
          apiOrigin: 'https://api.example.com',
          previewCatalog: true,
          debugMode: false,
        ).dataSource,
        DataSource.unconfigured,
      );
    });

    test('release requires https even in development', () {
      expect(
        AppConfig.resolve(
          appEnv: 'development',
          apiOrigin: 'http://10.0.2.2:8080',
          releaseMode: true,
        ).dataSource,
        DataSource.unconfigured,
      );
    });

    test(
      'unknown environment never silently weakens security to development',
      () {
        final config = AppConfig.resolve(
          appEnv: 'prodution',
          apiOrigin: 'http://api.example.com',
        );
        expect(config.dataSource, DataSource.unconfigured);
        expect(config.configurationError, startsWith('APP_ENV'));
      },
    );

    test(
      'rejects credentials, paths and query strings in public API origin',
      () {
        for (final origin in [
          'https://username:placeholder@api.example.com',
          'https://api.example.com/v1',
          'https://api.example.com?key=placeholder',
          'https://api.example.com#fragment',
          'https://api .example.com',
          'file:///tmp/api',
          '//api.example.com',
        ]) {
          final config = AppConfig.resolve(
            appEnv: 'production',
            apiOrigin: origin,
          );
          expect(config.dataSource, DataSource.unconfigured, reason: origin);
          expect(config.configurationError, isNot(contains('placeholder')));
        }
      },
    );

    test('retains origin for experience when debug catalogue is selected', () {
      final config = AppConfig.resolve(
        appEnv: 'development',
        apiOrigin: 'http://10.0.2.2:8080',
        previewCatalog: true,
      );
      expect(config.dataSource, DataSource.preview);
      expect(config.apiOrigin, Uri.parse('http://10.0.2.2:8080'));
    });

    test('permits explicit debug Studio preview without logging its token', () {
      final config = AppConfig.resolve(
        appEnv: 'development',
        apiOrigin: 'http://10.0.2.2:8080',
        previewToken: 'test-preview-placeholder',
      );
      expect(config.dataSource, DataSource.expressApi);
      expect(config.previewToken, 'test-preview-placeholder');
      expect(config.configurationError, isNull);
    });
  });
}
