import 'cashier_product.dart';

/// Item di keranjang belanja kasir.
class CartItem {
  final CashierProduct product;
  final int qty;

  const CartItem({
    required this.product,
    required this.qty,
  });

  int get lineSubtotal => product.sellPrice * qty;

  CartItem copyWith({
    CashierProduct? product,
    int? qty,
  }) {
    return CartItem(
      product: product ?? this.product,
      qty: qty ?? this.qty,
    );
  }
}
