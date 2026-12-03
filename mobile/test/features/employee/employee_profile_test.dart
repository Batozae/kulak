import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/employee/data/employee_api.dart';
import 'package:kulak/features/employee/data/employee_repository.dart';
import 'package:kulak/features/employee/data/models/employee_models.dart';
import 'package:kulak/features/employee/presentation/controllers/employee_controller.dart';
import 'package:kulak/features/profile/data/models/profile_models.dart';

class FakeEmployeeRepository extends EmployeeRepository {
  FakeEmployeeRepository() : super(EmployeeApi(Dio()));

  bool throw422OnCreate = false;
  int? lastPayCashierId;
  int? lastHourlyRate;
  double? lastCommissionPct;
  String? lastEffectiveFrom;

  @override
  Future<List<CashierModel>> getCashiers() async => const [];

  @override
  Future<CreateCashierResult> createCashier({
    required String name,
    required String username,
  }) async {
    if (throw422OnCreate) {
      throw const ValidationException(
        message: 'Data kasir tidak valid.',
        fieldErrors: {
          'username': [
            'Username hanya boleh huruf kecil, angka, titik, atau garis bawah.',
          ],
        },
      );
    }
    return CreateCashierResult(
      cashier: CashierModel(
        id: 12,
        businessId: 1,
        role: 'cashier',
        name: name,
        username: username,
        isActive: true,
        mustChangePin: true,
        hasPin: true,
      ),
      tempPin: '654321',
    );
  }

  @override
  Future<CashierPaySettingModel> updatePaySetting(
    int id, {
    required int hourlyRate,
    required double commissionPct,
    String? effectiveFrom,
  }) async {
    lastPayCashierId = id;
    lastHourlyRate = hourlyRate;
    lastCommissionPct = commissionPct;
    lastEffectiveFrom = effectiveFrom;
    return CashierPaySettingModel(
      id: 3,
      userId: id,
      businessId: 1,
      hourlyRate: hourlyRate,
      commissionPct: commissionPct,
      effectiveFrom: effectiveFrom != null
          ? DateTime.tryParse(effectiveFrom)
          : null,
    );
  }
}

void main() {
  test(
    'parsing CashierModel, CashierPaySettingModel, dan BusinessModel dari JSON',
    () {
      final cashier = CashierModel.fromJson({
        'id': 5,
        'business_id': 1,
        'role': 'cashier',
        'name': 'Budi',
        'username': 'budi.kasir',
        'is_active': true,
        'must_change_pin': false,
        'has_pin': true,
      });
      expect(cashier.id, 5);
      expect(cashier.username, 'budi.kasir');
      expect(cashier.isActive, isTrue);

      final pay = CashierPaySettingModel.fromJson({
        'id': 8,
        'user_id': 5,
        'business_id': 1,
        'hourly_rate': 15000,
        'commission_pct': 2.5,
        'effective_from': '2026-12-01T00:00:00Z',
      });
      expect(pay.hourlyRate, 15000);
      expect(pay.commissionPct, 2.5);
      expect(pay.effectiveFrom, isNotNull);

      final business = BusinessModel.fromJson({
        'id': 1,
        'name': 'Toko Berkah',
        'address': 'Jl. Merdeka 1',
        'phone': '081234567890',
      });
      expect(business.name, 'Toko Berkah');
      expect(business.address, 'Jl. Merdeka 1');
    },
  );

  test('createCashier melempar 422 per field dan PIN sementara hanya tersedia sekali di state', () async {
    final repo = FakeEmployeeRepository()..throw422OnCreate = true;
    final container = ProviderContainer(
      overrides: [employeeRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(employeeListControllerProvider.future);
    final notifier = container.read(employeeListControllerProvider.notifier);

    // 1. Galat 422 per field
    await expectLater(
      notifier.createCashier(name: 'Budi', username: 'Budi!'),
      throwsA(
        isA<ValidationException>().having(
          (e) => e.firstErrorFor('username'),
          'username error',
          isNotNull,
        ),
      ),
    );

    // 2. Sukses: PIN sementara tersedia sementara di state lalu terhapus oleh clearTempPin
    repo.throw422OnCreate = false;
    final pin = await notifier.createCashier(
      name: 'Budi',
      username: 'budi.kasir',
    );
    expect(pin, '654321');
    expect(
      container.read(employeeListControllerProvider).value!.lastTempPin,
      '654321',
    );

    notifier.clearTempPin();
    expect(
      container.read(employeeListControllerProvider).value!.lastTempPin,
      isNull,
    );
  });

  test('updatePaySetting memanggil PUT dengan body yang benar', () async {
    final repo = FakeEmployeeRepository();
    final container = ProviderContainer(
      overrides: [employeeRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container
        .read(paySettingActionControllerProvider.notifier)
        .updatePaySetting(
          5,
          hourlyRate: 20000,
          commissionPct: 1.5,
          effectiveFrom: '2026-12-01',
        );

    expect(repo.lastPayCashierId, 5);
    expect(repo.lastHourlyRate, 20000);
    expect(repo.lastCommissionPct, 1.5);
    expect(repo.lastEffectiveFrom, '2026-12-01');
  });
}
