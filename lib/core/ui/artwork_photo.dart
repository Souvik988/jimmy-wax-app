import 'package:flutter/material.dart';

/// Paints approved photography inside a native card, excluding poster UI.
class ArtworkPhoto extends StatelessWidget {
  const ArtworkPhoto({
    super.key,
    required this.image,
    this.region,
    this.semanticLabel,
  });
  final String image;
  final Rect? region;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final crop = region;
    final photo = crop == null
        ? Image.asset(
            image,
            fit: BoxFit.cover,
            cacheWidth: 800,
            excludeFromSemantics: true,
          )
        : ClipRect(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: crop.width,
                height: crop.height,
                child: Stack(
                  children: [
                    Positioned(
                      left: -crop.left,
                      top: -crop.top,
                      width: 1122,
                      height: 1402,
                      child: Image.asset(
                        image,
                        fit: BoxFit.fill,
                        cacheWidth: 1122,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
    return semanticLabel == null
        ? photo
        : Semantics(image: true, label: semanticLabel, child: photo);
  }
}
