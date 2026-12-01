import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/employee/data/employee_api.dart';
import 'package:kulak/features/employee/data/employee_repository.dart';
import 'package:kulak/features/employee/data/models/employee_models.dart';
import 'package:kulak/features/employee/presentation/controllers/attendance_controller.dart';
import 'package:kulak/features/employee/presentation/widgets/owner_commissions_tab.dart';

class _FakeAttendanceRepository extends EmployeeRepository {
  _FakeAttendanceRepository() : super(EmployeeApi(Dio()));

  bool throw409OnClockIn = false;
  List<AttendanceModel> initialHistory = const [];
  AttendanceModel? clockInResult;
  AttendanceModel? clockOutResult;
  CommissionsReportModel? commissionsReport;

  @override
  Future<List<CashierModel>> getCashiers() async => const [];

  @override
  Future<AttendancePageModel> getAttendances({
    String? from,
    String? to,
    int? userId,
    int page = 1,
  }) async {
    return AttendancePageModel(
      items: initialHistory,
      currentPage: 1,
      lastPage: 1,
      total: initialHistory.length,
    );
  }

  @override
  Future<AttendanceModel> clockIn({String? note}) async {
    if (throw409OnClockIn) {
      throw const ConflictException(
        message: 'Anda sudah absen masuk dan belum absen pulang.',
      );
    }
    return clockInResult ??
        AttendanceModel(
          id: 99,
          userId: 5,
          userName: 'Budi',
          clockIn: DateTime.parse('2026-12-01T08:00:00+07:00'),
        );
  }

  @override
  Future<AttendanceModel> clockOut() async {
    return clockOutResult ??
        AttendanceModel(
          id: 99,
          userId: 5,
          userName: 'Budi',
          clockIn: DateTime.parse('2026-12-01T08:00:00+07:00'),
          clockOut: DateTime.parse('2026-12-01T17:00:00+07:00'),
          durationMinutes: 540,
        );
  }

  @override
  Future<CommissionsReportModel> getCommissionsReport({
    String? from,
    String? to,
    int? userId,
  }) async {
    return commissionsReport ??
        const CommissionsReportModel(items: [], totalPayAll: 0);
  }
}

