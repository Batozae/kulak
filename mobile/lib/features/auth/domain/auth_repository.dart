import 'user.dart';

/// Kontrak antarmuka repository otentikasi (Dokumen 05 Bagian 2 & Dokumen 02 Bagian 4).
abstract class AuthRepository {
  /// Login pemilik menggunakan email dan password.
  Future<({String token, User user})> loginOwner({
    required String email,
    required String password,
  });

  /// Login kasir menggunakan username dan PIN 6 digit.
  Future<({String token, User user})> loginCashier({
    required String username,
    required String pin,
  });

  /// Mendaftarkan usaha baru dan mengirimkan kode OTP ke email.
  Future<String> registerOwner({
    required String businessName,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  });

  /// Memverifikasi kode OTP email dan mendapatkan token otentikasi.
  Future<({String token, User user})> verifyOtp({
    required String email,
    required String code,
  });

  /// Mengirim ulang kode OTP ke email pendaftaran.
  Future<String> resendOtp({
    required String email,
  });

  /// Memulihkan sesi pengguna dari token lokal via endpoint profil GET /me.
  Future<User?> restoreSession();

  /// Memperbarui PIN kasir (wajib pada kasir baru, atau perubahan berkala).
  Future<void> updatePin({
    required String pin,
    required String pinConfirmation,
    String? currentPin,
  });

  /// Mengeluarkan pengguna dan mencabut token aktif.
  Future<void> logout();
}
