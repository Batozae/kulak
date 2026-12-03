import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/features/transaction/domain/entities/cashier_product.dart';
import 'package:kulak/features/transaction/presentation/controllers/cart_controller.dart';

void main() {
  const kopi = CashierProduct(
    id: 1,
    name: 'Kopi Susu',
    sellPrice: 15000,
    stockQty: 2,
    unit: 'cup',
  );

  const roti = CashierProduct(
    id: 2,
    name: 'Roti Bakar',
    sellPrice: 12000,
    stockQty: 5,
    unit: 'pcs',
  );

  const habis = CashierProduct(
    id: 3,
    name: 'Teh Tarik',
    sellPrice: 10000,
    stockQty: 0,
    unit: 'cup',
  );

  test('menambah produk, menghitung subtotal, dan menghormati batas stok', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(cartControllerProvider.notifier);

    expect(notifier.addProduct(habis), isNotNull);
    expect(container.read(cartControllerProvider).isEmpty, isTrue);

    expect(notifier.addProduct(kopi), isNull);
    expect(notifier.addProduct(kopi), isNull);
    // Melebihi stockQty = 2 -> ditolak dengan pesan peringatan
    final overLimitMsg = notifier.addProduct(kopi);
    expect(overLimitMsg, contains('2'));

    expect(notifier.addProduct(roti), isNull);

    final state = container.read(cartControllerProvider);
    expect(state.items.length, 2);
    expect(state.totalQty, 3);
    expect(state.subtotal, 15000 * 2 + 12000);

    // Increment pada item yang sudah mencapai stok maksimum ditolak
    expect(notifier.incrementQty(kopi.id), isNotNull);
    expect(container.read(cartControllerProvider).items.first.qty, 2);
  });

  test(
    'decrement ke 0 dan removeItem menghapus item serta memperbarui subtotal',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(cartControllerProvider.notifier);
      notifier.addProduct(kopi);
      notifier.addProduct(roti);
      notifier.incrementQty(roti.id);

      expect(container.read(cartControllerProvider).subtotal, 15000 + 24000);

      notifier.decrementQty(kopi.id);
      expect(container.read(cartControllerProvider).items.length, 1);
      expect(container.read(cartControllerProvider).subtotal, 24000);

      notifier.removeItem(roti.id);
      expect(container.read(cartControllerProvider).isEmpty, isTrue);
      expect(container.read(cartControllerProvider).subtotal, 0);
    },
  );

  test('applyInsufficientStock menyesuaikan qty dengan stok tersedia', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(cartControllerProvider.notifier);
    notifier.addProduct(roti);
    notifier.incrementQty(roti.id);
    notifier.incrementQty(roti.id);

    final msg = notifier.applyInsufficientStock(roti.id, 1);
    expect(msg, contains('Roti Bakar'));
    expect(msg, contains('1'));

    final state = container.read(cartControllerProvider);
    expect(state.items.single.qty, 1);
    expect(state.items.single.product.stockQty, 1);
    expect(state.subtotal, 12000);
  });
}