void main() {
  group('Attendance & Commission models JSON parsing', () {
    test('parses AttendancePageModel and AttendanceModel', () {
      final page = AttendancePageModel.fromJson({
        'data': [
          {
            'id': 1,
            'user': {'id': 7, 'name': 'Siti'},
            'clock_in': '2026-12-01T08:00:00+07:00',
            'clock_out': null,
            'duration_minutes': null,
            'note': 'Shift pagi',
          },
        ],
        'meta': {
          'current_page': 1,
          'last_page': 2,
          'total': 15,
          'from': '2026-11-01',
          'to': '2026-12-01',
        },
      });

      expect(page.items, hasLength(1));
      expect(page.items.first.isOpen, isTrue);
      expect(page.items.first.userName, 'Siti');
      expect(page.items.first.note, 'Shift pagi');
      expect(page.lastPage, 2);
      expect(page.total, 15);
    });

    test('parses AttendanceReportItemModel', () {
      final item = AttendanceReportItemModel.fromJson({
        'user': {'id': 7, 'name': 'Siti'},
        'days_present': 12,
        'total_minutes': 5400,
        'open_count': 1,
      });

      expect(item.userId, 7);
      expect(item.userName, 'Siti');
      expect(item.daysPresent, 12);
      expect(item.totalMinutes, 5400);
      expect(item.openCount, 1);
    });

    test('parses CommissionsReportModel and detects no_pay_setting', () {
      final report = CommissionsReportModel.fromJson({
        'data': [
          {
            'user': {'id': 7, 'name': 'Siti'},
            'shifts': 2,
            'hours': 16.5,
            'omzet': 2500000,
            'wage': 0,
            'commission': 0,
            'total_pay': 0,
            'rows': [
              {
                'shift_id': 10,
                'opened_at': '2026-12-01T08:00:00+07:00',
                'closed_at': '2026-12-01T16:30:00+07:00',
                'hours': 8.5,
                'hourly_rate': 0,
                'commission_pct': 0,
                'omzet': 1200000,
                'wage': 0,
                'commission': 0,
                'total_pay': 0,
                'no_pay_setting': true,
              },
            ],
          },
        ],
        'meta': {'from': '2026-11-01', 'to': '2026-12-01', 'total_pay_all': 0},
      });

      expect(report.items, hasLength(1));
      expect(report.items.first.hasNoPaySetting, isTrue);
      expect(report.items.first.omzet, 2500000);
      expect(report.totalPayAll, 0);
    });
  });

  group('CashierAttendanceController', () {
    test('clockIn success adds open attendance, clockOut closes it', () async {
      final repo = _FakeAttendanceRepository();
      final container = ProviderContainer(
        overrides: [employeeRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final initial = await container.read(
        cashierAttendanceControllerProvider.future,
      );
      expect(initial.openAttendance, isNull);

      final errIn = await container
          .read(cashierAttendanceControllerProvider.notifier)
          .clockIn();
      expect(errIn, isNull);

      final afterIn = container
          .read(cashierAttendanceControllerProvider)
          .value!;
      expect(afterIn.openAttendance, isNotNull);
      expect(afterIn.openAttendance!.id, 99);

      final errOut = await container
          .read(cashierAttendanceControllerProvider.notifier)
          .clockOut();
      expect(errOut, isNull);

      final afterOut = container
          .read(cashierAttendanceControllerProvider)
          .value!;
      expect(afterOut.openAttendance, isNull);
      expect(afterOut.history.first.durationMinutes, 540);
    });

    test('clockIn 409 conflict surfaces clear message in state', () async {
      final repo = _FakeAttendanceRepository()..throw409OnClockIn = true;
      final container = ProviderContainer(
        overrides: [employeeRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(cashierAttendanceControllerProvider.future);

      final err = await container
          .read(cashierAttendanceControllerProvider.notifier)
          .clockIn();
      expect(err, 'Anda sudah absen masuk dan belum absen pulang.');
      final state = container.read(cashierAttendanceControllerProvider).value!;
      expect(state.actionError, err);
    });
  });

  group('OwnerCommissionsTab', () {
    testWidgets(
      'displays Tarif belum diatur badge when no_pay_setting is true',
      (tester) async {
        final repo = _FakeAttendanceRepository()
          ..commissionsReport = const CommissionsReportModel(
            totalPayAll: 0,
            items: [
              CommissionUserReportModel(
                userId: 7,
                userName: 'Siti',
                shifts: 1,
                hours: 8.0,
                omzet: 1000000,
                wage: 0,
                commission: 0,
                totalPay: 0,
                rows: [
                  CommissionShiftRowModel(
                    shiftId: 10,
                    hours: 8.0,
                    hourlyRate: 0,
                    commissionPct: 0,
                    omzet: 1000000,
                    wage: 0,
                    commission: 0,
                    totalPay: 0,
                    noPaySetting: true,
                  ),
                ],
              ),
            ],
          );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [employeeRepositoryProvider.overrideWithValue(repo)],
            child: const MaterialApp(
              home: Scaffold(body: OwnerCommissionsTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tarif belum diatur'), findsOneWidget);
        expect(find.text('Atur tarif kasir'), findsOneWidget);
        expect(
          find.text('Estimasi dari shift, bukan slip gaji.'),
          findsOneWidget,
        );
      },
    );
  });

  group('EmployeeApi query parameters', () {
    test('getAttendances omits null and empty query params', () async {
      Map<String, dynamic>? capturedQuery;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              capturedQuery = Map<String, dynamic>.from(
                options.queryParameters,
              );
              handler.resolve(
                Response<dynamic>(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'data': <dynamic>[],
                    'meta': {'current_page': 1, 'last_page': 1, 'total': 0},
                  },
                ),
              );
            },
          ),
        );

      final api = EmployeeApi(dio);
      final res = await api.getAttendances(page: 1, from: '', to: null);

      expect(res.items, isEmpty);
      expect(capturedQuery, equals({'page': 1}));
      expect(capturedQuery!.containsKey('user_id'), isFalse);
      expect(capturedQuery!.containsKey('from'), isFalse);
      expect(capturedQuery!.containsKey('to'), isFalse);
    });
  });
}
