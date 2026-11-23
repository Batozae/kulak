import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/shift_repository_impl.dart';
import '../../domain/entities/cash_movement_entity.dart';
import '../../domain/entities/shift_entity.dart';

class _MovementsRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final _movementsRevisionProvider =
    NotifierProvider<_MovementsRevisionNotifier, int>(
      _MovementsRevisionNotifier.new,
    );

/// Controller untuk sesi shift aktif kasir saat ini (Dokumen 05 Bagian 2 & 4).
class CurrentShiftController extends AsyncNotifier<ShiftEntity?> {
  @override
  Future<ShiftEntity?> build() async {
    final repo = ref.read(shiftRepositoryProvider);
    return await repo.getCurrentShift();
  }

  /// Memuat ulang data shift aktif
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(shiftRepositoryProvider);
      return await repo.getCurrentShift();
    });
  }

  /// Membuka shift baru dengan modal awal
  Future<ShiftEntity> openShift(int openingCash) async {
    final repo = ref.read(shiftRepositoryProvider);
    final newShift = await repo.openShift(openingCash: openingCash);
    state = AsyncData(newShift);
    ref.read(_movementsRevisionProvider.notifier).bump();
    return newShift;
  }

  /// Menutup shift aktif saat ini (blind close).
  /// Mengembalikan data shift yang telah ditutup (memuat expected_cash, counted_cash, difference).
  Future<ShiftEntity> closeShift({
    required int countedCash,
    String? closeNote,
  }) async {
    final repo = ref.read(shiftRepositoryProvider);
    final closedShift = await repo.closeCurrentShift(
      countedCash: countedCash,
      closeNote: closeNote,
    );
    // Setelah shift ditutup, state shift aktif menjadi null
    state = const AsyncData(null);
    return closedShift;
  }

  /// Mencatat mutasi kas (masuk / keluar) pada shift yang sedang aktif
  Future<CashMovementEntity> recordCashMovement({
    required String type,
    required int amount,
    required String reason,
  }) async {
    final repo = ref.read(shiftRepositoryProvider);
    final movement = await repo.recordCashMovement(
      type: type,
      amount: amount,
      reason: reason,
    );

    // Muat ulang detail shift terkini dan picu pembaruan daftar mutasi
    final updatedShift = await repo.getCurrentShift();
    state = AsyncData(updatedShift);
    ref.read(_movementsRevisionProvider.notifier).bump();

    return movement;
  }
}

final currentShiftControllerProvider =
    AsyncNotifierProvider<CurrentShiftController, ShiftEntity?>(
      CurrentShiftController.new,
    );

/// Provider penanda shift aktif yang dapat dipakai modul Transaksi (null bila tidak ada shift terbuka).
final currentShiftProvider = Provider<ShiftEntity?>((ref) {
  return ref.watch(currentShiftControllerProvider).value;
});

/// Provider daftar mutasi kas pada shift aktif saat ini.
final currentShiftMovementsProvider =
    FutureProvider.autoDispose<List<CashMovementEntity>>((ref) async {
      final currentShift = ref.watch(currentShiftProvider);
      ref.watch(_movementsRevisionProvider);
      if (currentShift == null) return const [];
      final repo = ref.watch(shiftRepositoryProvider);
      return await repo.getCashMovements(currentShift.id);
    });
