import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/shift/data/shift_api.dart';
import 'package:kulak/features/shift/data/shift_repository_impl.dart';
import 'package:kulak/features/shift/domain/entities/cash_movement_entity.dart';
import 'package:kulak/features/shift/domain/entities/shift_entity.dart';
import 'package:kulak/features/shift/domain/entities/shift_summary_entity.dart';
import 'package:kulak/features/shift/presentation/controllers/current_shift_controller.dart';

class FakeShiftRepository extends ShiftRepositoryImpl {
  FakeShiftRepository() : super(ShiftApi(Dio()));

  ShiftEntity? activeShift;
  final List<CashMovementEntity> movements = [];

  @override
  Future<ShiftEntity?> getCurrentShift() async {
    return activeShift;
  }

  @override
  Future<ShiftEntity> openShift({required int openingCash}) async {
    if (activeShift != null) {
      throw const ConflictException(
        message: 'Kasir sudah memiliki shift yang sedang aktif.',
      );
    }

    final newShift = ShiftEntity(
      id: 101,
      businessId: 1,
      userId: 5,
      openedAt: DateTime.now(),
      openingCash: openingCash,
      status: 'open',
      summary: ShiftSummaryEntity(
        openingCash: openingCash,
        cashSales: 0,
        cashIn: 0,
        cashOut: 0,
        refund: 0,
      ),
    );

    activeShift = newShift;
    return newShift;
  }

  @override
  Future<ShiftEntity> closeCurrentShift({
    required int countedCash,
    String? closeNote,
  }) async {
    if (activeShift == null) {
      throw const ConflictException(
        message: 'Tidak ada shift aktif yang dapat ditutup.',
      );
    }

    final expected =
        activeShift!.openingCash +
        (activeShift!.summary?.cashSales ?? 0) +
        (activeShift!.summary?.cashIn ?? 0) -
        (activeShift!.summary?.cashOut ?? 0);

    final closed = ShiftEntity(
      id: activeShift!.id,
      businessId: activeShift!.businessId,
      userId: activeShift!.userId,
      openedAt: activeShift!.openedAt,
      closedAt: DateTime.now(),
      openingCash: activeShift!.openingCash,
      expectedCash: expected,
      countedCash: countedCash,
      difference: countedCash - expected,
      status: 'closed',
      closedBy: activeShift!.userId,
      closeNote: closeNote,
    );

    activeShift = null;
    return closed;
  }

  @override
  Future<CashMovementEntity> recordCashMovement({
    required String type,
    required int amount,
    required String reason,
  }) async {
    final movement = CashMovementEntity(
      id: movements.length + 1,
      businessId: 1,
      shiftId: activeShift?.id ?? 101,
      type: type,
      amount: amount,
      reason: reason,
      createdAt: DateTime.now(),
    );
    movements.add(movement);

    if (activeShift != null && activeShift!.summary != null) {
      final prev = activeShift!.summary!;
      activeShift = ShiftEntity(
        id: activeShift!.id,
        businessId: activeShift!.businessId,
        userId: activeShift!.userId,
        openedAt: activeShift!.openedAt,
        openingCash: activeShift!.openingCash,
        status: activeShift!.status,
        summary: ShiftSummaryEntity(
          openingCash: prev.openingCash,
          cashSales: prev.cashSales,
          cashIn: type == 'in' ? prev.cashIn + amount : prev.cashIn,
          cashOut: type == 'out' ? prev.cashOut + amount : prev.cashOut,
          refund: prev.refund,
        ),
      );
    }

    return movement;
  }

  @override
  Future<List<CashMovementEntity>> getCashMovements(int shiftId) async {
    return List.from(movements);
  }
}

void main() {
  late FakeShiftRepository fakeRepo;
  ProviderContainer? container;

  setUp(() {
    fakeRepo = FakeShiftRepository();
    container = ProviderContainer(
      overrides: [shiftRepositoryProvider.overrideWithValue(fakeRepo)],
    );
  });

  tearDown(() => container?.dispose());

  group('CurrentShiftController & currentShiftProvider', () {
    test(
      '1. Inisialisasi awal saat belum ada shift terbuka menghasilkan null',
      () async {
        final c = container!;
        final shift = await c.read(currentShiftControllerProvider.future);

        expect(shift, isNull);
        expect(c.read(currentShiftProvider), isNull);
      },
    );

    test(
      '2. openShift berhasil membuka shift dan mengisi currentShiftProvider',
      () async {
        final c = container!;
        final controller = c.read(currentShiftControllerProvider.notifier);
        await c.read(currentShiftControllerProvider.future);

        final opened = await controller.openShift(150000);

        expect(opened.id, 101);
        expect(opened.openingCash, 150000);
        expect(opened.isOpen, isTrue);

        final state = c.read(currentShiftControllerProvider).value;
        expect(state, isNotNull);
        expect(state!.openingCash, 150000);
        expect(c.read(currentShiftProvider)?.id, 101);
      },
    );

    test('3. Buka shift ganda memicu ConflictException 409', () async {
      final c = container!;
      final controller = c.read(currentShiftControllerProvider.notifier);
      await c.read(currentShiftControllerProvider.future);

      await controller.openShift(100000);

      expect(
        () => controller.openShift(100000),
        throwsA(isA<ConflictException>()),
      );
    });

    test('4. recordCashMovement berhasil mencatat mutasi kas dan memperbarui ringkasan', () async {
      final c = container!;
      final controller = c.read(currentShiftControllerProvider.notifier);
      await c.read(currentShiftControllerProvider.future);

      await controller.openShift(100000);
      final movement = await controller.recordCashMovement(
        type: 'in',
        amount: 25000,
        reason: 'Uang kembalian receh',
      );

      expect(movement.amount, 25000);
      expect(movement.isIn, isTrue);

      final state = c.read(currentShiftControllerProvider).value;
      expect(state?.summary?.cashIn, 25000);
    });

    test('5. closeShift (blind close) mengembalikan data rekonsiliasi dan mereset state ke null', () async {
      final c = container!;
      final controller = c.read(currentShiftControllerProvider.notifier);
      await c.read(currentShiftControllerProvider.future);

      await controller.openShift(100000);
      await controller.recordCashMovement(
        type: 'in',
        amount: 50000,
        reason: 'Tambahan modal',
      );

      // Hitung uang fisik 145000 (selisih -5000 dari expected 150000)
      final closed = await controller.closeShift(
        countedCash: 145000,
        closeNote: 'Kurang 5000',
      );

      expect(closed.isClosed, isTrue);
      expect(closed.expectedCash, 150000);
      expect(closed.countedCash, 145000);
      expect(closed.difference, -5000);
      expect(closed.hasDifference, isTrue);

      // State setelah tutup shift kembali null
      expect(c.read(currentShiftControllerProvider).value, isNull);
      expect(c.read(currentShiftProvider), isNull);
    });
  });
}
