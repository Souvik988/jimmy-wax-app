import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../ui/loading_skeleton.dart';

/// Resolved public media. Only bundled Flutter assets or safe HTTP(S) media
/// URLs are accepted; a document can never name a file on the host filesystem.
class ExpMedia {
  const ExpMedia({
    required this.ref,
    required this.alt,
    this.kind = 'image',
    this.poster,
    this.alignment = Alignment.center,
    this.fit = BoxFit.cover,
    this.decorative = false,
    this.variants = const [],
  });

  final String ref;
  final String alt;
  final String kind;
  final String? poster;
  final Alignment alignment;
  final BoxFit fit;
  final bool decorative;
  final List<ExpMediaVariant> variants;

  /// Picks a bounded network variant, without replacing a bundled asset.
  String imageRefForWidth(double physicalWidth) {
    if (ref.startsWith('assets/') || variants.isEmpty) return ref;
    final sorted = [...variants]..sort((a, b) => a.width.compareTo(b.width));
    for (final variant in sorted) {
      if (variant.width >= physicalWidth) return variant.url;
    }
    return sorted.last.url;
  }
}

class ExpMediaVariant {
  const ExpMediaVariant({required this.width, required this.url});
  final int width;
  final String url;
}

/// An allow-listed Studio action. Unknown or malformed actions are inert.
class ExpAction {
  const ExpAction({required this.type, this.target, this.newTab = false});
  final String type;
  final String? target;
  final bool newTab;

  static const screens = {
    'home',
    'categories',
    'cart',
    'orders',
    'profile',
    'wishlist',
    'search',
    'addresses',
    'care_guide',
    'help',
    'about',
  };

  static ExpAction? fromJson(Object? raw) {
    final value = _map(raw);
    final type = value['type'];
    if (type == 'none') return const ExpAction(type: 'none');
    final key = switch (type) {
      'product' => 'productId',
      'category' => 'categoryId',
      'collection' => 'slug',
      'page' => 'pageKey',
      'screen' => 'screen',
      'route' => 'path',
      'anchor' => 'id',
      'url' => 'url',
      'tel' || 'mailto' || 'whatsapp' => 'value',
      _ => null,
    };
    if (key == null) return null;
    final target = _text(value[key]);
    if (target == null || target.length > 500) return null;
    if (type == 'screen' && !screens.contains(target)) return null;
    if (type == 'route' &&
        !{'/', '/shop', '/ritual', '/story'}.contains(target)) {
      return null;
    }
    if (type == 'url') {
      final uri = Uri.tryParse(target);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        return null;
      }
    }
    if (type == 'tel' && !RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(target)) {
      return null;
    }
    if (type == 'mailto' &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(target)) {
      return null;
    }
    if (type == 'whatsapp' && !RegExp(r'^\+?[0-9]{8,15}$').hasMatch(target)) {
      return null;
    }
    return ExpAction(
      type: type as String,
      target: target,
      newTab: value['newTab'] == true,
    );
  }
}

/// A supported block with safe property access and its visibility envelope.
class ExpBlock {
  const ExpBlock({
    required this.id,
    required this.type,
    required this.props,
    this.productIds = const [],
    this.contentIds = const [],
    this.visible = true,
    this.rules = const {},
    this.style = const {},
    this.resolved = const {},
    this.requires = const {},
  });
  final String id;
  final String type;
  final Map<String, dynamic> props;
  final List<String> productIds;
  final List<String> contentIds;
  final bool visible;
  final Map<String, dynamic> rules;
  final Map<String, dynamic> style;
  final Map<String, dynamic> resolved;
  final Map<String, dynamic> requires;

  List<Map<String, dynamic>> list(String key) => _maps(props[key]);
  String? text(String key) => _text(props[key]);
  Map<String, dynamic> map(String key) => _map(props[key]);
  ExpAction? action(String key) => ExpAction.fromJson(props[key]);

