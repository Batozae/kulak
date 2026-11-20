/// Model data Supplier sesuai kontrak SupplierResource di 02_SYSTEM_DESIGN.
class SupplierModel {
  final int id;
  final int businessId;
  final String name;
  final String? phone;
  final int leadTimeDays;
  final String? createdAt;
  final String? updatedAt;

  const SupplierModel({
    required this.id,
    required this.businessId,
    required this.name,
    this.phone,
    this.leadTimeDays = 3,
    this.createdAt,
    this.updatedAt,
  });

  factory SupplierModel.fromJson(Map<String, dynamic> json) {
    return SupplierModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String?,
      leadTimeDays: (json['lead_time_days'] as num?)?.toInt() ?? 3,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'business_id': businessId,
    'name': name,
    'phone': phone,
    'lead_time_days': leadTimeDays,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  SupplierModel copyWith({
    int? id,
    int? businessId,
    String? name,
    String? phone,
    int? leadTimeDays,
    String? createdAt,
    String? updatedAt,
  }) {
    return SupplierModel(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      leadTimeDays: leadTimeDays ?? this.leadTimeDays,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
