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
import 'package:kulak/features/transaction/presentation/controllers/sales_history_controller.dart';

class FakeHistoryTransactionRepository implements TransactionRepository {
  String? lastFrom;
  String? lastTo;
  String? lastStatus;
  final List<int> requestedPages = [];
  bool throwStockOnPay = false;
  int? lastCancelledId;

  Sale _makeSale(int id, {String status = 'completed'}) => Sale(
    id: id,
    invoiceNo: status == 'pending' ? null : 'INV-20261125-000$id',
    status: status,
    subtotal: 20000,
    discountTotal: 0,
    total: 20000,
    paidTotal: status == 'pending' ? 0 : 20000,
    changeAmount: 0,
    items: const [
      SaleItem(
        id: 1,
        productId: 9,
        nameSnapshot: 'Es Teh',
        qty: 2,
        price: 10000,
        discount: 0,
      ),
    ],
  );

  @override
  Future<({int currentPage, List<Sale> items, int lastPage, int total})>
  getSales({
    String? status,
    String? q,
    String? from,
    String? to,
    int? cashierId,
    int page = 1,
  }) async {
    lastStatus = status;
    lastFrom = from;
    lastTo = to;
    requestedPages.add(page);

    if (status == 'pending') {
      return (
        items: [_makeSale(50, status: 'pending')],
        currentPage: 1,
        lastPage: 1,
        total: 1,
      );
    }

    return (items: [_makeSale(page)], currentPage: page, lastPage: 2, total: 2);
  }

  @override
  Future<Sale> paySale(
    int saleId, {
    required String method,
    required int amount,
    String? reference,
  }) async {
    if (throwStockOnPay) {
      throw const ConflictException(
        message: 'Stok kurang',
        code: 'insufficient_stock',
        productId: 9,
        available: 1,
      );
    }
    return _makeSale(saleId, status: 'completed');
  }

  @override
  Future<Sale> cancelSale(int saleId) async {
    lastCancelledId = saleId;
    return _makeSale(saleId, status: 'cancelled');
  }

  @override
  Future<Sale> createSale({
    required String idempotencyKey,
    required String status,
    int? customerId,
    required List<({int productId, int qty})> items,
    ({int amount, String method, String? reference})? payment,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Customer> createCustomer({
    required String name,
    required String phone,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Customer> updateCustomer(
    int id, {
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
  Future<List<int>> getReceiptPdf(int saleId) async => const [];

  @override
  Future<Sale> getSaleDetail(int saleId) async => _makeSale(saleId);
}

void main() {
  test('SalesHistoryController memuat hari ini, mendukung filter tanggal dan paginasi', () async {
    final repo = FakeHistoryTransactionRepository();
    final container = ProviderContainer(
      overrides: [transactionRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final initial = await container.read(salesHistoryControllerProvider.future);
    expect(initial.sales.length, 1);
    expect(initial.currentPage, 1);
    expect(initial.hasMore, isTrue);
    expect(repo.lastFrom, isNotNull);
    expect(repo.lastTo, isNotNull);

    await container
        .read(salesHistoryControllerProvider.notifier)
        .setDateRange(DateTime(2026, 11, 20), DateTime(2026, 11, 22));
    expect(repo.lastFrom, '2026-11-20');
    expect(repo.lastTo, '2026-11-22');

    await container.read(salesHistoryControllerProvider.notifier).loadMore();
    final afterLoadMore = container.read(salesHistoryControllerProvider).value!;
    expect(afterLoadMore.sales.length, 2);
    expect(afterLoadMore.currentPage, 2);
    expect(afterLoadMore.hasMore, isFalse);
    expect(repo.requestedPages, containsAllInOrder([1, 2]));
  });

  test('lanjutkan bayar transaksi pending langsung memanggil pay tanpa hapus keranjang POS', () async {
    final repo = FakeHistoryTransactionRepository();
    final container = ProviderContainer(
      overrides: [transactionRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    // Isi keranjang POS terpisah
    container
        .read(cartControllerProvider.notifier)
        .addProduct(
          const CashierProduct(
            id: 2,
            name: 'Kopi',
            sellPrice: 12000,
            stockQty: 5,
            unit: 'cup',
          ),
        );

    final pendingList = await container.read(
      pendingSalesControllerProvider.future,
    );
    final pendingSale = pendingList.single;

    final payRes = await container
        .read(checkoutControllerProvider.notifier)
        .confirmPayment(
          saleId: pendingSale.id,
          method: 'cash',
          amount: 20000,
          clearCartOnSuccess: false,
          existingPendingSale: pendingSale,
        );

    expect(payRes.sale?.status, 'completed');
    expect(container.read(cartControllerProvider).isEmpty, isFalse);

    container
        .read(pendingSalesControllerProvider.notifier)
        .markPaid(pendingSale.id);
    expect(container.read(pendingSalesControllerProvider).value, isEmpty);
  });

  test('lanjutkan bayar pending 409 insufficient_stock menampilkan nama item dari pending sale', () async {
    final repo = FakeHistoryTransactionRepository()..throwStockOnPay = true;
    final container = ProviderContainer(
      overrides: [transactionRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final pendingList = await container.read(
      pendingSalesControllerProvider.future,
    );
    final pendingSale = pendingList.single;

    final payRes = await container
        .read(checkoutControllerProvider.notifier)
        .confirmPayment(
          saleId: pendingSale.id,
          method: 'cash',
          amount: 20000,
          clearCartOnSuccess: false,
          existingPendingSale: pendingSale,
        );

    expect(payRes.isStockConflict, isTrue);
    expect(payRes.errorMessage, contains('Es Teh'));
    expect(payRes.errorMessage, contains('1'));
    expect(repo.lastCancelledId, isNull);
  });
}