  bool isVisible({
    required String platform,
    int appBuild = 1,
    bool signedIn = false,
    bool storePaused = false,
    DateTime? now,
  }) {
    if (!visible) return false;
    final platforms = rules['platforms'];
    if (platforms is List && !_strings(platforms).contains(platform)) {
      return false;
    }
    final build = _map(rules['appBuild']);
    final minBuild = _int(build['min']) ?? _int(requires['minAppBuild']);
    final maxBuild = _int(build['max']);
    if ((minBuild != null && appBuild < minBuild) ||
        (maxBuild != null && appBuild > maxBuild)) {
      return false;
    }
    final auth = rules['auth'];
    if ((auth == 'signed_in' && !signedIn) ||
        (auth == 'signed_out' && signedIn)) {
      return false;
    }
    final pause = rules['storePaused'];
    if ((pause == 'only_when_paused' && !storePaused) ||
        (pause == 'hide_when_paused' && storePaused)) {
      return false;
    }
    final schedule = _map(rules['schedule']);
    final instant = now ?? DateTime.now();
    for (final key in ['startAt', 'endAt']) {
      if (!schedule.containsKey(key)) continue;
      final date = DateTime.tryParse('${schedule[key]}');
      if (date == null ||
          (key == 'startAt' && instant.isBefore(date)) ||
          (key == 'endAt' && !instant.isBefore(date))) {
        return false;
      }
    }
    return true;
  }
}

class ExpNativeSection {
  const ExpNativeSection({required this.key, required this.visible});
  final String key;
  final bool visible;
}

class ExpPage {
  const ExpPage({
    required this.blocks,
    this.nativeSections,
    this.seo = const {},
  });
  final List<ExpBlock> blocks;

  /// Studio sends {key, visible} records. Unspecified native sections retain
  /// today's visibility; only an explicit false hides native commerce content.
  final List<ExpNativeSection>? nativeSections;
  final Map<String, dynamic> seo;

  bool showsNativeSection(String key) {
    for (final section in nativeSections ?? const <ExpNativeSection>[]) {
      if (section.key == key) return section.visible;
    }
    return true;
  }

  List<String> get nativeSectionOrder => [
    for (final section in nativeSections ?? const <ExpNativeSection>[])
      if (section.visible) section.key,
  ];
}

/// Immutable public snapshot. Missing fields retain the app's built-in values;
/// malformed individual blocks/media/content are skipped independently.
class ExperienceBundle {
  const ExperienceBundle({
    required this.releaseNumber,
    required this.home,
    required this.media,
    required this.testimonials,
    required this.careGuides,
    required this.announcements,
    this.releaseLabel,
    this.publishedAt,
    this.generatedAt,
    this.pages = const {},
    this.tokens = const {},
    this.navigation = const {},
    this.chrome = const {},
    this.faqGroups = const {},
    this.content = const {},
  });
  final int releaseNumber;
  final String? releaseLabel;
  final DateTime? publishedAt;
  final DateTime? generatedAt;
  final List<ExpBlock> home;
  final Map<String, ExpPage> pages;
  final Map<String, ExpMedia> media;
  final Map<String, dynamic> tokens;
  final Map<String, dynamic> navigation;
  final Map<String, dynamic> chrome;
  final Map<String, Map<String, dynamic>> testimonials;
  final Map<String, Map<String, dynamic>> careGuides;
  final Map<String, Map<String, dynamic>> faqGroups;
  final List<Map<String, dynamic>> announcements;
  final Map<String, dynamic> content;

  static const schemaVersion = 1;
  static const pageKeys = {'home', 'category', 'product', 'cart'};
  static const nativeSectionKeys = {
    'gallery',
    'description',
    'key_benefits',
    'suitable_surfaces',
    'box_contents',
    'info_card',
    'delivery_estimate',
    'reviews',
    'related',
    'pairings',
  };
  static const supportedBlocks = [
    'app.hero_carousel',
    'app.category_shortcuts',
    'app.product_rail',
    'app.benefits_row',
    'app.testimonials',
    'app.care_ritual',
    'app.promo_cards',
    'app.announcement_bar',
    'app.banner',
    'app.rich_text',
    'app.faq',
    'app.trust_strip',
    'app.spacer',
  ];

  ExpPage? page(String key) => pages[key];

  ExpMedia? mediaOf(Object? ref) {
    final value = ref is String ? {'mediaId': ref} : _map(ref);
    final id = value['mediaId'];
    final asset = id is String ? media[id] : null;
    if (asset == null) return null;
    final focal = _map(value['focal']);
    final x = _number(focal['x']);
    final y = _number(focal['y']);
    return ExpMedia(
      ref: asset.ref,
      alt: value['alt'] is String ? value['alt'] as String : asset.alt,
      kind: asset.kind,
      poster: asset.poster,
      decorative: value['decorative'] is bool
          ? value['decorative'] as bool
          : asset.decorative,
      alignment: x != null && y != null
          ? Alignment(x.clamp(0, 1) * 2 - 1, y.clamp(0, 1) * 2 - 1)
          : asset.alignment,
      fit: value['fit'] == 'contain'
          ? BoxFit.contain
          : value['fit'] == 'cover'
          ? BoxFit.cover
          : asset.fit,
      variants: asset.variants,
    );
  }

