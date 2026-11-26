import '../entities/inventory_summary.dart';
import '../entities/purchase_invoice.dart';
import '../entities/stock_movement.dart';
import '../entities/stock_opname.dart';

/// Kontrak repository modul stok & faktur pembelian (Dokumen 05 Bagian 2).
abstract class StockRepository {
  Future<
    ({
      List<PurchaseInvoice> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getPurchaseInvoices({
    String? status,
    int? supplierId,
    String? from,
    String? to,
    int page = 1,
  });

  Future<PurchaseInvoice> getPurchaseInvoiceDetail(int id);

  Future<PurchaseInvoice> createPurchaseInvoice({
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  });

  Future<PurchaseInvoice> updatePurchaseInvoice(
    int id, {
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  });

  Future<void> deletePurchaseInvoice(int id);

  Future<PurchaseInvoice> receivePurchaseInvoice(int id);

  Future<InventorySummary> getInventorySummary();

  Future<({List<StockMovement> items, int currentPage, int lastPage, int total})>
  getStockMovements({
    int? productId,
    String? type,
    int page = 1,
  });

  Future<StockMovement> adjustStock({
    required int productId,
    required int qty,
    required String reason,
  });

  Future<({List<StockOpname> items, int currentPage, int lastPage, int total})>
  getOpnames({int page = 1});

  Future<StockOpname> getOpnameDetail(int id);

  Future<StockOpname> createOpname({
    String? note,
    required List<({int productId, int countedQty, String? reason})> items,
  });
}
