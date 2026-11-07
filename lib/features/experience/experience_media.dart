import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/data/experience.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/ui/loading_skeleton.dart';

/// Studio media is data, never an arbitrary filesystem path. Bundled keys must
/// name an asset in this build's manifest; remote images use a disk-backed cache.
class ExperienceMedia extends StatelessWidget {
  const ExperienceMedia({
    super.key,
    required this.media,
    this.fallbackAsset,
    this.width,
    this.height,
    this.fit,
    this.decorative,
    this.placeholder,
  });

  final ExpMedia? media;
  final String? fallbackAsset;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final bool? decorative;
  final Widget? placeholder;

  static Future<Set<String>>? _assets;
  static Future<Set<String>> get _shippedAssets =>
      _assets ??= AssetManifest.loadFromAssetBundle(
        rootBundle,
      ).then((manifest) => manifest.listAssets().toSet());

  @override
  Widget build(BuildContext context) {
    final item = media;
    final imageWidth = (width != null && width!.isFinite)
        ? width! * MediaQuery.devicePixelRatioOf(context)
        : MediaQuery.sizeOf(context).width *
              MediaQuery.devicePixelRatioOf(context);
    final ref = item?.kind == 'video'
        ? item?.poster
        : item?.imageRefForWidth(imageWidth);
    final isDecorative = decorative ?? item?.decorative ?? false;
    final alignment = item?.alignment ?? Alignment.center;
    final selectedFit = fit ?? item?.fit ?? BoxFit.cover;
    final placeholder =
        this.placeholder ??
        ColoredBox(
          color: ProductCardStyle.espresso,
          child: Center(
            child: Icon(
              Icons.auto_awesome_outlined,
              color: ProductCardStyle.rimGold.withValues(alpha: .45),
              size: 24,
            ),
          ),
        );
    Widget bundled(String? path) {
      if (path == null || !path.startsWith('assets/')) return placeholder;
      return FutureBuilder<Set<String>>(
        future: _shippedAssets,
        builder: (context, assets) {
          if (assets.connectionState != ConnectionState.done) {
            return SkeletonSurface(width: width, height: height, radius: 0);
          }
          if (assets.data?.contains(path) != true) return placeholder;
          return Image.asset(
            path,
            fit: selectedFit,
            alignment: alignment,
            width: width,
            height: height,
            excludeFromSemantics: true,
            cacheWidth: 1080,
            frameBuilder: (_, child, frame, synchronous) =>
                synchronous || frame != null
                ? child
                : SkeletonSurface(width: width, height: height, radius: 0),
            errorBuilder: (_, _, _) => placeholder,
          );
        },
      );
    }

    final uri = ref == null ? null : Uri.tryParse(ref);
    // Local emulator development origins may use HTTP; remote origins must use
    // HTTPS. The bundle parser also checks the origin before resolving media.
    final local =
        uri != null &&
        const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(uri.host);
    final remote =
        uri != null &&
        (uri.scheme == 'https' || (uri.scheme == 'http' && local)) &&
        uri.userInfo.isEmpty &&
        uri.host.isNotEmpty;
    final child = remote
        ? CachedNetworkImage(
            imageUrl: ref!,
            width: width,
            height: height,
            fit: selectedFit,
            alignment: alignment,
            memCacheWidth: 1080,
            maxWidthDiskCache: 1080,
            fadeInDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            placeholder: (_, _) => fallbackAsset == null
                ? SkeletonSurface(width: width, height: height, radius: 0)
                : bundled(fallbackAsset),
            errorWidget: (_, _, _) => bundled(fallbackAsset),
          )
        : bundled(ref?.startsWith('assets/') == true ? ref : fallbackAsset);
    return Semantics(
      image: !isDecorative,
      label: isDecorative ? null : item?.alt,
      excludeSemantics: true,
      child: SizedBox(width: width, height: height, child: child),
    );
  }
}
