import '../../../../core/session/session_provider.dart';
import '../../domain/user.dart';

/// DTO untuk data pengguna dari API backend (UserResource).
class UserDto {
  final int id;
  final int businessId;
  final String role;
  final String name;
  final String? email;
  final String? username;
  final bool isActive;
  final bool mustChangePin;
  final bool hasPin;
  final String? businessName;

  const UserDto({
    required this.id,
    required this.businessId,
    required this.role,
    required this.name,
    this.email,
    this.username,
    this.isActive = true,
    this.mustChangePin = false,
    this.hasPin = false,
    this.businessName,
  });

  factory UserDto.fromJson(Map<String, dynamic> json) {
    String? businessName;
    if (json['business'] is Map<String, dynamic>) {
      businessName = json['business']['name'] as String?;
    }

    return UserDto(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      role: json['role'] as String? ?? 'cashier',
      name: json['name'] as String? ?? '',
      email: json['email'] as String?,
      username: json['username'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      mustChangePin: json['must_change_pin'] as bool? ?? false,
      hasPin: json['has_pin'] as bool? ?? false,
      businessName: businessName,
    );
  }

  User toEntity() {
    return User(
      id: id,
      businessId: businessId,
      role: UserRole.fromString(role) ?? UserRole.cashier,
      name: name,
      email: email,
      username: username,
      isActive: isActive,
      mustChangePin: mustChangePin,
      hasPin: hasPin,
      businessName: businessName,
    );
  }
}
