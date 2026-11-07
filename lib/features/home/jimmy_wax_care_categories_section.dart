import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/artwork_photo.dart';

/// The compact, editorial category bridge that sits between the home hero and
/// the product rail. Its photography stays native to the catalogue; the frame,
/// gold work and typography stay crisp at every phone width.
class JimmyWaxCareCategoriesSection extends StatefulWidget {
  const JimmyWaxCareCategoriesSection({
    super.key,
    required this.onCategorySelected,
  });

  final ValueChanged<String> onCategorySelected;

  @override
  State<JimmyWaxCareCategoriesSection> createState() =>
      _JimmyWaxCareCategoriesSectionState();
}

class _JimmyWaxCareCategoriesSectionState
    extends State<JimmyWaxCareCategoriesSection>
    with SingleTickerProviderStateMixin {
  static const _categories = <CareCategory>[
    CareCategory(
      id: 'polish',
      label: 'Polish',
      description: 'Quick shine',
      imageAsset:
          'assets/runtime/category_experience/category_leather_polish_v01.webp',
      photoRegion: Rect.fromLTWH(60, 160, 1002, 835),
    ),
    CareCategory(
      id: 'cleaning-kit',
      label: 'Care Kits',
      description: 'Complete sets',
      imageAsset:
          'assets/runtime/category_experience/category_cleaning_kit_v01.webp',
      photoRegion: Rect.fromLTWH(60, 165, 1002, 815),
    ),
    CareCategory(
      id: 'brush-tools',
      label: 'Accessories',
      description: 'Brushes & tools',
      imageAsset:
          'assets/runtime/category_experience/category_brush_tools_v01.webp',
      photoRegion: Rect.fromLTWH(60, 160, 1002, 820),
    ),
    CareCategory(
      id: 'gift-packs',
      label: 'Gift Pack',
      description: 'Special gifting',
      imageAsset:
          'assets/runtime/category_experience/category_gift_packs_v01.webp',
      photoRegion: Rect.fromLTWH(60, 165, 1002, 870),
    ),
  ];

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  String? _pressedId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entrance.isAnimating || _entrance.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  void _press(CareCategory category) {
    setState(() => _pressedId = category.id);
  }

  void _cancelPress() {
    if (_pressedId != null) setState(() => _pressedId = null);
  }

  void _select(CareCategory category) {
    HapticFeedback.selectionClick();
    setState(() => _pressedId = null);
    widget.onCategorySelected(category.id);
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 350;
        final panelPadding = compact ? 11.0 : 14.0;
        final available = constraints.maxWidth - (panelPadding * 2) - 3;
        final columnWidth = available / _categories.length;
        final ringSize = (columnWidth - 2).clamp(59.0, 86.0);
        final headingSize = compact ? 19.0 : 20.0;
        final labelSize = compact ? 12.5 : 14.5;
        final bodySize = compact ? 9.5 : 10.5;

        return AnimatedBuilder(
          animation: _entrance,
          builder: (context, child) {
            final overall = Curves.easeOutCubic.transform(_entrance.value);
            return Opacity(
              opacity: overall,
              child: Transform.translate(
                offset: Offset(0, (1 - overall) * 8),
                child: child,
              ),
            );
          },
          child: _LuxuryCategoryPanel(
            padding: EdgeInsets.fromLTRB(panelPadding, 12, panelPadding, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SectionHeader(fontSize: headingSize),
                const SizedBox(height: 3),
                Text(
                  'Everything for a Brighter Tomorrow',
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFFE5D5BA),
                    fontSize: compact ? 8.7 : 10.2,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
                    letterSpacing: compact ? 1.25 : 1.75,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (
                      var index = 0;
                      index < _categories.length;
                      index++
                    ) ...[
                      Expanded(
                        child: _StaggeredCategory(
                          animation: _entrance,
                          index: index,
                          child: CareCategoryItem(
                            category: _categories[index],
                            ringSize: ringSize,
                            labelSize: labelSize,
                            bodySize: bodySize,
                            pressed: _pressedId == _categories[index].id,
                            onTapDown: () => _press(_categories[index]),
                            onTapCancel: _cancelPress,
                            onTap: () => _select(_categories[index]),
                          ),
                        ),
                      ),
                      if (index != _categories.length - 1)
                        _CategorySeparator(height: ringSize + 55),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class CareCategory {
  const CareCategory({
    required this.id,
    required this.label,
    required this.description,
    required this.imageAsset,
    required this.photoRegion,
  });

  final String id;
  final String label;
  final String description;
  final String imageAsset;
  final Rect photoRegion;
}

class _LuxuryCategoryPanel extends StatelessWidget {
  const _LuxuryCategoryPanel({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _LuxuryFramePainter(),
    child: ClipPath(
      clipper: const _LuxuryFrameClipper(),
      child: Container(
        padding: padding,
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xB307356F), Color(0xD9052755)],
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: child,
      ),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(flex: 2, child: _HeaderRule()),
      SizedBox(width: fontSize < 25 ? 7 : 9),
      Expanded(
        flex: 7,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Care Categories',
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              color: const Color(0xFFF6E2B8),
              fontFamily: 'JimmyEditorial',
              fontWeight: FontWeight.w700,
              fontSize: fontSize,
              height: 1.15,
            ),
          ),
        ),
      ),
      SizedBox(width: fontSize < 25 ? 7 : 9),
      const Expanded(flex: 2, child: _HeaderRule()),
    ],
  );
}

class _HeaderRule extends StatelessWidget {
  const _HeaderRule();

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Colors.transparent, Color(0xFFD2A447), Colors.transparent],
      ),
    ),
  );
}