  ExpMedia? brandSlot(String key) => mediaOf(_map(chrome['slots'])[key]);

  static ExperienceBundle? fromJson(
    Map<String, dynamic> json, {
    required Uri origin,
  }) {
    if (json['enabled'] != true ||
        json['schemaVersion'] != schemaVersion ||
        json['channel'] != 'app') {
      return null;
    }
    final rawPages = _map(json['pages']);
    if (rawPages['home'] is! Map || _map(rawPages['home'])['blocks'] is! List) {
      return null;
    }
    final pages = <String, ExpPage>{};
    for (final key in pageKeys) {
      final raw = _map(rawPages[key]);
      if (raw['blocks'] is! List) continue;
      final blocks = <ExpBlock>[];
      final ids = <String>{};
      for (final item in (raw['blocks'] as List).take(30)) {
        final block = _parseBlock(item);
        if (block != null && ids.add(block.id)) blocks.add(block);
      }
      pages[key] = ExpPage(
        blocks: List.unmodifiable(blocks),
        nativeSections: raw['nativeSections'] is List
            ? List.unmodifiable([
                for (final section in _maps(raw['nativeSections']))
                  if (nativeSectionKeys.contains(section['key']) &&
                      section['visible'] is bool)
                    ExpNativeSection(
                      key: section['key'] as String,
                      visible: section['visible'] as bool,
                    ),
              ])
            : null,
        seo: _map(raw['seo']),
      );
    }
    final media = <String, ExpMedia>{};
    for (final entry in _map(json['media']).entries) {
      final value = _map(entry.value);
      final kind = value['kind'];
      if (kind != 'image' && kind != 'video') continue;
      final bundled = _text(value['bundledKey']);
      final bundledSafe =
          bundled != null &&
          bundled.startsWith('assets/') &&
          !bundled.contains('..') &&
          !bundled.contains('\\');
      final ref = bundledSafe ? bundled : _mediaUrl(value['url'], origin);
      if (ref == null) continue;
      final variants = <ExpMediaVariant>[];
      for (final variant in _maps(value['variants'])) {
        final url = _mediaUrl(variant['url'], origin);
        final width = _int(variant['width']);
        if (url != null && width != null && width > 0 && width <= 8192) {
          variants.add(ExpMediaVariant(width: width, url: url));
        }
      }
      media[entry.key] = ExpMedia(
        ref: ref,
        alt: _text(value['alt']) ?? '',
        kind: kind as String,
        poster: _mediaUrl(value['poster'], origin),
        decorative: value['decorative'] == true,
        variants: List.unmodifiable(variants),
      );
    }
    final content = _map(json['content']);
    final release = _map(json['release']);
    return ExperienceBundle(
      releaseNumber: _int(release['number']) ?? 0,
      releaseLabel: _text(release['label']),
      publishedAt: DateTime.tryParse('${release['publishedAt']}'),
      generatedAt: DateTime.tryParse('${json['generatedAt']}'),
      pages: Map.unmodifiable(pages),
      home: pages['home']!.blocks,
      media: Map.unmodifiable(media),
      tokens: _map(json['tokens']),
      navigation: _map(json['navigation']),
      chrome: _map(json['chrome']),
      testimonials: _contentById(content['testimonials']),
      careGuides: _contentById(content['careGuides']),
      faqGroups: _contentById(content['faqGroups']),
      announcements: _maps(content['announcements']),
      content: content,
    );
  }
}

