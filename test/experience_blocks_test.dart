import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/experience.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/experience/experience_blocks.dart';
import 'package:jimmy_wax_app/features/experience/experience_media.dart';

Map<String, dynamic> fixture() =>
    jsonDecode(File('test/fixtures/all_app_blocks.json').readAsStringSync())
        as Map<String, dynamic>;
ExperienceBundle parse(Map<String, dynamic> value) => ExperienceBundle.fromJson(
  value,
  origin: Uri.parse('http://localhost:8080'),
)!;

Widget host(
  ExperienceBundle bundle,
  List<ExpBlock> blocks,
  double scale,
  ValueNotifier<List<Product>> cart,
  void Function(Map<String, dynamic>) action,
) => MaterialApp(
  theme: AppTheme.dark,
  home: MediaQuery(
    data: MediaQueryData(
      textScaler: TextScaler.linear(scale),
      disableAnimations: true,
    ),
    child: Scaffold(
      body: SingleChildScrollView(
        child: ExperienceBlocks(
          bundle: bundle,
          blocks: blocks,
          catalog: sampleProducts,
          cart: cart,
          onAction: action,
          onAdd: (product) => cart.value = [...cart.value, product],
        ),
      ),
    ),
  ),
);

void main() {
  for (final size in [const Size(360, 800), const Size(411, 914)]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
        'all 13 native blocks at ${size.width} x ${size.height}, text $scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final bundle = parse(fixture());
          final cart = ValueNotifier<List<Product>>([]);
          addTearDown(cart.dispose);
          expect(
            bundle.home.map((block) => block.type).toSet(),
            ExperienceBundle.supportedBlocks.toSet(),
          );
          for (final block in bundle.home) {
            await tester.pumpWidget(host(bundle, [block], scale, cart, (_) {}));
            await tester.pump(const Duration(milliseconds: 400));
            expect(
              tester.takeException(),
              isNull,
              reason: '${block.type} at text scale $scale',
            );
            expect(
              find.byKey(ValueKey('experience-block-${block.id}')),
              findsOneWidget,
            );
          }
        },
      );
    }
  }

  testWidgets('long published copy remains native and scrollable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final raw = fixture();
    final blocks = (raw['pages']['home']['blocks'] as List)
        .cast<Map<String, dynamic>>();
    final long = List.filled(15, 'Thoughtful care for every step.').join(' ');
    for (final block in blocks) {
      final props = block['props'] as Map<String, dynamic>;
      if (props.containsKey('title')) props['title'] = long;
      if (props.containsKey('text')) props['text'] = long;
      if (props.containsKey('markdown')) props['markdown'] = '# $long\n$long';
      for (final key in ['items', 'cards', 'slides']) {
        for (final item in (props[key] as List? ?? []).whereType<Map>()) {
          for (final text in ['headline', 'subhead', 'label']) {
            if (item.containsKey(text)) item[text] = long;
          }
        }
      }
    }
    raw['content']['testimonials']['review-first']['quote'] = long;
    raw['content']['careGuides']['care-ritual']['intro'] = long;
    raw['content']['faqGroups']['shoe-care']['items'][0]['q'] = long;
    final bundle = parse(raw);
    final cart = ValueNotifier<List<Product>>([]);
    addTearDown(cart.dispose);
    for (final block in bundle.home) {
      await tester.pumpWidget(host(bundle, [block], 1.3, cart, (_) {}));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.takeException(),
        isNull,
        reason: 'Long text in ${block.type}',
      );
    }
  });

  testWidgets('published order, hidden rules, and unknown types', (
    tester,
  ) async {
    final bundle = parse(fixture());
    final cart = ValueNotifier<List<Product>>([]);
    addTearDown(cart.dispose);
    final blocks = [
      const ExpBlock(
        id: 'first',
        type: 'app.rich_text',
        props: {'markdown': 'First published copy'},
      ),
      const ExpBlock(id: 'unknown', type: 'app.future', props: {}),
      const ExpBlock(
        id: 'hidden',
        type: 'app.rich_text',
        visible: false,
        props: {'markdown': 'Hidden copy'},
      ),
      const ExpBlock(
        id: 'member',
        type: 'app.rich_text',
        rules: {'auth': 'signed_in'},
        props: {'markdown': 'Member copy'},
      ),
      const ExpBlock(
        id: 'last',
        type: 'app.rich_text',
        props: {'markdown': 'Last published copy'},
      ),
    ];
    await tester.pumpWidget(host(bundle, blocks, 1, cart, (_) {}));
    expect(find.text('Hidden copy'), findsNothing);
    expect(find.text('Member copy'), findsNothing);
    expect(
      find.byKey(const ValueKey('experience-block-unknown')),
      findsNothing,
    );
    expect(
      tester.getTopLeft(find.text('First published copy')).dy,
      lessThan(tester.getTopLeft(find.text('Last published copy')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('curated copy is not shown as verified reviews', (tester) async {
    final bundle = parse(fixture());
    final cart = ValueNotifier<List<Product>>([]);
    addTearDown(cart.dispose);
    const block = ExpBlock(
      id: 'verified',
      type: 'app.testimonials',
      props: {
        'mode': 'verified_reviews',
        'testimonialIds': ['review-first'],
      },
    );
    await tester.pumpWidget(host(bundle, [block], 1, cart, (_) {}));
    expect(find.text('Fixture customer'), findsNothing);
  });

  testWidgets('announcement dismiss and action preserve semantics', (
    tester,
  ) async {
    final bundle = parse(fixture());
    final cart = ValueNotifier<List<Product>>([]);
    addTearDown(cart.dispose);
    final actions = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      host(
        bundle,
        [
          bundle.home.firstWhere(
            (block) => block.type == 'app.announcement_bar',
          ),
        ],
        1,
        cart,
        actions.add,
      ),
    );
    await tester.tap(find.text('A published studio announcement'));
    expect(actions.single['screen'], 'categories');
    await tester.tap(find.byTooltip('Dismiss announcement'));
    await tester.pump();
    expect(find.text('A published studio announcement'), findsNothing);
  });

  testWidgets('unsafe links and missing media are inert and safe', (
    tester,
  ) async {
    final actions = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              ExperienceRichText(
                markdown:
                    '[Unsafe](javascript:alert) and [Safe](https://example.com)',
                onAction: actions.add,
              ),
              const SizedBox(
                width: 100,
                height: 100,
                child: ExperienceMedia(
                  media: ExpMedia(
                    ref: '../../secret',
                    alt: 'Unavailable media',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('background, full width, divider and anchor style are safe', (
    tester,
  ) async {
    final bundle = parse(fixture());
    final cart = ValueNotifier<List<Product>>([]);
    addTearDown(cart.dispose);
    final anchor = GlobalKey();
    const block = ExpBlock(
      id: 'style',
      type: 'app.rich_text',
      props: {'markdown': 'Native copy on a light operator surface'},
      style: {
        'background': {'hex': '#FFF6E8'},
        'padding': 'xl',
        'width': 'full',
        'radius': 'large',
        'divider': true,
        'align': 'center',
        'anchorId': 'care-section',
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExperienceBlocks(
              bundle: bundle,
              blocks: const [block],
              cart: cart,
              onAction: (_) {},
              anchorKeyBuilder: (_) => anchor,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(anchor.currentContext, isNotNull);
    expect(find.byType(Divider), findsOneWidget);
    expect(tester.takeException(), isNull);
    final styled = tester.widget<Text>(
      find.text('Native copy on a light operator surface'),
    );
    expect(styled.textSpan?.style?.color?.computeLuminance(), lessThan(.3));
  });
}
