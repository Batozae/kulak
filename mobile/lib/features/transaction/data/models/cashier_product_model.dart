import '../../domain/entities/cashier_product.dart';

/// DTO produk kasir yang hanya memetakan 9 field sesuai kontrak 02 §4 & ProductResource.
class CashierProductModel extends CashierProduct {
  const CashierProductModel({
    required super.id,
    super.categoryId,
    super.barcode,
    required super.name,
    required super.sellPrice,
    required super.stockQty,
    required super.unit,
    super.imageUrl,
    super.isActive,
  });

  factory CashierProductModel.fromJson(Map<String, dynamic> json) {
    return CashierProductModel(
      id: (json['id'] as num).toInt(),
      categoryId: (json['category_id'] as num?)?.toInt(),
      barcode: json['barcode'] as String?,
      name: json['name'] as String? ?? '',
      sellPrice: (json['sell_price'] as num?)?.toInt() ?? 0,
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 0,
      unit: json['unit'] as String? ?? 'pcs',
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}
