import '../../core/money.dart';
import '../../domain/order.dart';

class OrderValidation {
  const OrderValidation({this.quantity, this.error});

  /// Parsed whole-number quantity, when the text is a valid integer ≥ 1.
  final int? quantity;

  /// User-facing message, or null when the order can be submitted.
  final String? error;

  bool get isValid => error == null && quantity != null;
}

/// Pure validation shared by the ticket UI and [PortfolioController], so the
/// form and the final execution can never disagree.
OrderValidation validateOrder({
  required Side side,
  required String rawQuantity,
  required int ltpPaise,
  required int balancePaise,
  required int heldQuantity,
}) {
  final text = rawQuantity.trim();
  if (text.isEmpty) return const OrderValidation(error: 'Enter a quantity');
  if (text.startsWith('-')) {
    return const OrderValidation(error: 'Quantity cannot be negative');
  }
  if (text.contains('.') || text.contains(',')) {
    return const OrderValidation(error: 'Quantity must be a whole number');
  }
  if (!RegExp(r'^\d+$').hasMatch(text)) {
    return const OrderValidation(error: 'Enter a valid number');
  }
  if (text.length > 7) return const OrderValidation(error: 'Quantity is too large');
  final qty = int.parse(text);
  if (qty < 1) return const OrderValidation(error: 'Quantity must be at least 1');

  if (side == Side.buy) {
    final value = qty * ltpPaise;
    if (value > balancePaise) {
      return OrderValidation(
        quantity: qty,
        error: 'Insufficient balance: order needs ${Money.format(value)}, '
            'available ${Money.format(balancePaise)}',
      );
    }
  } else if (qty > heldQuantity) {
    return OrderValidation(
      quantity: qty,
      error: heldQuantity == 0
          ? "You don't hold any shares to sell"
          : 'You hold only $heldQuantity share${heldQuantity == 1 ? '' : 's'}',
    );
  }
  return OrderValidation(quantity: qty);
}
