import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/stock/data/stock_repository_impl.dart';
import 'package:kulak/features/stock/domain/entities/inventory_summary.dart';
import 'package:kulak/features/stock/domain/entities/purchase_invoice.dart';
import 'package:kulak/features/stock/domain/entities/stock_movement.dart';
import 'package:kulak/features/stock/domain/entities/stock_opname.dart';
import 'package:kulak/features/stock/domain/repositories/stock_repository.dart';
import 'package:kulak/features/stock/presentation/controllers/stock_controller.dart';

class FakeStockOpsRepository implements StockRepository {
  @override
  Future<StockMovement> adjustStock({
    required int productId,
    required int qty,
    required String reason,
  }) async {
    return StockMovement(
      id: 99,
      productId: productId,
      productName: 'Gula Pasir',
      productUnit: 'kg',
      type: 'manual',
      qtyChange: -qty,
      unitCost: 14000,
      stockAfter: 10 - qty,
      reason: reason,
    );
  }

  @override
  Future<StockOpname> createOpname({
    String? note,
    required List<({int productId, int countedQty, String? reason})> items,
  }) async {
    // Simulasi aturan back-end: selisih != 0 wajib alasan
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      const systemQty = 10;
      if (item.countedQty != systemQty &&
          (item.reason == null || item.reason!.trim().isEmpty)) {
        throw ValidationException(
          message: 'Alasan wajib diisi bila ada selisih.',
          fieldErrors: {
            'items.$i.reason': ['Alasan wajib diisi bila ada selisih.'],
          },
        );
      }
    }

    return StockOpname(
      id: 21,
      note: note,
      itemsCount: items.length,
      items: items
          .map(
            (i) => StockOpnameItem(
              productId: i.productId,
              productName: 'Gula Pasir',
              systemQty: 10,
              countedQty: i.countedQty,
              diff: i.countedQty - 10,
              reason: i.reason,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<InventorySummary> getInventorySummary() async =>
      const InventorySummary(
        productsCount: 5,
        totalStockValue: 500000,
        outOfStockCount: 0,
        lowStockCount: 1,
      );

  @override
  Future<
    ({int currentPage, List<StockMovement> items, int lastPage, int total})
  >
  getStockMovements({int? productId, String? type, int page = 1}) async =>
      (items: const <StockMovement>[], currentPage: 1, lastPage: 1, total: 0);

  @override
  Future<({int currentPage, List<StockOpname> items, int lastPage, int total})>
  getOpnames({int page = 1}) async =>
      (items: const <StockOpname>[], currentPage: 1, lastPage: 1, total: 0);

  @override
  Future<StockOpname> getOpnameDetail(int id) => throw UnimplementedError();

  @override
  Future<PurchaseInvoice> createPurchaseInvoice({
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) => throw UnimplementedError();

  @override
  Future<void> deletePurchaseInvoice(int id) => throw UnimplementedError();

  @override
  Future<PurchaseInvoice> getPurchaseInvoiceDetail(int id) =>
      throw UnimplementedError();

  @override
  Future<
    ({int currentPage, List<PurchaseInvoice> items, int lastPage, int total})
  >
  getPurchaseInvoices({
    String? status,
    int? supplierId,
    String? from,
    String? to,
    int page = 1,
  }) => throw UnimplementedError();

  @override
  Future<PurchaseInvoice> receivePurchaseInvoice(int id) =>
      throw UnimplementedError();

  @override
  Future<PurchaseInvoice> updatePurchaseInvoice(
    int id, {
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) => throw UnimplementedError();
}

void main() {
  test('StockMovementsController.adjustStock mengurangi stok dan menambah ke daftar', () async {
    final repo = FakeStockOpsRepository();
    final container = ProviderContainer(
      overrides: [stockRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(stockMovementsControllerProvider.future);
    final movement = await container
        .read(stockMovementsControllerProvider.notifier)
        .adjustStock(productId: 1, qty: 3, reason: 'Barang rusak');

    expect(movement.type, 'manual');
    expect(movement.qtyChange, -3);
    expect(movement.stockAfter, 7);
    expect(
      container.read(stockMovementsControllerProvider).value!.movements.length,
      1,
    );
  });

  test('StockOpnamesController.createOpname berhasil dengan alasan saat ada selisih dan gagal 422 tanpa alasan', () async {
    final repo = FakeStockOpsRepository();
    final container = ProviderContainer(
      overrides: [stockRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(stockOpnamesControllerProvider.future);
    final notifier = container.read(stockOpnamesControllerProvider.notifier);

    // 1. Selisih != 0 tanpa alasan -> melempar ValidationException 422
    await expectLater(
      notifier.createOpname(
        items: [(productId: 1, countedQty: 8, reason: null)],
      ),
      throwsA(isA<ValidationException>()),
    );

    // 2. Selisih != 0 dengan alasan -> sukses
    final created = await notifier.createOpname(
      note: 'Opname rak A',
      items: [(productId: 1, countedQty: 8, reason: 'Hilang 2')],
    );
    expect(created.id, 21);
    expect(created.items.single.diff, -2);
    expect(
      container.read(stockOpnamesControllerProvider).value!.opnames.length,
      1,
    );

    // 3. Tanpa selisih (countedQty == systemQty) tanpa alasan -> sukses
    final noDiff = await notifier.createOpname(
      items: [(productId: 1, countedQty: 10, reason: null)],
    );
    expect(noDiff.items.single.diff, 0);
  });
}
