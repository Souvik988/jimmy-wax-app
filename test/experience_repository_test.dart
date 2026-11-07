import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/data/experience.dart';
import 'package:jimmy_wax_app/core/data/experience_repository.dart';

Map<String, dynamic> bundleJson({int release = 3, bool enabled = true}) => {
  'schemaVersion': 1,
  'channel': 'app',
  'enabled': enabled,
  'release': {'number': release},
  'pages': {
    'home': {
      'blocks': [
        {
          'id': 'copy0001',
          'type': 'app.rich_text',
          'props': {'markdown': 'Published care story ₹299'},
        },
      ],
    },
  },
  'media': {},
  'content': {},
};

http.Response ok(Map<String, dynamic> body, {String etag = '"r3"'}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: {'etag': etag, 'content-type': 'application/json'},
    );

class MemoryExperienceCache implements ExperienceCache {
  final values = <String, String>{};
  int reads = 0;
  int writes = 0;
  int removes = 0;
  @override
  Future<String?> read(String key) async {
    reads++;
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    writes++;
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    removes++;
    values.remove(key);
  }
}

void main() {
  final origin = Uri.parse('https://api.example.com');

  test(
    'live fetch advertises all 13 capabilities and preserves UTF-8 copy',
    () async {
      late http.Request seen;
      final repo = ExperienceRepository(
        origin: origin,
        cache: MemoryExperienceCache(),
        appVersion: '1.2.0+15',
        platform: 'ios',
        client: MockClient((request) async {
          seen = request;
          return ok(bundleJson());
        }),
      );
      final bundle = await repo.fetch();
      expect(bundle?.releaseNumber, 3);
      expect(bundle?.home.single.text('markdown'), 'Published care story ₹299');
      expect(seen.url.path, '/v1/experience/app');
      expect(
        seen.headers['x-jw-client'],
        startsWith('app/1.2.0+15; platform=ios; caps='),
      );
      expect(ExperienceBundle.supportedBlocks, hasLength(13));
      for (final type in ExperienceBundle.supportedBlocks) {
        expect(seen.headers['x-jw-client'], contains(type));
      }
      expect(seen.headers.containsKey('if-none-match'), isFalse);
    },
  );

  test('refresh is throttled for 60 seconds, then uses ETag on 304', () async {
    var now = DateTime.utc(2026, 10, 10);
    final requests = <http.Request>[];
    final repo = ExperienceRepository(
      origin: origin,
      cache: MemoryExperienceCache(),
      now: () => now,
      client: MockClient((request) async {
        requests.add(request);
        return requests.length == 1 ? ok(bundleJson()) : http.Response('', 304);
      }),
    );
    final first = await repo.fetch();
    expect(await repo.fetch(), same(first));
    now = now.add(const Duration(seconds: 59));
    expect(await repo.fetch(), same(first));
    expect(requests, hasLength(1));
    now = now.add(const Duration(seconds: 1));
    expect(await repo.fetch(), same(first));
    expect(requests, hasLength(2));
    expect(requests.last.headers['if-none-match'], '"r3"');
  });

  test(
    'forced refresh bypasses TTL and concurrent calls share one request',
    () async {
      var calls = 0;
      final gate = Completer<http.Response>();
      final repo = ExperienceRepository(
        origin: origin,
        cache: MemoryExperienceCache(),
        client: MockClient((request) async {
          calls++;
          return gate.future;
        }),
      );
      final first = repo.fetch();
      final second = repo.fetch(force: true);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      gate.complete(ok(bundleJson()));
      expect(await first, same(await second));
      await repo.fetch(force: true);
      expect(calls, 2);
    },
  );

  test(
    'offline, HTTP and malformed responses retain the last good snapshot',
    () async {
      var calls = 0;
      final repo = ExperienceRepository(
        origin: origin,
        cache: MemoryExperienceCache(),
        client: MockClient((request) async {
          calls++;
          if (calls == 1) return http.Response('unavailable', 503);
          if (calls == 2) return ok(bundleJson(release: 4), etag: '"r4"');
          if (calls == 3) return http.Response('unavailable', 500);
          if (calls == 4) return http.Response('{not json', 200);
          if (calls == 5) return ok({...bundleJson(), 'schemaVersion': 99});
          throw http.ClientException('offline');
        }),
      );
      expect(await repo.fetch(), isNull);
      for (var i = 0; i < 5; i++) {
        expect((await repo.fetch(force: true))?.releaseNumber, 4);
      }
    },
  );

  test(
    'a new repository restores a disk snapshot before an offline request',
    () async {
      final cache = MemoryExperienceCache();
      final first = ExperienceRepository(
        origin: origin,
        cache: cache,
        client: MockClient(
          (_) async => ok(bundleJson(release: 7), etag: '"r7"'),
        ),
      );
      await first.fetch();
      first.close();
      late http.Request request;
      final cold = ExperienceRepository(
        origin: origin,
        cache: cache,
        client: MockClient((r) async {
          request = r;
          throw http.ClientException('offline');
        }),
      );
      expect((await cold.restore())?.releaseNumber, 7);
      expect(cold.lastGood?.releaseNumber, 7);
      expect((await cold.fetch())?.releaseNumber, 7);
      expect(request.headers['if-none-match'], '"r7"');
      expect(cache.reads, 2);
    },
  );

  test(
    'kill switch clears persisted content and stays built-in after cold start',
    () async {
      final cache = MemoryExperienceCache();
      var calls = 0;
      final repo = ExperienceRepository(
        origin: origin,
        cache: cache,
        client: MockClient(
          (_) async => calls++ == 0
              ? ok(bundleJson())
              : ok(bundleJson(enabled: false), etag: '"off"'),
        ),
      );
      expect(await repo.fetch(), isNotNull);
      expect(cache.values, isNotEmpty);
      expect(await repo.fetch(force: true), isNull);
      expect(repo.lastGood, isNull);
      expect(cache.values, isEmpty);
      final cold = ExperienceRepository(
        origin: origin,
        cache: cache,
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      expect(await cold.restore(), isNull);
      expect(await cold.fetch(), isNull);
    },
  );

  test('rollback to an older publication is allowed and persisted', () async {
    final cache = MemoryExperienceCache();
    var calls = 0;
    final repo = ExperienceRepository(
      origin: origin,
      cache: cache,
      client: MockClient(
        (_) async => ok(bundleJson(release: calls++ == 0 ? 12 : 2)),
      ),
    );
    expect((await repo.fetch())?.releaseNumber, 12);
    expect((await repo.fetch(force: true))?.releaseNumber, 2);
    expect((await repo.restore())?.releaseNumber, 2);
    final cold = ExperienceRepository(
      origin: origin,
      cache: cache,
      client: MockClient((_) async => http.Response('', 503)),
    );
    expect((await cold.restore())?.releaseNumber, 2);
  });

  test(
    'cache is isolated by API origin and corrupt entries never crash',
    () async {
      final cache = MemoryExperienceCache();
      final prod = ExperienceRepository(
        origin: origin,
        cache: cache,
        client: MockClient((_) async => ok(bundleJson())),
      );
      await prod.fetch();
      final other = ExperienceRepository(
        origin: Uri.parse('https://staging.example.com'),
        cache: cache,
        client: MockClient((_) async => http.Response('', 503)),
      );
      expect(other.cacheKey, isNot(prod.cacheKey));
      expect(await other.restore(), isNull);
      cache.values[other.cacheKey] = '{broken';
      final corrupt = ExperienceRepository(
        origin: other.origin,
        cache: cache,
        client: MockClient((_) async => http.Response('', 503)),
      );
      expect(await corrupt.restore(), isNull);
    },
  );

  test(
    'preview bypasses TTL, disk reads/writes and conditional headers',
    () async {
      final cache = MemoryExperienceCache();
      final requests = <http.Request>[];
      final repo = ExperienceRepository(
        origin: origin,
        cache: cache,
        previewToken: '<VALUE>',
        client: MockClient((request) async {
          requests.add(request);
          return requests.length == 1
              ? ok(bundleJson(release: 0))
              : http.Response('expired', 401);
        }),
      );
      expect(repo.isPreview, isTrue);
      expect(await repo.restore(), isNull);
      expect((await repo.fetch())?.releaseNumber, 0);
      expect(requests.first.url.path, '/v1/experience/app/preview');
      expect(requests.first.url.queryParameters['token'], '<VALUE>');
      expect(await repo.fetch(), isNull);
      expect(requests.last.headers.containsKey('if-none-match'), isFalse);
      expect(cache.reads, 0);
      expect(cache.writes, 0);
      expect(cache.values, isEmpty);
    },
  );

  test(
    'live endpoint strips inherited URL query and never sends a preview token',
    () async {
      late http.Request request;
      final repo = ExperienceRepository(
        origin: origin.replace(query: 'token=discarded'),
        cache: MemoryExperienceCache(),
        client: MockClient((r) async {
          request = r;
          return ok(bundleJson());
        }),
      );
      await repo.fetch();
      expect(request.url.query, isEmpty);
      expect(request.url.path, '/v1/experience/app');
    },
  );
}
