import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../theme/app_colors.dart';
import 'app_motion.dart';
import 'premium_animated_add_button.dart';

/// One persistent quantity control, backed by the application's shared cart.
class CartAddButton extends StatelessWidget {
  const CartAddButton({
    super.key,
    required this.cart,
    required this.product,
    required this.onAdd,
    this.expand = true,
  });
  final ValueNotifier<List<Product>> cart;
  final Product product;
  final VoidCallback onAdd;
  final bool expand;

  bool _matches(Product item) =>
      item.id == product.id && item.variantId == product.variantId;

  void _removeOne() {
    final items = [...cart.value];
    final index = items.lastIndexWhere(_matches);
    if (index < 0) return;
    items.removeAt(index);
    cart.value = items;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<Product>>(
    valueListenable: cart,
    builder: (context, items, _) {
      final quantity = items.where(_matches).length;
      return PremiumAnimatedAddButton(
        quantity: quantity,
        productName: product.name,
        canAdd: product.isAvailable && quantity < product.stockQuantity,
        isAvailable: product.isAvailable,
        onAdd: onAdd,
        onRemove: _removeOne,
        expand: expand,
      );
    },
  );
}

class WishlistButton extends StatefulWidget {
  const WishlistButton({
    super.key,
    required this.selected,
    required this.productName,
    required this.onPressed,
    this.style,
    this.iconSize = 18,
    this.discBackground,
  });
  final bool selected;
  final String productName;
  final VoidCallback onPressed;
  final ButtonStyle? style;
  final double iconSize;

  /// Optional 40 px disc behind the heart (the hit target stays 48).
  final Color? discBackground;
  @override
  State<WishlistButton> createState() => _WishlistButtonState();
}

class _WishlistButtonState extends State<WishlistButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final CurvedAnimation _curve;
  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _curve = CurvedAnimation(parent: _pulse, curve: Curves.easeOutCubic);
  }

  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 60),
  ]).animate(_curve);
  @override
  void didUpdateWidget(WishlistButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected &&
        !MediaQuery.disableAnimationsOf(context)) {
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    selected: widget.selected,
    child: IconButton(
      tooltip: widget.selected
          ? 'Remove ${widget.productName} from wishlist'
          : 'Save ${widget.productName}',
      onPressed: widget.onPressed,
      style: widget.style,
      icon: _disc(
        ScaleTransition(
          scale: MediaQuery.disableAnimationsOf(context)
              ? const AlwaysStoppedAnimation(1)
              : _scale,
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, milliseconds: 160),
            child: Icon(
              widget.selected ? Icons.favorite : Icons.favorite_border,
              key: ValueKey(widget.selected),
              size: widget.iconSize,
              color: widget.selected ? AppColors.error : AppColors.cream,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _disc(Widget heart) => widget.discBackground == null
      ? heart
      : Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.discBackground,
          ),
          child: heart,
        );
}
