import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/cashier_product.dart';
import '../../domain/entities/customer.dart';

/// State keranjang belanja kasir (tanpa perhitungan diskon di klien).
class CartState {
  final List<CartItem> items;
  final Customer? selectedCustomer;

  const CartState({this.items = const [], this.selectedCustomer});

  bool get isEmpty => items.isEmpty;

  int get totalQty => items.fold(0, (sum, item) => sum + item.qty);

  int get subtotal => items.fold(0, (sum, item) => sum + item.lineSubtotal);

  CartState copyWith({
    List<CartItem>? items,
    Customer? selectedCustomer,
    bool clearCustomer = false,
  }) {
    return CartState(
      items: items ?? this.items,
      selectedCustomer: clearCustomer
          ? null
          : (selectedCustomer ?? this.selectedCustomer),
    );
  }
}

/// Pengendali logika keranjang belanja kasir.
class CartController extends Notifier<CartState> {
  @override
  CartState build() => const CartState();

  /// Menambah produk ke keranjang dengan batas maksimal [CashierProduct.stockQty].
  /// Mengembalikan pesan peringatan bila stok habis/maksimal, atau null bila berhasil.
  String? addProduct(CashierProduct product) {
    if (!product.isActive) {
      return 'Produk ${product.name} tidak aktif.';
    }
    if (product.stockQty <= 0) {
      return 'Stok ${product.name} habis.';
    }

    final existingIndex = state.items.indexWhere(
      (item) => item.product.id == product.id,
    );

    if (existingIndex == -1) {
      state = state.copyWith(
        items: [
          ...state.items,
          CartItem(product: product, qty: 1),
        ],
      );
      return null;
    }

    final existing = state.items[existingIndex];
    final maxStock = product.stockQty;
    if (existing.qty >= maxStock) {
      return 'Stok ${product.name} hanya tersisa $maxStock ${product.unit}.';
    }

    final updated = [...state.items];
    updated[existingIndex] = existing.copyWith(
      product: product,
      qty: existing.qty + 1,
    );
    state = state.copyWith(items: updated);
    return null;
  }

  /// Menambah jumlah item di keranjang hingga batas stok.
  String? incrementQty(int productId) {
    final index = state.items.indexWhere((i) => i.product.id == productId);
    if (index == -1) return null;

    final item = state.items[index];
    if (item.qty >= item.product.stockQty) {
      return 'Stok ${item.product.name} hanya tersisa ${item.product.stockQty} ${item.product.unit}.';
    }

    final updated = [...state.items];
    updated[index] = item.copyWith(qty: item.qty + 1);
    state = state.copyWith(items: updated);
    return null;
  }

  /// Mengurangi jumlah item; menghapus item bila jumlah menjadi 0.
  void decrementQty(int productId) {
    final index = state.items.indexWhere((i) => i.product.id == productId);
    if (index == -1) return;

    final item = state.items[index];
    if (item.qty <= 1) {
      removeItem(productId);
      return;
    }

    final updated = [...state.items];
    updated[index] = item.copyWith(qty: item.qty - 1);
    state = state.copyWith(items: updated);
  }

  void removeItem(int productId) {
    state = state.copyWith(
      items: state.items.where((i) => i.product.id != productId).toList(),
    );
  }

  void selectCustomer(Customer? customer) {
    state = state.copyWith(
      selectedCustomer: customer,
      clearCustomer: customer == null,
    );
  }

  /// Menyesuaikan qty keranjang saat server mengembalikan 409 insufficient_stock.
  /// Mengembalikan pesan dengan nama produk dari keranjang dan jumlah tersedia.
  String applyInsufficientStock(int productId, int available) {
    final index = state.items.indexWhere((i) => i.product.id == productId);
    if (index == -1) {
      return 'Stok produk tidak mencukupi (tersedia: $available).';
    }

    final item = state.items[index];
    final productName = item.product.name;

    if (available <= 0) {
      removeItem(productId);
    } else {
      final updated = [...state.items];
      updated[index] = item.copyWith(
        product: item.product.copyWith(stockQty: available),
        qty: available,
      );
      state = state.copyWith(items: updated);
    }

    return 'Stok $productName tidak mencukupi (tersedia: $available). Keranjang telah disesuaikan.';
  }

  void clear() {
    state = const CartState();
  }
}

final cartControllerProvider = NotifierProvider<CartController, CartState>(
  CartController.new,
);
