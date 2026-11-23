import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/features/shift/data/models/cash_movement_model.dart';
import 'package:kulak/features/shift/data/models/shift_model.dart';
import 'package:kulak/features/shift/data/models/shift_summary_model.dart';

void main() {
  group('ShiftModel & CashMovementModel JSON Mapping', () {
    test('1. Memetakan JSON shift aktif kasir (blind close: tanpa expected_cash & difference)', () {
      final json = {
        'id': 1,
        'business_id': 10,
        'user_id': 5,
        'opened_at': '2026-11-23T08:00:00.000Z',
        'closed_at': null,
        'opening_cash': 100000,
        'status': 'open',
        'closed_by': null,
        'close_note': null,
        'summary': {
          'opening_cash': 100000,
          'cash_sales': 50000,
          'cash_in': 20000,
          'cash_out': 10000,
          'refund': 0,
        },
        'created_at': '2026-11-23T08:00:00.000Z',
        'updated_at': '2026-11-23T08:30:00.000Z',
      };

      final shift = ShiftModel.fromJson(json);

      expect(shift.id, 1);
      expect(shift.businessId, 10);
      expect(shift.userId, 5);
      expect(shift.openingCash, 100000);
      expect(shift.status, 'open');
      expect(shift.isOpen, isTrue);
      expect(shift.isClosed, isFalse);
      expect(shift.expectedCash, isNull);
      expect(shift.countedCash, isNull);
      expect(shift.difference, isNull);
      expect(shift.summary, isNotNull);
      expect(shift.summary!.cashSales, 50000);
      expect(shift.summary!.cashIn, 20000);
      expect(shift.summary!.cashOut, 10000);
      expect(shift.summary!.refund, 0);
      expect(shift.summary!.expectedTotal, 160000);
    });

    test('2. Memetakan JSON shift yang telah ditutup (dengan hasil rekonsiliasi selisih)', () {
      final json = {
        'id': 2,
        'business_id': 10,
        'user_id': 5,
        'opened_at': '2026-11-23T08:00:00.000Z',
        'closed_at': '2026-11-23T16:00:00.000Z',
        'opening_cash': 100000,
        'expected_cash': 250000,
        'counted_cash': 245000,
        'difference': -5000,
        'status': 'closed',
        'closed_by': 5,
        'close_note': 'Kurang Rp 5.000 untuk parkir',
        'created_at': '2026-11-23T08:00:00.000Z',
        'updated_at': '2026-11-23T16:00:00.000Z',
      };

      final shift = ShiftModel.fromJson(json);

      expect(shift.id, 2);
      expect(shift.isClosed, isTrue);
      expect(shift.isOpen, isFalse);
      expect(shift.expectedCash, 250000);
      expect(shift.countedCash, 245000);
      expect(shift.difference, -5000);
      expect(shift.hasDifference, isTrue);
      expect(shift.closeNote, 'Kurang Rp 5.000 untuk parkir');
      expect(shift.statusLabel, 'Ditutup');
    });

    test('3. Memetakan JSON shift yang ditutup paksa oleh pemilik', () {
      final json = {
        'id': 3,
        'business_id': 10,
        'user_id': 6,
        'opened_at': '2026-11-22T08:00:00.000Z',
        'closed_at': '2026-11-22T21:00:00.000Z',
        'opening_cash': 150000,
        'expected_cash': 300000,
        'counted_cash': null,
        'difference': null,
        'status': 'force_closed',
        'closed_by': 1,
        'close_note': 'Kasir lupa menutup shift saat pulang',
        'created_at': '2026-11-22T08:00:00.000Z',
        'updated_at': '2026-11-22T21:00:00.000Z',
      };

      final shift = ShiftModel.fromJson(json);

      expect(shift.id, 3);
      expect(shift.isForceClosed, isTrue);
      expect(shift.isEnded, isTrue);
      expect(shift.closedBy, 1);
      expect(shift.statusLabel, 'Ditutup Paksa');
    });

    test('4. Memetakan JSON CashMovementModel (in, out, sale, refund)', () {
      final inJson = {
        'id': 10,
        'business_id': 10,
        'shift_id': 1,
        'type': 'in',
        'amount': 25000,
        'reason': 'Uang kembalian receh',
        'created_at': '2026-11-23T09:00:00.000Z',
      };
      final outJson = {
        'id': 11,
        'business_id': 10,
        'shift_id': 1,
        'type': 'out',
        'amount': 15000,
        'reason': 'Beli kantong kresek',
        'created_at': '2026-11-23T10:00:00.000Z',
      };

      final inMovement = CashMovementModel.fromJson(inJson);
      final outMovement = CashMovementModel.fromJson(outJson);

      expect(inMovement.isIn, isTrue);
      expect(inMovement.typeLabel, 'Kas Masuk');
      expect(inMovement.amount, 25000);

      expect(outMovement.isOut, isTrue);
      expect(outMovement.typeLabel, 'Kas Keluar');
      expect(outMovement.amount, 15000);
    });

    test('5. Memetakan ShiftSummaryModel toJson dan fromJson', () {
      final model = const ShiftSummaryModel(
        openingCash: 100000,
        cashSales: 75000,
        cashIn: 25000,
        cashOut: 10000,
        refund: 5000,
      );

      final json = model.toJson();
      final fromJson = ShiftSummaryModel.fromJson(json);

      expect(fromJson.openingCash, 100000);
      expect(fromJson.cashSales, 75000);
      expect(fromJson.cashIn, 25000);
      expect(fromJson.cashOut, 10000);
      expect(fromJson.refund, 5000);
      expect(fromJson.expectedTotal, 185000);
    });
  });
}
