import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Peran pengguna sesuai skema 02_SYSTEM_DESIGN.
enum UserRole {
  owner('owner'),
  cashier('cashier');

  final String value;
  const UserRole(this.value);

  static UserRole? fromString(String? role) {
    if (role == null) return null;
    return switch (role.toLowerCase().trim()) {
      'owner' => UserRole.owner,
      'cashier' => UserRole.cashier,
      _ => null,
    };
  }
}

/// Keadaan sesi aktif aplikasi Kulak (sumber tunggal otentikasi untuk router).
class SessionState {
  final String token;
  final UserRole role;
  final bool mustChangePin;
  final String? userName;
  final String? businessName;

  const SessionState({
    required this.token,
    required this.role,
    this.mustChangePin = false,
    this.userName,
    this.businessName,
  });

  bool get isOwner => role == UserRole.owner;
  bool get isCashier => role == UserRole.cashier;

  SessionState copyWith({
    String? token,
    UserRole? role,
    bool? mustChangePin,
    String? userName,
    String? businessName,
  }) {
    return SessionState(
      token: token ?? this.token,
      role: role ?? this.role,
      mustChangePin: mustChangePin ?? this.mustChangePin,
      userName: userName ?? this.userName,
      businessName: businessName ?? this.businessName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionState &&
          runtimeType == other.runtimeType &&
          token == other.token &&
          role == other.role &&
          mustChangePin == other.mustChangePin &&
          userName == other.userName &&
          businessName == other.businessName;

  @override
  int get hashCode =>
      token.hashCode ^
      role.hashCode ^
      mustChangePin.hashCode ^
      userName.hashCode ^
      businessName.hashCode;
}

/// Notifier pengelola status sesi aktif.
class SessionNotifier extends Notifier<SessionState?> {
  @override
  SessionState? build() => null;

  void setSession(SessionState session) {
    state = session;
  }

  void updateMustChangePin(bool mustChangePin) {
    if (state != null) {
      state = state!.copyWith(mustChangePin: mustChangePin);
    }
  }

  void clearSession() {
    state = null;
  }
}

/// Provider sumber kebenaran tunggal untuk status sesi aplikasi.
final sessionProvider = NotifierProvider<SessionNotifier, SessionState?>(
  SessionNotifier.new,
);
