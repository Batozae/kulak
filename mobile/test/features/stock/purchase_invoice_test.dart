import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/features/stock/data/models/purchase_invoice_model.dart';
import 'package:kulak/features/stock/data/stock_repository_impl.dart';
import 'package:kulak/features/stock/domain/entities/purchase_invoice.dart';
import 'package:kulak/features/stock/domain/repositories/stock_repository.dart';
import 'package:kulak/features/stock/presentation/controllers/purchase_invoice_controller.dart';

class FakeStockRepository implements StockRepository {
  final List<PurchaseInvoice> _store = [];
  int? lastReceivedId;

  @override
  Future<PurchaseInvoice> createPurchaseInvoice({
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) async {
    final total = items.fold(0, (s, i) => s + i.qty * i.unitCost);
    final created = PurchaseInvoice(
      id: 10,
      supplier: PurchaseInvoiceSupplier(id: supplierId, name: 'PT Sumber Jaya'),
      status: 'draft',
      source: 'manual',
      referenceNo: referenceNo,
      invoiceDate: invoiceDate,
      total: total,
      itemsCount: items.length,
    );
    _store.add(created);
    return created;
  }

  @override
  Future<PurchaseInvoice> receivePurchaseInvoice(int id) async {
    lastReceivedId = id;
    return PurchaseInvoice(
      id: id,
      supplier: const PurchaseInvoiceSupplier(id: 1, name: 'PT Sumber Jaya'),
      status: 'received',
      source: 'manual',
      referenceNo: 'SJ-001',
      invoiceDate: '2026-11-26',
      receivedAt: DateTime.parse('2026-11-26T08:00:00Z'),
      total: 100000,
      itemsCount: 1,
    );
  }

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
  }) async {
    return (
      items: List<PurchaseInvoice>.from(_store),
      currentPage: 1,
      lastPage: 1,
      total: _store.length,
    );
  }

  @override
  Future<PurchaseInvoice> getPurchaseInvoiceDetail(int id) {
    throw UnimplementedError();
  }

  @override
  Future<PurchaseInvoice> updatePurchaseInvoice(
    int id, {
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> deletePurchaseInvoice(int id) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('PurchaseInvoiceModel.fromJson memetakan ringkasan dan detail item', () {
    final summaryJson = {
      'id': 5,
      'supplier': {'id': 2, 'name': 'UD Maju'},
      'status': 'draft',
      'source': 'auto',
      'reference_no': null,
      'invoice_date': '2026-11-26',
      'received_at': null,
      'total': 150000,
      'items_count': 3,
      'created_at': '2026-11-26T01:00:00Z',
    };

    final summary = PurchaseInvoiceModel.fromJson(summaryJson);
    expect(summary.id, 5);
    expect(summary.supplier?.name, 'UD Maju');
    expect(summary.isDraft, isTrue);
    expect(summary.source, 'auto');
    expect(summary.itemsCount, 3);
    expect(summary.items, isEmpty);

    final detailJson = {
      ...summaryJson,
      'status': 'received',
      'received_at': '2026-11-26T05:00:00Z',
      'items': [
        {
          'id': 11,
          'product_id': 7,
          'product_name': 'Gula Pasir',
          'unit': 'kg',
          'qty': 10,
          'unit_cost': 15000,
          'subtotal': 150000,
        },
      ],
    };

    final detail = PurchaseInvoiceModel.fromJson(detailJson);
    expect(detail.isReceived, isTrue);
    expect(detail.receivedAt, isNotNull);
    expect(detail.items.length, 1);
    expect(detail.items.single.productName, 'Gula Pasir');
    expect(detail.items.single.subtotal, 150000);
  });

  test(
    'PurchaseInvoiceListController membuat draft dan menerima barang',
    () async {
      final repo = FakeStockRepository();
      final container = ProviderContainer(
        overrides: [stockRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(purchaseInvoiceListControllerProvider.future);
      final notifier = container.read(
        purchaseInvoiceListControllerProvider.notifier,
      );

      final created = await notifier.createInvoice(
        supplierId: 1,
        invoiceDate: '2026-11-26',
        referenceNo: 'SJ-001',
        items: [(productId: 7, qty: 10, unitCost: 10000)],
      );

      expect(created.id, 10);
      expect(created.isDraft, isTrue);
      expect(created.total, 100000);
      expect(
        container
            .read(purchaseInvoiceListControllerProvider)
            .value!
            .invoices
            .length,
        1,
      );

      final received = await notifier.receiveInvoice(10);
      expect(repo.lastReceivedId, 10);
      expect(received.isReceived, isTrue);
      expect(
        container
            .read(purchaseInvoiceListControllerProvider)
            .value!
            .invoices
            .single
            .status,
        'received',
      );
    },
  );
}
