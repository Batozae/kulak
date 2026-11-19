import '../../../core/session/session_provider.dart';

/// Entitas domain pengguna aplikasi Kulak (Dokumen 02_SYSTEM_DESIGN Bagian 2 & 4).
class User {
  final int id;
  final int businessId;
  final UserRole role;
  final String name;
  final String? email;
  final String? username;
  final bool isActive;
  final bool mustChangePin;
  final bool hasPin;
  final String? businessName;

  const User({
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

  bool get isOwner => role == UserRole.owner;
  bool get isCashier => role == UserRole.cashier;

  User copyWith({
    int? id,
    int? businessId,
    UserRole? role,
    String? name,
    String? email,
    String? username,
    bool? isActive,
    bool? mustChangePin,
    bool? hasPin,
    String? businessName,
  }) {
    return User(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      role: role ?? this.role,
      name: name ?? this.name,
      email: email ?? this.email,
      username: username ?? this.username,
      isActive: isActive ?? this.isActive,
      mustChangePin: mustChangePin ?? this.mustChangePin,
      hasPin: hasPin ?? this.hasPin,
      businessName: businessName ?? this.businessName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          businessId == other.businessId &&
          role == other.role &&
          name == other.name &&
          email == other.email &&
          username == other.username &&
          isActive == other.isActive &&
          mustChangePin == other.mustChangePin &&
          hasPin == other.hasPin &&
          businessName == other.businessName;

  @override
  int get hashCode =>
      id.hashCode ^
      businessId.hashCode ^
      role.hashCode ^
      name.hashCode ^
      email.hashCode ^
      username.hashCode ^
      isActive.hashCode ^
      mustChangePin.hashCode ^
      hasPin.hashCode ^
      businessName.hashCode;
}
