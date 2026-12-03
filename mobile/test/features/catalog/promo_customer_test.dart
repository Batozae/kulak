import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/catalog/data/catalog_api.dart';
import 'package:kulak/features/catalog/data/catalog_repository.dart';
import 'package:kulak/features/catalog/data/models/customer_report_model.dart';
import 'package:kulak/features/catalog/data/models/promo_model.dart';
import 'package:kulak/features/catalog/presentation/controllers/customer_report_controller.dart';
import 'package:kulak/features/catalog/presentation/controllers/promo_controller.dart';
import 'package:kulak/features/transaction/data/models/customer_model.dart';

class _FakeCatalogRepository extends CatalogRepository {
  _FakeCatalogRepository() : super(CatalogApi(Dio()));

  bool throw422OnCreatePromo = false;
  int getPromosCalls = 0;
  int? deletedPromoId;
  String? lastCustomersReportSort;
  List<PromoModel> promos = const [
    PromoModel(
      id: 1,
      businessId: 1,
      name: 'Diskon Akhir Pekan',
      type: 'percent',
      scope: 'transaction',
      value: 10,
      isActive: true,
    ),
  ];

  @override
  Future<List<PromoModel>> getPromos() async {
    getPromosCalls++;
    return promos;
  }

  @override
  Future<PromoModel> createPromo(Map<String, dynamic> data) async {
    if (throw422OnCreatePromo) {
      throw const ValidationException(
        message: 'Data promo tidak valid.',
        fieldErrors: {
          'name': ['Nama promo wajib diisi.'],
          'value': ['Nilai diskon persen harus antara 1 sampai 100.'],
        },
      );
    }
    return PromoModel(
      id: 2,
      businessId: 1,
      name: data['name'] as String,
      type: data['type'] as String,
      scope: data['scope'] as String,
      productId: data['product_id'] as int?,
      value: data['value'] as int,
      minPurchase: data['min_purchase'] as int?,
      isActive: data['is_active'] as bool? ?? true,
    );
  }

  @override
  Future<PromoModel> deletePromo(int id) async {
    deletedPromoId = id;
    promos = promos
        .map(
          (p) => p.id == id
              ? PromoModel(
                  id: p.id,
                  businessId: p.businessId,
                  name: p.name,
                  type: p.type,
                  scope: p.scope,
                  productId: p.productId,
                  value: p.value,
                  minPurchase: p.minPurchase,
                  isActive: false,
                )
              : p,
        )
        .toList();
    return promos.firstWhere((p) => p.id == id);
  }

  @override
  Future<CustomersReportModel> getCustomersReport({
    String? from,
    String? to,
    String sort = 'spend',
    int limit = 50,
  }) async {
    lastCustomersReportSort = sort;
    return CustomersReportModel(
      items: const [
        CustomerReportRowModel(
          customerId: 1,
          name: 'Andi',
          phone: '081234567890',
          transactions: 4,
          netSpend: 250000,
          avgBasket: 62500,
        ),
      ],
      summary: const CustomerReportSummaryModel(
        newCustomers: 1,
        customerTransactionsPct: 50.0,
        totalTransactions: 8,
        customerTransactions: 4,
      ),
      sort: sort,
      limit: limit,
      from: from,
      to: to,
    );
  }
}

void main() {
  group('Promo, Customer, and CustomerReport JSON parsing', () {
    test('parses PromoModel from PromoResource JSON', () {
      final promo = PromoModel.fromJson({
        'id': 11,
        'business_id': 2,
        'name': 'Diskon Kopi',
        'type': 'percent',
        'scope': 'product',
        'product_id': 5,
        'value': 15,
        'min_purchase': 20000,
        'starts_at': '2026-12-01T00:00:00.000000Z',
        'ends_at': '2026-12-31T23:59:59.000000Z',
        'is_active': true,
      });

      expect(promo.id, 11);
      expect(promo.isPercent, isTrue);
      expect(promo.isProductScope, isTrue);
      expect(promo.productId, 5);
      expect(promo.minPurchase, 20000);
      expect(promo.startsAt, isNotNull);
      expect(promo.endsAt, isNotNull);
      expect(promo.isActive, isTrue);
    });

    test('parses CustomerModel from CustomerResource JSON', () {
      final customer = CustomerModel.fromJson({
        'id': 3,
        'business_id': 1,
        'name': 'Budi',
        'phone': '08123456789',
      });

      expect(customer.id, 3);
      expect(customer.name, 'Budi');
      expect(customer.phone, '08123456789');
    });

    test('parses CustomersReportModel from GET /reports/customers JSON', () {
      final report = CustomersReportModel.fromJson({
        'data': [
          {
            'customer_id': 8,
            'name': 'Citra',
            'phone': '08987654321',
            'transactions': 6,
            'net_spend': 450000,
            'avg_basket': 75000,
            'last_purchase_at': '2026-12-01T10:00:00.000000Z',
          },
        ],
        'meta': {
          'summary': {
            'new_customers': 2,
            'customer_transactions_pct': 60.5,
            'total_transactions': 10,
            'customer_transactions': 6,
          },
          'sort': 'transactions',
          'limit': 20,
          'from': '2026-11-01',
          'to': '2026-12-01',
          'total': 1,
        },
      });

      expect(report.items, hasLength(1));
      expect(report.items.first.name, 'Citra');
      expect(report.items.first.transactions, 6);
      expect(report.items.first.netSpend, 450000);
      expect(report.summary.newCustomers, 2);
      expect(report.summary.customerTransactionsPct, 60.5);
      expect(report.sort, 'transactions');
    });
  });

  group('Promo controllers', () {
    test('PromoFormController maps 422 validation errors per field', () async {
      final repo = _FakeCatalogRepository()..throw422OnCreatePromo = true;
      final container = ProviderContainer(
        overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ok = await container
          .read(promoFormControllerProvider.notifier)
          .submit(
            name: '',
            type: 'percent',
            scope: 'transaction',
            value: 150,
            isActive: true,
          );

      expect(ok, isFalse);
      final state = container.read(promoFormControllerProvider);
      expect(state.isSubmitting, isFalse);
      expect(state.fieldErrors['name'], 'Nama promo wajib diisi.');
      expect(
        state.fieldErrors['value'],
        'Nilai diskon persen harus antara 1 sampai 100.',
      );
    });

    test('deactivatePromo calls DELETE and reloads promo list', () async {
      final repo = _FakeCatalogRepository();
      final container = ProviderContainer(
        overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final initial = await container.read(promoControllerProvider.future);
      expect(initial.first.isActive, isTrue);
      expect(repo.getPromosCalls, 1);

      await container.read(promoControllerProvider.notifier).deactivatePromo(1);

      expect(repo.deletedPromoId, 1);
      expect(repo.getPromosCalls, 2);
      final updated = container.read(promoControllerProvider).value!;
      expect(updated.first.isActive, isFalse);
    });
  });

  group('Customer report sorting', () {
    test(
      'changing sort to transactions passes sort=transactions to repository',
      () async {
        final repo = _FakeCatalogRepository();
        final container = ProviderContainer(
          overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);

        await container.read(customerReportProvider.future);
        expect(repo.lastCustomersReportSort, 'spend');

        container
            .read(customerReportSortProvider.notifier)
            .setSort('transactions');
        final res = await container.read(customerReportProvider.future);

        expect(repo.lastCustomersReportSort, 'transactions');
        expect(res.sort, 'transactions');
      },
    );
  });
}
