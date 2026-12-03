/// Model data promo sesuai PromoResource (02 §4).
class PromoModel {
  final int id;
  final int businessId;
  final String name;
  final String type; // 'percent' | 'nominal'
  final String scope; // 'product' | 'transaction'
  final int? productId;
  final int value;
  final int? minPurchase;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PromoModel({
    required this.id,
    required this.businessId,
    required this.name,
    required this.type,
    required this.scope,
    this.productId,
    required this.value,
    this.minPurchase,
    this.startsAt,
    this.endsAt,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  bool get isPercent => type == 'percent';
  bool get isProductScope => scope == 'product';

  factory PromoModel.fromJson(Map<String, dynamic> json) {
    return PromoModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? 'nominal',
      scope: json['scope'] as String? ?? 'transaction',
      productId: (json['product_id'] as num?)?.toInt(),
      value: (json['value'] as num?)?.toInt() ?? 0,
      minPurchase: (json['min_purchase'] as num?)?.toInt(),
      startsAt: json['starts_at'] != null
          ? DateTime.tryParse(json['starts_at'] as String)
          : null,
      endsAt: json['ends_at'] != null
          ? DateTime.tryParse(json['ends_at'] as String)
          : null,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}
