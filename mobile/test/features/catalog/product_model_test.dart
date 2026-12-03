import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/features/catalog/data/models/product_model.dart';

void main() {
  group('ProductModel JSON Mapping', () {
    test('1. Memetakan JSON lengkap dengan benar', () {
      final json = {
        'id': 101,
        'business_id': 1,
        'category_id': 5,
        'supplier_id': 12,
        'barcode': '8991234567890',
        'name': 'Kopi Susu Gula Aren 250ml',
        'sell_price': 15000,
        'avg_cost': 9500,
        'stock_qty': 24,
        'unit': 'botol',
        'min_stock': 10,
        'target_cover_days': 7,
        'first_stocked_at': '2026-11-01T08:00:00Z',
        'image_url': 'https://example.com/api/media/products/1/kopi.jpg',
        'is_active': true,
        'created_at': '2026-11-01T08:00:00Z',
        'updated_at': '2026-11-15T10:30:00Z',
      };

      final product = ProductModel.fromJson(json);

      expect(product.id, 101);
      expect(product.businessId, 1);
      expect(product.categoryId, 5);
      expect(product.supplierId, 12);
      expect(product.barcode, '8991234567890');
      expect(product.name, 'Kopi Susu Gula Aren 250ml');
      expect(product.sellPrice, 15000);
      expect(product.avgCost, 9500);
      expect(product.stockQty, 24);
      expect(product.unit, 'botol');
      expect(product.minStock, 10);
      expect(product.targetCoverDays, 7);
      expect(product.firstStockedAt, '2026-11-01T08:00:00Z');
      expect(
        product.imageUrl,
        'https://example.com/api/media/products/1/kopi.jpg',
      );
      expect(product.isActive, isTrue);
      expect(product.isLowStock, isFalse);
      expect(product.isOutOfStock, isFalse);
    });

    test(
      '2. Memetakan JSON dengan field opsional bernilai null atau tidak ada',
      () {
        final json = {
          'id': 102,
          'category_id': 3,
          'name': 'Roti Tawar',
          'sell_price': 12000,
          // supplier_id, barcode, avg_cost, min_stock, target_cover_days, image_url absen/null
        };

        final product = ProductModel.fromJson(json);

        expect(product.id, 102);
        expect(product.businessId, 0);
        expect(product.categoryId, 3);
        expect(product.supplierId, isNull);
        expect(product.barcode, isNull);
        expect(product.name, 'Roti Tawar');
        expect(product.sellPrice, 12000);
        expect(product.avgCost, isNull);
        expect(product.stockQty, 0); // default 0
        expect(product.unit, 'pcs'); // default 'pcs'
        expect(product.minStock, isNull);
        expect(product.targetCoverDays, isNull);
        expect(product.imageUrl, isNull);
        expect(product.isActive, isTrue);
        expect(
          product.isLowStock,
          isFalse,
        ); // minStock null -> isLowStock false
        expect(
          product.isOutOfStock,
          isTrue,
        ); // stockQty = 0 -> isOutOfStock true
      },
    );

    test('3. Logika isLowStock dan isOutOfStock berfungsi tepat', () {
      const pLow = ProductModel(
        id: 1,
        businessId: 1,
        categoryId: 1,
        name: 'Item Menipis',
        sellPrice: 5000,
        stockQty: 5,
        minStock: 5,
      );
      expect(pLow.isLowStock, isTrue);
      expect(pLow.isOutOfStock, isFalse);

      const pOut = ProductModel(
        id: 2,
        businessId: 1,
        categoryId: 1,
        name: 'Item Habis',
        sellPrice: 5000,
        stockQty: 0,
        minStock: 10,
      );
      expect(pOut.isLowStock, isTrue);
      expect(pOut.isOutOfStock, isTrue);

      const pSafe = ProductModel(
        id: 3,
        businessId: 1,
        categoryId: 1,
        name: 'Item Aman',
        sellPrice: 5000,
        stockQty: 15,
        minStock: 10,
      );
      expect(pSafe.isLowStock, isFalse);
      expect(pSafe.isOutOfStock, isFalse);
    });
  });
}
