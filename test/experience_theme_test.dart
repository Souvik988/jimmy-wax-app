import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/theme/experience_theme.dart';
import 'package:jimmy_wax_app/core/theme/app_backdrop.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/ui/product_tile.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';

void main() {
  for (final width in [360.0, 411.0]) {
    for (final textScale in [1.0, 1.3, 2.0]) {
      testWidgets('native token card at $width / $textScale has no overflow', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 914));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final cart = ValueNotifier<List<Product>>([]);
        addTearDown(cart.dispose);
        final tokens = {
          'color': {
            'roles': {
              'bg.base': '#302016',
              'bg.deep': '#120C08',
              'bg.raised': '#3A2112',
              'text.primary': '#FFF9F1',
              'text.secondary': '#D6C4AE',
              'accent.primary': '#E2B54E',
            },
          },
          'radius': {'card': 18, 'control': 12},
          'motion': {'intensity': 'calm'},
          'type': {
            'scale': {
              'h3': {'size': 24, 'weight': 600, 'lineHeight': 1.2},
              'small': {'size': 14, 'lineHeight': 1.4},
              'label': {'size': 15, 'lineHeight': 1.2},
            },
          },
          'surfaces': {
            'backdrop': {'kind': 'solid', 'tint': '#302016', 'tintOpacity': .4},
          },
        };
        await tester.pumpWidget(
          MaterialApp(
            theme: applyExperienceTheme(AppTheme.dark, tokens),
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 914),
                textScaler: TextScaler.linear(textScale),
                disableAnimations: true,
              ),
              child: AppBackdropHost(
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        Builder(
                          builder: (context) {
                            final cardWidth = (width - 44) / 2;
                            return SizedBox(
                              width: cardWidth,
                              height: ProductTile.extentFor(context, cardWidth),
                              child: ProductTile(
                                product: sampleProducts.first,
                                cart: cart,
                                onOpen: () {},
                                onAdd: () =>
                                    cart.value = [sampleProducts.first],
                              ),
                            );
                          },
                        ),
                        GoldButton(
                          label: 'Continue shopping',
                          onTap: () {},
                          shine: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Add to cart'), findsOneWidget);
        await tester.tap(find.text('Add to cart'));
        await tester.pump();
        expect(cart.value, hasLength(1));
        expect(tester.takeException(), isNull);
        expect(
          find.byType(ColorFiltered),
          findsNothing,
          reason: 'Published canvas must not retain the blue-only color filter',
        );
      });
    }
  }
  test('no published tokens preserves the exact built-in theme', () {
    final base = AppTheme.dark;
    expect(identical(applyExperienceTheme(base, const {}), base), isTrue);
  });

  test('CSS trailing alpha is parsed as Flutter ARGB', () {
    expect(parseExperienceColor('#000000CC'), const Color(0xCC000000));
    expect(parseExperienceColor('#F4E9D547'), const Color(0x47F4E9D5));
    expect(parseExperienceColor('#062E73'), const Color(0xFF062E73));
    expect(parseExperienceColor('url(https://example.com)'), isNull);
    expect(parseExperienceColor('#zzzzzz'), isNull);
  });

  test('partial tokens preserve absent colors, type fields and radii', () {
    final base = AppTheme.dark;
    final theme = applyExperienceTheme(base, {
      'radius': {'card': 28},
      'type': {
        'scale': {
          'body': {'weight': 600},
        },
      },
    });
    expect(theme.colorScheme, base.colorScheme);
    expect(
      theme.textTheme.bodyLarge!.fontSize,
      base.textTheme.bodyLarge!.fontSize,
    );
    expect(theme.textTheme.bodyLarge!.fontWeight, FontWeight.w600);
    final extension = theme.extension<ExperienceThemeTokens>()!;
    expect(extension.radius('card', fallback: 24), 28);
    expect(extension.radius('hero', fallback: 24), 24);
    expect(
      extension.duration('slow', fallback: const Duration(seconds: 3)),
      const Duration(seconds: 3),
    );
  });

  test(
    'unreadable foregrounds are lifted to AA without changing backgrounds',
    () {
      final theme = applyExperienceTheme(AppTheme.dark, {
        'color': {
          'roles': {
            'bg.base': '#FFFFFF',
            'bg.raised': '#FFFFFF',
            'text.primary': '#FFFFFF',
            'text.secondary': '#F0F0F0',
            'accent.primary': '#EEEEEE',
            'text.onAccent': '#FFFFFF',
          },
        },
      });
      expect(theme.colorScheme.surface, Colors.white);
      expect(theme.colorScheme.primary, const Color(0xFFEEEEEE));
      expect(
        experienceContrastRatio(theme.colorScheme.onSurface, Colors.white),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        experienceContrastRatio(
          theme.colorScheme.onPrimary,
          theme.colorScheme.primary,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        experienceContrastRatio(
          theme.textTheme.bodyLarge!.color!,
          Colors.white,
        ),
        greaterThanOrEqualTo(4.5),
      );
    },
  );

  test('published em tracking follows font size and family fallbacks', () {
    final tokens = ExperienceThemeTokens.fromJson({
      'type': {
        'scale': {
          'h1': {
            'size': 40,
            'tracking': -.025,
            'weight': 600,
            'lineHeight': 1.1,
          },
        },
        'families': {
          'display': {'family': 'JimmyEditorial', 'fallback': 'Georgia, serif'},
        },
      },
    });
    final style = tokens.textStyle('h1', const TextStyle(fontSize: 26));
    expect(style.fontSize, 40);
    expect(style.letterSpacing, -1);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontFamilyFallback, contains('JimmyEditorial'));
  });

  test('malformed token branches and non-finite values are ignored', () {
    final tokens = ExperienceThemeTokens.fromJson({
      'color': {
        'roles': {'text.primary': null},
      },
      'type': false,
      'radius': {'card': double.nan},
      'motion': {
        'durations': {'slow': double.infinity},
        'easings': {
          'standard': [0, 1],
        },
      },
    });
    expect(tokens.roles, isEmpty);
    expect(tokens.radii, isEmpty);
    expect(tokens.durations, isEmpty);
    expect(tokens.easings, isEmpty);
  });
}
