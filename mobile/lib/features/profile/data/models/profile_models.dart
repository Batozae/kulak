/// Model profil usaha sesuai BusinessResource.
class BusinessModel {
  final int id;
  final String name;
  final String? address;
  final String? phone;

  const BusinessModel({
    required this.id,
    required this.name,
    this.address,
    this.phone,
  });

  factory BusinessModel.fromJson(Map<String, dynamic> json) {
    return BusinessModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      address: json['address'] as String?,
      phone: json['phone'] as String?,
    );
  }
}

/// Model profil pengguna aktif sesuai UserResource (/me).
class MeProfileModel {
  final int id;
  final int businessId;
  final String role;
  final String name;
  final String? email;
  final String? username;
  final bool isActive;
  final bool mustChangePin;
  final bool hasPin;

  const MeProfileModel({
    required this.id,
    required this.businessId,
    required this.role,
    required this.name,
    this.email,
    this.username,
    required this.isActive,
    required this.mustChangePin,
    required this.hasPin,
  });

  factory MeProfileModel.fromJson(Map<String, dynamic> json) {
    return MeProfileModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      role: json['role'] as String? ?? 'cashier',
      name: json['name'] as String? ?? '',
      email: json['email'] as String?,
      username: json['username'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      mustChangePin: json['must_change_pin'] as bool? ?? false,
      hasPin: json['has_pin'] as bool? ?? false,
    );
  }
}
