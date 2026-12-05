import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/session/session_provider.dart';
import '../../approval/presentation/controllers/approval_controller.dart';
import '../../catalog/presentation/controllers/category_controller.dart';
import '../../catalog/presentation/controllers/customer_report_controller.dart';
import '../../catalog/presentation/controllers/product_controller.dart';
import '../../catalog/presentation/controllers/promo_controller.dart';
import '../../catalog/presentation/controllers/supplier_controller.dart';
import '../../employee/presentation/controllers/attendance_controller.dart';
import '../../employee/presentation/controllers/employee_controller.dart';
import '../../notification/presentation/controllers/notification_list_controller.dart';
import '../../prediction/presentation/controllers/prediction_controller.dart';
import '../../profile/presentation/controllers/profile_controller.dart';
import '../../report/presentation/controllers/report_controller.dart';
import '../../shift/presentation/controllers/current_shift_controller.dart';
import '../../shift/presentation/controllers/owner_shift_controller.dart';
import '../../stock/presentation/controllers/purchase_invoice_controller.dart';
import '../../stock/presentation/controllers/stock_controller.dart';
import '../../transaction/presentation/controllers/cart_controller.dart';
import '../../transaction/presentation/controllers/customer_controller.dart';
import '../../transaction/presentation/controllers/pos_catalog_controller.dart';
import '../../transaction/presentation/controllers/sales_history_controller.dart';
import '../data/auth_repository_impl.dart';
import '../domain/user.dart';

/// Pengendali keadaan otentikasi aplikasi Kulak (Fase 5 Modul Auth).
class AuthController extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.restoreSession();

    if (user != null) {
      final token = await ref.read(tokenStorageProvider).read() ?? '';
      ref
          .read(sessionProvider.notifier)
          .setSession(
            SessionState(
              token: token,
              role: user.role,
              mustChangePin: user.mustChangePin,
              userName: user.name,
              businessName: user.businessName,
            ),
          );
    } else {
      ref.read(sessionProvider.notifier).clearSession();
    }

    return user;
  }

  /// Login peran Pemilik via email dan password.
  Future<void> loginOwner(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(authRepositoryProvider)
          .loginOwner(email: email, password: password);

      ref
          .read(sessionProvider.notifier)
          .setSession(
            SessionState(
              token: res.token,
              role: res.user.role,
              mustChangePin: res.user.mustChangePin,
              userName: res.user.name,
              businessName: res.user.businessName,
            ),
          );

      return res.user;
    });
  }

  /// Login peran Kasir via username dan PIN 6 digit.
  Future<void> loginCashier(String username, String pin) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(authRepositoryProvider)
          .loginCashier(username: username, pin: pin);

      ref
          .read(sessionProvider.notifier)
          .setSession(
            SessionState(
              token: res.token,
              role: res.user.role,
              mustChangePin: res.user.mustChangePin,
              userName: res.user.name,
              businessName: res.user.businessName,
            ),
          );

      return res.user;
    });
  }

  /// Mendaftarkan usaha baru (langkah 1 pendaftaran pemilik).
  Future<String> registerOwner({
    required String businessName,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    return await ref
        .read(authRepositoryProvider)
        .registerOwner(
          businessName: businessName,
          name: name,
          email: email,
          password: password,
          passwordConfirmation: passwordConfirmation,
        );
  }

  /// Memverifikasi OTP email (langkah 2 pendaftaran pemilik).
  Future<void> verifyOtp(String email, String code) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(authRepositoryProvider)
          .verifyOtp(email: email, code: code);

      ref
          .read(sessionProvider.notifier)
          .setSession(
            SessionState(
              token: res.token,
              role: res.user.role,
              mustChangePin: res.user.mustChangePin,
              userName: res.user.name,
              businessName: res.user.businessName,
            ),
          );

      return res.user;
    });
  }

  /// Mengirim ulang kode OTP ke email.
  Future<String> resendOtp(String email) async {
    return await ref.read(authRepositoryProvider).resendOtp(email: email);
  }

  /// Memperbarui PIN kasir.
  Future<void> updatePin({
    required String pin,
    required String pinConfirmation,
    String? currentPin,
  }) async {
    final previousUser = state.value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .updatePin(
            pin: pin,
            pinConfirmation: pinConfirmation,
            currentPin: currentPin,
          );

      ref.read(sessionProvider.notifier).updateMustChangePin(false);
      return previousUser?.copyWith(mustChangePin: false);
    });
  }

  /// Mengeluarkan sesi, mencabut token aktif, dan mereset seluruh state per-pengguna.
  Future<void> logout() async {
    state = const AsyncLoading();
    await ref.read(authRepositoryProvider).logout();
    ref.read(sessionProvider.notifier).clearSession();
    _invalidateUserProviders();
    state = const AsyncData(null);
  }

  void _invalidateUserProviders() {
    ref.invalidate(myProfileControllerProvider);
    ref.invalidate(businessControllerProvider);
    ref.invalidate(approvalListControllerProvider);
    ref.invalidate(categoryControllerProvider);
    ref.invalidate(supplierControllerProvider);
    ref.invalidate(productControllerProvider);
    ref.invalidate(promoControllerProvider);
    ref.invalidate(customerReportProvider);
    ref.invalidate(employeeListControllerProvider);
    ref.invalidate(cashierAttendanceControllerProvider);
    ref.invalidate(ownerAttendanceControllerProvider);
    ref.invalidate(ownerCommissionsProvider);
    ref.invalidate(notificationListControllerProvider);
    ref.invalidate(restockPredictionListControllerProvider);
    ref.invalidate(allPredictionListControllerProvider);
    ref.invalidate(predictionSelectionProvider);
    ref.invalidate(vsActualControllerProvider);
    ref.invalidate(voidsReportControllerProvider);
    ref.invalidate(auditLogControllerProvider);
    ref.invalidate(currentShiftControllerProvider);
    ref.invalidate(ownerShiftControllerProvider);
    ref.invalidate(purchaseInvoiceListControllerProvider);
    ref.invalidate(stockMovementsControllerProvider);
    ref.invalidate(stockOpnamesControllerProvider);
    ref.invalidate(cartControllerProvider);
    ref.invalidate(customerControllerProvider);
    ref.invalidate(posCatalogControllerProvider);
    ref.invalidate(salesHistoryControllerProvider);
    ref.invalidate(pendingSalesControllerProvider);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, User?>(
  AuthController.new,
);
