import '../entities/cash_movement_entity.dart';
import '../entities/shift_entity.dart';

/// Kontrak abstraksi repositori untuk modul shift (Dokumen 05 Bagian 2).
abstract class ShiftRepository {
  /// Membuka shift baru dengan modal awal (hanya kasir)
  Future<ShiftEntity> openShift({required int openingCash});

  /// Mengambil shift aktif milik kasir saat ini (null jika tidak ada shift terbuka)
  Future<ShiftEntity?> getCurrentShift();

  /// Menutup shift aktif saat ini (blind close)
  Future<ShiftEntity> closeCurrentShift({
    required int countedCash,
    String? closeNote,
  });

  /// Menutup paksa shift terbuka (hanya pemilik)
  Future<ShiftEntity> forceCloseShift(
    int id, {
    required String closeNote,
    int? countedCash,
  });

  /// Mencatat mutasi kas masuk / keluar pada shift aktif
  Future<CashMovementEntity> recordCashMovement({
    required String type,
    required int amount,
    required String reason,
  });

  /// Mengambil daftar riwayat shift dengan filter dan paginasi
  Future<({List<ShiftEntity> items, int currentPage, int lastPage, int total})>
  getShifts({
    int? userId,
    String? status,
    String? from,
    String? to,
    int page = 1,
    int perPage = 15,
  });

  /// Mengambil detail satu shift berdasarkan ID
  Future<ShiftEntity> getShiftDetail(int id);

  /// Mengambil daftar mutasi kas untuk satu shift tertentu
  Future<List<CashMovementEntity>> getCashMovements(int shiftId);
}
