import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/transaction/data/transaction_repository_impl.dart';
import 'package:kulak/features/transaction/domain/entities/cashier_product.dart';
import 'package:kulak/features/transaction/domain/entities/customer.dart';
import 'package:kulak/features/transaction/domain/entities/pos_category.dart';
import 'package:kulak/features/transaction/domain/entities/sale.dart';
import 'package:kulak/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:kulak/features/transaction/presentation/controllers/cart_controller.dart';
import 'package:kulak/features/transaction/presentation/controllers/checkout_controller.dart';

class FakeTransactionRepository implements TransactionRepository {
  bool throwInsufficientStockOnPay = false;
  int insufficientProductId = 1;
  int insufficientAvailable = 1;

  String? lastCreatedStatus;
  String? lastIdempotencyKey;
  int? lastPaidSaleId;
  int? lastCancelledSaleId;

  @override
  Future<Sale> createSale({
    required String idempotencyKey,
    required String status,
    int? customerId,
    required List<({int productId, int qty})> items,
    ({String method, int amount, String? reference})? payment,
  }) async {
    lastCreatedStatus = status;
    lastIdempotencyKey = idempotencyKey;
    return Sale(
      id: 101,
      status: status,
      subtotal: 30000,
      discountTotal: 5000,
      total: 25000,
      paidTotal: 0,
      changeAmount: 0,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<Sale> paySale(
    int saleId, {
    required String method,
    required int amount,
    String? reference,
  }) async {
    if (throwInsufficientStockOnPay) {
      throw ConflictException(
        message: 'Stok tidak mencukupi.',
        code: 'insufficient_stock',
        productId: insufficientProductId,
        available: insufficientAvailable,
      );
    }
    lastPaidSaleId = saleId;
    return Sale(
      id: saleId,
      invoiceNo: 'INV-20261125-0001',
      status: 'completed',
      subtotal: 30000,
      discountTotal: 5000,
      total: 25000,
      paidTotal: amount,
      changeAmount: amount - 25000,
    );
  }

  @override
  Future<Sale> cancelSale(int saleId) async {
    lastCancelledSaleId = saleId;
    return Sale(
      id: saleId,
      status: 'cancelled',
      subtotal: 30000,
      discountTotal: 5000,
      total: 25000,
      paidTotal: 0,
      changeAmount: 0,
    );
  }

  @override
  Future<Customer> createCustomer({
    required String name,
    required String phone,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<PosCategory>> getCategories() async => const [];

  @override
  Future<List<Customer>> getCustomers() async => const [];

  @override
  Future<
    ({int currentPage, List<CashierProduct> items, int lastPage, int total})
  >
  getProducts({
    String? q,
    int? categoryId,
    String? barcode,
    int page = 1,
    int perPage = 30,
  }) async =>
      (items: const <CashierProduct>[], currentPage: 1, lastPage: 1, total: 0);

  @override
  Future<List<int>> getReceiptPdf(int saleId) async => const [1, 2, 3];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const kopi = CashierProduct(
    id: 1,
    name: 'Kopi Susu',
    sellPrice: 15000,
    stockQty: 5,
    unit: 'cup',
  );

  test(
    'alur bayar pending lalu pay sukses dan mengosongkan keranjang',
    () async {
      final fakeRepo = FakeTransactionRepository();
      final container = ProviderContainer(
        overrides: [transactionRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      final cart = container.read(cartControllerProvider.notifier);
      cart.addProduct(kopi);
      cart.incrementQty(kopi.id);

      final checkout = container.read(checkoutControllerProvider.notifier);
      final startRes = await checkout.startPayment();

      expect(startRes.errorMessage, isNull);
      expect(startRes.sale?.status, 'pending');
      expect(fakeRepo.lastCreatedStatus, 'pending');
      expect(fakeRepo.lastIdempotencyKey, isNotEmpty);

      final payRes = await checkout.confirmPayment(
        saleId: startRes.sale!.id,
        method: 'cash',
        amount: 30000,
      );

      expect(payRes.errorMessage, isNull);
      expect(payRes.sale?.invoiceNo, 'INV-20261125-0001');
      expect(payRes.sale?.changeAmount, 5000);
      expect(fakeRepo.lastPaidSaleId, 101);
      expect(container.read(cartControllerProvider).isEmpty, isTrue);
    },
  );

  test(
    'cancelPendingSale memanggil POST /sales/{id}/cancel saat sheet ditutup',
    () async {
      final fakeRepo = FakeTransactionRepository();
      final container = ProviderContainer(
        overrides: [transactionRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      container.read(cartControllerProvider.notifier).addProduct(kopi);
      final checkout = container.read(checkoutControllerProvider.notifier);
      final startRes = await checkout.startPayment();

      await checkout.cancelPendingSale(startRes.sale!.id);

      expect(fakeRepo.lastCancelledSaleId, 101);
      expect(container.read(checkoutControllerProvider).pendingSale, isNull);
      expect(container.read(cartControllerProvider).isEmpty, isFalse);
    },
  );

  test('409 insufficient_stock menampilkan nama produk & available serta menyesuaikan qty', () async {
    final fakeRepo = FakeTransactionRepository()
      ..throwInsufficientStockOnPay = true
      ..insufficientProductId = 1
      ..insufficientAvailable = 1;

    final container = ProviderContainer(
      overrides: [transactionRepositoryProvider.overrideWithValue(fakeRepo)],
    );
    addTearDown(container.dispose);

    final cart = container.read(cartControllerProvider.notifier);
    cart.addProduct(kopi);
    cart.incrementQty(kopi.id);

    final checkout = container.read(checkoutControllerProvider.notifier);
    final startRes = await checkout.startPayment();
    final payRes = await checkout.confirmPayment(
      saleId: startRes.sale!.id,
      method: 'cash',
      amount: 30000,
    );

    expect(payRes.isStockConflict, isTrue);
    expect(payRes.errorMessage, contains('Kopi Susu'));
    expect(payRes.errorMessage, contains('1'));
    expect(container.read(cartControllerProvider).items.single.qty, 1);
    expect(fakeRepo.lastCancelledSaleId, 101);
  });
}
