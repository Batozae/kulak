import '../entities/cashier_product.dart';
import '../entities/customer.dart';
import '../entities/pos_category.dart';
import '../entities/sale.dart';

/// Kontrak repository modul transaksi kasir (Dokumen 05 Bagian 2).
abstract class TransactionRepository {
  Future<
    ({List<CashierProduct> items, int currentPage, int lastPage, int total})
  >
  getProducts({
    String? q,
    int? categoryId,
    String? barcode,
    int page = 1,
    int perPage = 30,
  });

  Future<List<PosCategory>> getCategories();

  Future<List<Customer>> getCustomers();

  Future<Customer> createCustomer({
    required String name,
    required String phone,
  });

  Future<Customer> updateCustomer(
    int id, {
    required String name,
    required String phone,
  });

  Future<Sale> createSale({
    required String idempotencyKey,
    required String status,
    int? customerId,
    required List<({int productId, int qty})> items,
    ({String method, int amount, String? reference})? payment,
  });

  Future<Sale> paySale(
    int saleId, {
    required String method,
    required int amount,
    String? reference,
  });

  Future<Sale> cancelSale(int saleId);

  Future<({List<Sale> items, int currentPage, int lastPage, int total})>
  getSales({
    String? status,
    String? q,
    String? from,
    String? to,
    int? cashierId,
    int page = 1,
  });

  Future<Sale> getSaleDetail(int saleId);

  Future<List<int>> getReceiptPdf(int saleId);
}