ExpBlock? _parseBlock(Object? raw) {
  final value = _map(raw);
  final id = _text(value['id']);
  final type = _text(value['type']);
  if (id == null ||
      type == null ||
      !ExperienceBundle.supportedBlocks.contains(type) ||
      value['props'] is! Map) {
    return null;
  }
  final props = _map(value['props']);
  // Essential shape guards isolate a bad block without discarding its siblings.
  final valid = switch (type) {
    'app.hero_carousel' => props['slides'] is List,
    'app.category_shortcuts' ||
    'app.benefits_row' ||
    'app.trust_strip' => props['items'] is List,
    'app.product_rail' =>
      _text(props['title']) != null && props['source'] is Map,
    'app.testimonials' => {
      'verified_reviews',
      'curated',
    }.contains(props['mode']),
    'app.care_ritual' => _text(props['guideId']) != null,
    'app.promo_cards' => props['cards'] is List,
    'app.announcement_bar' => _text(props['text']) != null,
    'app.banner' => props['image'] is Map,
    'app.rich_text' => _text(props['markdown']) != null,
    'app.faq' => _text(props['groupId']) != null,
    'app.spacer' =>
      _int(props['height']) != null &&
          _int(props['height'])! >= 8 &&
          _int(props['height'])! <= 64,
    _ => false,
  };
  if (!valid) return null;
  final resolved = _map(value['resolved']);
  return ExpBlock(
    id: id,
    type: type,
    props: props,
    productIds: _strings(resolved['productIds']),
    contentIds: _strings(resolved['contentIds']),
    visible: value['visible'] != false,
    rules: _map(value['rules']),
    style: _map(value['style']),
    resolved: resolved,
    requires: _map(value['requires']),
  );
}

Map<String, dynamic> _map(Object? raw) => raw is Map
    ? Map.unmodifiable({
        for (final entry in raw.entries)
          if (entry.key is String) entry.key as String: entry.value,
      })
    : const {};
String? _text(Object? raw) =>
    raw is String && raw.trim().isNotEmpty ? raw : null;
int? _int(Object? raw) => raw is int ? raw : null;
double? _number(Object? raw) =>
    raw is num && raw.isFinite ? raw.toDouble() : null;
List<String> _strings(Object? raw) => raw is List
    ? List.unmodifiable(raw.whereType<String>().where((s) => s.isNotEmpty))
    : const [];
List<Map<String, dynamic>> _maps(Object? raw) =>
    raw is List ? List.unmodifiable(raw.whereType<Map>().map(_map)) : const [];
Map<String, Map<String, dynamic>> _contentById(Object? raw) {
  if (raw is List) {
    return Map.unmodifiable({
      for (final item in _maps(raw))
        if (item['id'] is String) item['id'] as String: item,
    });
  }
  return Map.unmodifiable({
    for (final entry in _map(raw).entries)
      if (entry.value is Map) entry.key: _map(entry.value),
  });
}

String? _mediaUrl(Object? raw, Uri origin) {
  final text = _text(raw);
  if (text == null) return null;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final resolved = origin.resolveUri(uri);
  final local = {'localhost', '127.0.0.1', '10.0.2.2', '::1'};
  if (resolved.host.isEmpty ||
      resolved.userInfo.isNotEmpty ||
      (resolved.scheme != 'https' &&
          !(resolved.scheme == 'http' &&
              origin.scheme == 'http' &&
              local.contains(origin.host) &&
              local.contains(resolved.host)))) {
    return null;
  }
  return resolved.toString();
}

/// Network media uses bounded disk/decoded caches with stable loading/error
/// surfaces. Bundled assets work immediately offline on the first launch.
Widget experienceImage(
  String ref, {
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
  double? width,
  double? height,
  int? cacheWidth,
  String? semanticLabel,
  bool excludeFromSemantics = false,
  Key? key,
}) {
  Widget placeholder() =>
      SkeletonSurface(width: width, height: height, radius: 0);
  Widget unavailable() => SizedBox(
    width: width,
    height: height,
    child: const ColoredBox(color: AppColors.surface),
  );
  if (ref.startsWith('https://') || ref.startsWith('http://')) {
    return CachedNetworkImage(
      imageUrl: ref,
      key: key,
      width: width,
      height: height,
      memCacheWidth: cacheWidth,
      maxWidthDiskCache: cacheWidth,
      imageBuilder: (_, provider) => Image(
        image: provider,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        semanticLabel: semanticLabel,
        excludeFromSemantics: excludeFromSemantics,
      ),
      placeholder: (_, _) => placeholder(),
      errorWidget: (_, _, _) => unavailable(),
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
    );
  }
  if (!ref.startsWith('assets/') || ref.contains('..')) return unavailable();
  return Image.asset(
    ref,
    key: key,
    fit: fit,
    alignment: alignment,
    width: width,
    height: height,
    cacheWidth: cacheWidth,
    semanticLabel: semanticLabel,
    excludeFromSemantics: excludeFromSemantics,
    frameBuilder: (_, child, frame, synchronous) =>
        synchronous || frame != null ? child : placeholder(),
    errorBuilder: (_, _, _) => unavailable(),
  );
}
