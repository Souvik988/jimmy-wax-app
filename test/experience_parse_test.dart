import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/experience.dart';

Map<String, dynamic> fixture() =>
    jsonDecode(
          File('test/fixtures/all_app_blocks_bundle.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

void main() {
  final origin = Uri.parse('https://api.example.com');

  test(
    'all 13 app blocks, native sections, content and chrome survive parsing',
    () {
      final bundle = ExperienceBundle.fromJson(fixture(), origin: origin)!;
      expect(bundle.home, hasLength(13));
      expect(
        bundle.home.map((b) => b.type).toSet(),
        ExperienceBundle.supportedBlocks.toSet(),
      );
      expect(bundle.pages.keys, containsAll(ExperienceBundle.pageKeys));
      expect(
        bundle.page('product')!.nativeSections!.map((section) => section.key),
        ['gallery', 'description', 'reviews', 'related'],
      );
      expect(
        bundle.page('product')!.showsNativeSection('description'),
        isFalse,
      );
      expect(bundle.page('product')!.showsNativeSection('pairings'), isTrue);
      expect(bundle.page('product')!.nativeSectionOrder, [
        'gallery',
        'reviews',
        'related',
      ]);
      expect(bundle.page('category')!.showsNativeSection('gallery'), isTrue);
      expect(
        bundle.home.singleWhere((b) => b.type == 'app.product_rail').productIds,
        ['twinkle-shine-leather-polish', 'polish-cloth-kit'],
      );
      expect(bundle.releaseNumber, 101);
      expect(bundle.releaseLabel, 'Local contract fixture');
      expect(bundle.faqGroups['care-help']!['items'], isNotEmpty);
      expect(bundle.careGuides['care-ritual']!['steps'], hasLength(3));
      expect(bundle.testimonials, hasLength(1));
      expect(bundle.announcements.single['text'], contains('3–5'));
      expect(bundle.navigation['bottomTabs'], hasLength(3));
      expect(
        (bundle.chrome['header'] as Map)['searchPlaceholder'],
        'Find your care ritual',
      );
      expect(
        bundle.brandSlot('category.browse_hero')?.ref,
        startsWith('assets/'),
      );
    },
  );

  test('malformed/unknown individual blocks do not discard good siblings', () {
    final json = fixture();
    final blocks = json['pages']['home']['blocks'] as List;
    blocks.insertAll(0, [
      {'id': 'unknown-1', 'type': 'app.future', 'props': {}},
      {
        'id': 'broken-1',
        'type': 'app.hero_carousel',
        'props': {'slides': 14},
      },
      {
        'id': 'broken-2',
        'type': 'app.product_rail',
        'props': {'title': 2},
      },
      {
        'id': 'space-bad',
        'type': 'app.spacer',
        'props': {'height': -999},
      },
      {'id': 'broken-3', 'type': 'app.rich_text', 'props': 'wrong'},
      null,
      7,
    ]);
    blocks.add(blocks[7]); // duplicate IDs do not create duplicate widget keys
    final bundle = ExperienceBundle.fromJson(json, origin: origin)!;
    expect(bundle.home, hasLength(13));
    expect(bundle.home.first.id, 'announce-01');
  });

  test('unsupported schema/channel and invalid page envelope fall back', () {
    expect(
      ExperienceBundle.fromJson({
        ...fixture(),
        'schemaVersion': 2,
      }, origin: origin),
      isNull,
    );
    expect(
      ExperienceBundle.fromJson({
        ...fixture(),
        'channel': 'web',
      }, origin: origin),
      isNull,
    );
    expect(
      ExperienceBundle.fromJson({
        ...fixture(),
        'enabled': false,
      }, origin: origin),
      isNull,
    );
    expect(
      ExperienceBundle.fromJson({
        ...fixture(),
        'pages': {
          'home': {'blocks': 'bad'},
        },
      }, origin: origin),
      isNull,
    );
  });

  test('media references honour focal point, alt, decorative and fit', () {
    final bundle = ExperienceBundle.fromJson(fixture(), origin: origin)!;
    final hero = bundle.mediaOf(
      bundle.home
          .singleWhere((b) => b.type == 'app.hero_carousel')
          .list('slides')
          .single['image'],
    )!;
    expect(hero.alignment, const Alignment(0.5, -0.5));
    expect(hero.alt, 'Leather care ritual');
    expect(hero.ref, startsWith('assets/'));
    final decorative = bundle.mediaOf({
      'mediaId': '00000000-0000-4000-8000-000000000001',
      'alt': '',
      'decorative': true,
      'fit': 'contain',
      'focal': {'x': -1, 'y': 2},
    })!;
    expect(decorative.decorative, isTrue);
    expect(decorative.alt, '');
    expect(decorative.fit, BoxFit.contain);
    expect(decorative.alignment, const Alignment(-1, 1));
    expect(bundle.mediaOf({'mediaId': 'missing'}), isNull);
  });

  test('unsafe asset paths and URLs never become a media source', () {
    final json = fixture();
    json['media'] = {
      'relative': {'kind': 'image', 'url': '/v1/media/x.jpg', 'alt': 'Care'},
      'unsafe': {'kind': 'image', 'url': 'javascript:alert(1)'},
      'file': {
        'kind': 'image',
        'url': 'file:///secret.png',
        'bundledKey': 'C:/secret.png',
      },
      'traversal': {'kind': 'image', 'bundledKey': 'assets/../secret.png'},
      'cleartext': {
        'kind': 'image',
        'url': 'http://other.example.com/image.jpg',
      },
      'bad': 5,
      'video': {
        'kind': 'video',
        'url': '/v1/media/x.mp4',
        'poster': '/v1/media/poster.jpg',
      },
    };
    final bundle = ExperienceBundle.fromJson(json, origin: origin)!;
    expect(bundle.media.keys, ['relative', 'video']);
    expect(
      bundle.media['relative']!.ref,
      'https://api.example.com/v1/media/x.jpg',
    );
    expect(
      bundle.media['video']!.poster,
      'https://api.example.com/v1/media/poster.jpg',
    );
  });

  test(
    'public media widths select an adequate variant while keeping bundled assets',
    () {
      const media = ExpMedia(
        ref: 'https://example.com/orig.jpg',
        alt: 'Care',
        variants: [
          ExpMediaVariant(width: 1080, url: 'https://example.com/1080.jpg'),
          ExpMediaVariant(width: 320, url: 'https://example.com/320.jpg'),
        ],
      );
      expect(media.imageRefForWidth(300), 'https://example.com/320.jpg');
      expect(media.imageRefForWidth(640), 'https://example.com/1080.jpg');
      expect(media.imageRefForWidth(4000), 'https://example.com/1080.jpg');
      const bundled = ExpMedia(
        ref: 'assets/hero.jpg',
        alt: 'Care',
        variants: [
          ExpMediaVariant(width: 320, url: 'https://example.com/320.jpg'),
        ],
      );
      expect(bundled.imageRefForWidth(320), 'assets/hero.jpg');
    },
  );

  test('all visibility rules combine and schedule ends exclusively', () {
    final block = ExpBlock(
      id: 'visible-1',
      type: 'app.rich_text',
      props: const {},
      rules: {
        'platforms': ['android'],
        'appBuild': {'min': 4, 'max': 10},
        'auth': 'signed_in',
        'storePaused': 'hide_when_paused',
        'schedule': {
          'startAt': '2026-10-10T10:00:00Z',
          'endAt': '2026-10-11T10:00:00Z',
        },
      },
    );
    final now = DateTime.utc(2026, 10, 10, 10);
    expect(
      block.isVisible(
        platform: 'android',
        appBuild: 4,
        signedIn: true,
        now: now,
      ),
      isTrue,
    );
    expect(
      block.isVisible(platform: 'ios', appBuild: 4, signedIn: true, now: now),
      isFalse,
    );
    expect(
      block.isVisible(
        platform: 'android',
        appBuild: 3,
        signedIn: true,
        now: now,
      ),
      isFalse,
    );
    expect(
      block.isVisible(
        platform: 'android',
        appBuild: 11,
        signedIn: true,
        now: now,
      ),
      isFalse,
    );
    expect(
      block.isVisible(
        platform: 'android',
        appBuild: 4,
        signedIn: false,
        now: now,
      ),
      isFalse,
    );
    expect(
      block.isVisible(
        platform: 'android',
        appBuild: 4,
        signedIn: true,
        storePaused: true,
        now: now,
      ),
      isFalse,
    );
    expect(
      block.isVisible(
        platform: 'android',
        appBuild: 4,
        signedIn: true,
        now: now.subtract(const Duration(seconds: 1)),
      ),
      isFalse,
    );
    expect(
      block.isVisible(
        platform: 'android',
        appBuild: 4,
        signedIn: true,
        now: now.add(const Duration(days: 1)),
      ),
      isFalse,
    );
  });

  test(
    'typed actions accept real destinations and refuse unsafe external URLs',
    () {
      expect(
        ExpAction.fromJson({
          'type': 'product',
          'productId': 'care-kit',
        })?.target,
        'care-kit',
      );
      expect(
        ExpAction.fromJson({'type': 'collection', 'slug': 'best-care'})?.type,
        'collection',
      );
      expect(
        ExpAction.fromJson({'type': 'screen', 'screen': 'addresses'})?.target,
        'addresses',
      );
      expect(
        ExpAction.fromJson({
          'type': 'url',
          'url': 'https://example.com/care',
        })?.type,
        'url',
      );
      for (final url in [
        'http://example.com',
        'javascript:alert(1)',
        'https://user:password@example.com',
        '/care',
      ]) {
        expect(ExpAction.fromJson({'type': 'url', 'url': url}), isNull);
      }
      expect(
        ExpAction.fromJson({'type': 'screen', 'screen': 'unshipped'}),
        isNull,
      );
      expect(ExpAction.fromJson({'type': 'unknown'}), isNull);
    },
  );

  test('unexpected values are safe through block accessor APIs', () {
    const block = ExpBlock(
      id: 'bad-props',
      type: 'app.rich_text',
      props: {'text': 4, 'items': 'bad', 'object': [], 'action': 'bad'},
    );
    expect(block.text('text'), isNull);
    expect(block.list('items'), isEmpty);
    expect(block.map('object'), isEmpty);
    expect(block.action('action'), isNull);
  });
}
