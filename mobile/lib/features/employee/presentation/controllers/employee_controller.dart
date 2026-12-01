import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/employee_repository.dart';
import '../../data/models/employee_models.dart';

/// State daftar kasir dengan PIN sementara sekali tampil (dihapus setelah dialog ditutup).
class EmployeeListState {
  final List<CashierModel> cashiers;
  final String? lastTempPin;

  const EmployeeListState({
    this.cashiers = const [],
    this.lastTempPin,
  });

  EmployeeListState copyWith({
    List<CashierModel>? cashiers,
    String? lastTempPin,
    bool clearTempPin = false,
  }) {
    return EmployeeListState(
      cashiers: cashiers ?? this.cashiers,
      lastTempPin: clearTempPin ? null : (lastTempPin ?? this.lastTempPin),
    );
  }
}

class EmployeeListController extends AsyncNotifier<EmployeeListState> {
  @override
  Future<EmployeeListState> build() async {
    final cashiers = await ref.read(employeeRepositoryProvider).getCashiers();
    return EmployeeListState(cashiers: cashiers);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final cashiers = await ref.read(employeeRepositoryProvider).getCashiers();
      return EmployeeListState(cashiers: cashiers);
    });
  }

  Future<String> createCashier({
    required String name,
    required String username,
  }) async {
    final result = await ref
        .read(employeeRepositoryProvider)
        .createCashier(name: name, username: username);
    final current = state.value ?? const EmployeeListState();
    state = AsyncData(
      current.copyWith(
        cashiers: [...current.cashiers, result.cashier],
        lastTempPin: result.tempPin,
      ),
    );
    return result.tempPin;
  }

  Future<CashierModel> updateCashier(
    int id, {
    String? name,
    bool? isActive,
  }) async {
    final updated = await ref
        .read(employeeRepositoryProvider)
        .updateCashier(id, name: name, isActive: isActive);
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          cashiers: current.cashiers
              .map((c) => c.id == id ? updated : c)
              .toList(),
        ),
      );
    }
    return updated;
  }

  Future<String> resetPin(int id) async {
    final tempPin = await ref.read(employeeRepositoryProvider).resetPin(id);
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(lastTempPin: tempPin));
    }
    return tempPin;
  }

  /// Menghapus PIN sementara dari memori state setelah dialog ditutup.
  void clearTempPin() {
    final current = state.value;
    if (current != null && current.lastTempPin != null) {
      state = AsyncData(current.copyWith(clearTempPin: true));
    }
  }
}

final employeeListControllerProvider =
    AsyncNotifierProvider<EmployeeListController, EmployeeListState>(
      EmployeeListController.new,
    );

/// Provider tarif upah berlaku per kasir (GET /cashiers/{id}/pay-setting).
final cashierPaySettingProvider = FutureProvider.autoDispose
    .family<CashierPaySettingModel?, int>((ref, cashierId) async {
      return ref.watch(employeeRepositoryProvider).getPaySetting(cashierId);
    });

/// Controller aksi pembaruan tarif upah kasir.
class PaySettingActionController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<CashierPaySettingModel> updatePaySetting(
    int cashierId, {
    required int hourlyRate,
    required double commissionPct,
    String? effectiveFrom,
  }) async {
    state = const AsyncLoading();
    try {
      final updated = await ref
          .read(employeeRepositoryProvider)
          .updatePaySetting(
            cashierId,
            hourlyRate: hourlyRate,
            commissionPct: commissionPct,
            effectiveFrom: effectiveFrom,
          );
      ref.invalidate(cashierPaySettingProvider(cashierId));
      state = const AsyncData(null);
      return updated;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final paySettingActionControllerProvider =
    NotifierProvider<PaySettingActionController, AsyncValue<void>>(
      PaySettingActionController.new,
    );