class _StaggeredCategory extends StatelessWidget {
  const _StaggeredCategory({
    required this.animation,
    required this.index,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) {
      final start = .10 + (index * .10);
      final progress = Curves.easeOutCubic.transform(
        Interval(start, .68 + (index * .06)).transform(animation.value),
      );
      return Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, (1 - progress) * 7),
          child: child,
        ),
      );
    },
  );
}

class CareCategoryItem extends StatelessWidget {
  const CareCategoryItem({
    super.key,
    required this.category,
    required this.ringSize,
    required this.labelSize,
    required this.bodySize,
    required this.pressed,
    required this.onTapDown,
    required this.onTapCancel,
    required this.onTap,
  });

  final CareCategory category;
  final double ringSize;
  final double labelSize;
  final double bodySize;
  final bool pressed;
  final VoidCallback onTapDown;
  final VoidCallback onTapCancel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Shop ${category.label}',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => onTapDown(),
      onTapCancel: onTapCancel,
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        scale: pressed ? .96 : 1,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CategoryImageRing(
              category: category,
              diameter: ringSize,
              bright: pressed,
            ),
            const SizedBox(height: 5),
            const SizedBox(
              width: 14,
              height: 14,
              child: CustomPaint(painter: _FourPetalPainter()),
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  category.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: const Color(0xFFF6E2B8),
                    fontFamily: 'JimmyEditorial',
                    fontSize: labelSize,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              category.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFFCBC3B8),
                fontSize: bodySize,
                height: 1.25,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class CategoryImageRing extends StatelessWidget {
  const CategoryImageRing({
    super.key,
    required this.category,
    required this.diameter,
    required this.bright,
  });

  final CareCategory category;
  final double diameter;
  final bool bright;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    width: diameter,
    height: diameter,
    padding: const EdgeInsets.all(1.1),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const SweepGradient(
        colors: [
          Color(0xFFA87926),
          Color(0xFFF8DD86),
          Color(0xFFDCA945),
          Color(0xFF8A5B19),
          Color(0xFFF8DD86),
          Color(0xFFA87926),
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFFF4C85C).withValues(alpha: bright ? .34 : .2),
          blurRadius: bright ? 13 : 9,
          spreadRadius: bright ? 1 : 0,
        ),
      ],
    ),
    child: Container(
      padding: const EdgeInsets.all(1.1),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF49300C),
        border: Border.all(color: const Color(0xFFF8DD86), width: .9),
      ),
      child: ClipOval(
        child: ExcludeSemantics(
          child: ArtworkPhoto(
            image: category.imageAsset,
            region: category.photoRegion,
          ),
        ),
      ),
    ),
  );
}

class _CategorySeparator extends StatelessWidget {
  const _CategorySeparator({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(
      child: Container(
        width: 1,
        height: height * .78,
        color: const Color(0xFF8E713F).withValues(alpha: .48),
      ),
    ),
  );
}

class _FourPetalPainter extends CustomPainter {
  const _FourPetalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFD9A844);
    final center = Offset(size.width / 2, size.height / 2);
    for (final rotation in [0.0, 1.5708, 3.1416, 4.7124]) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(rotation);
      final path = Path()
        ..moveTo(0, -1)
        ..quadraticBezierTo(-4.6, -4.7, 0, -7.8)
        ..quadraticBezierTo(4.6, -4.7, 0, -1);
      canvas.drawPath(path, paint);
      canvas.restore();
    }
    canvas.drawCircle(center, 1.35, paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant _FourPetalPainter oldDelegate) => false;
}

class _LuxuryFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const gold = Color(0xFFD2A447);
    const darkGold = Color(0xFF9B7026);
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = gold;
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = darkGold;
    canvas.drawPath(_luxuryFramePath(size, .65), outerPaint);
    canvas.drawPath(_luxuryFramePath(size, 2.7), innerPaint);
  }

  @override
  bool shouldRepaint(covariant _LuxuryFramePainter oldDelegate) => false;
}

/// Inset shoulders, rather than rounded-rectangle corners, reproduce the
/// approved packaging silhouette. The same path clips the fill and draws rims.
Path _luxuryFramePath(Size size, double inset) {
  final left = inset;
  final top = inset;
  final right = size.width - inset;
  final bottom = size.height - inset;
  const shoulder = 13.0;
  return Path()
    ..moveTo(left + shoulder, top)
    ..lineTo(right - shoulder, top)
    ..cubicTo(right - 11, top, right - 12, top + 9, right, top + shoulder)
    ..lineTo(right, bottom - shoulder)
    ..cubicTo(
      right - 10,
      bottom - 9,
      right - 11,
      bottom,
      right - shoulder,
      bottom,
    )
    ..lineTo(left + shoulder, bottom)
    ..cubicTo(left + 11, bottom, left + 10, bottom - 9, left, bottom - shoulder)
    ..lineTo(left, top + shoulder)
    ..cubicTo(left + 12, top + 9, left + 11, top, left + shoulder, top)
    ..close();
}

class _LuxuryFrameClipper extends CustomClipper<Path> {
  const _LuxuryFrameClipper();

  @override
  Path getClip(Size size) => _luxuryFramePath(size, 0);

  @override
  bool shouldReclip(covariant _LuxuryFrameClipper oldClipper) => false;
}
