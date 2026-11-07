/// A cart line keyed by stable variant ID with an explicit quantity.
class CartLine {
  const CartLine({
    required this.productId,
    required this.variantId,
    required this.quantity,
  });

  final String productId;
  final String variantId;
  final int quantity;

  CartLine withQuantity(int value) =>
      CartLine(productId: productId, variantId: variantId, quantity: value);

  @override
  bool operator ==(Object other) =>
      other is CartLine &&
      other.productId == productId &&
      other.variantId == variantId &&
      other.quantity == quantity;

  @override
  int get hashCode => Object.hash(productId, variantId, quantity);
}

/// Why a merged line differs from what the guest asked for.
enum CartConflictReason { quantityCapped, unavailable }

class CartConflict {
  const CartConflict({
    required this.variantId,
    required this.reason,
    required this.requested,
    required this.granted,
  });

  final String variantId;
  final CartConflictReason reason;
  final int requested;
  final int granted;
}

class CartMergeResult {
  const CartMergeResult(this.lines, this.conflicts);
  final List<CartLine> lines;
  final List<CartConflict> conflicts;
}

/// Deterministic guest-to-account merge: quantities add per variant and are
/// capped at [maxPerLine] and at known stock. Unavailable lines are kept (with
/// a conflict) so the customer can resolve them. Output order: server lines in
/// their order, then new guest lines in guest order.
CartMergeResult mergeGuestCart({
  required List<CartLine> guest,
  required List<CartLine> server,
  required Map<String, int> stockByVariant,
  int maxPerLine = 10,
}) {
  final order = <String>[];
  final merged = <String, CartLine>{};
  for (final line in [...server, ...guest]) {
    final existing = merged[line.variantId];
    if (existing == null) {
      order.add(line.variantId);
      merged[line.variantId] = line;
    } else {
      merged[line.variantId] = existing.withQuantity(
        existing.quantity + line.quantity,
      );
    }
  }
  final conflicts = <CartConflict>[];
  final lines = <CartLine>[];
  for (final id in order) {
    final line = merged[id]!;
    final stock = stockByVariant[id];
    if (stock != null && stock <= 0) {
      conflicts.add(
        CartConflict(
          variantId: id,
          reason: CartConflictReason.unavailable,
          requested: line.quantity,
          granted: 0,
        ),
      );
      lines.add(line); // preserved visibly until the customer resolves it
      continue;
    }
    final cap = stock == null
        ? maxPerLine
        : (stock < maxPerLine ? stock : maxPerLine);
    if (line.quantity > cap) {
      conflicts.add(
        CartConflict(
          variantId: id,
          reason: CartConflictReason.quantityCapped,
          requested: line.quantity,
          granted: cap,
        ),
      );
      lines.add(line.withQuantity(cap));
    } else {
      lines.add(line);
    }
  }
  return CartMergeResult(
    List.unmodifiable(lines),
    List.unmodifiable(conflicts),
  );
}
