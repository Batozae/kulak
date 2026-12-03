import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/prediction/data/models/prediction_model.dart';
import 'package:kulak/features/prediction/data/prediction_repository_impl.dart';
import 'package:kulak/features/prediction/domain/entities/prediction.dart';
import 'package:kulak/features/prediction/domain/repositories/prediction_repository.dart';
import 'package:kulak/features/prediction/presentation/controllers/prediction_controller.dart';

class FakePredictionRepository implements PredictionRepository {
  bool throwOnGetPredictions = false;
  bool? lastNeedsRestockParam;
  List<int>? lastDraftProductIds;

  @override
  Future<({int currentPage, List<Prediction> items, int lastPage, int total})>
  getPredictions({
    bool? needsRestock,
    int? supplierId,
    String? abc,
    int page = 1,
  }) async {
    lastNeedsRestockParam = needsRestock;
    if (throwOnGetPredictions) {
      throw const NetworkException('Koneksi terputus.');
    }
    return (
      items: [
        const Prediction(
          product: PredictionProduct(
            id: 7,
            name: 'Gula Pasir',
            stockQty: 5,
            unit: 'kg',
          ),
          supplier: PredictionSupplier(id: 2, name: 'UD Maju'),
          computedOn: '2026-11-28',
          model: 'moving_avg_7',
          dailyRate: 3.5,
          daysLeft: 1.4,
          safetyStock: 4,
          reorderPoint: 15,
          suggestedQty: 20,
          estCost: 280000,
          confidence: 'high',
          fallbackUsed: false,
          abc: 'A',
          needsRestock: true,
        ),
      ],
      currentPage: 1,
      lastPage: 1,
      total: 1,
    );
  }

  @override
  Future<FromSuggestionsResult> createDraftsFromSuggestions({
    int? supplierId,
    List<int>? productIds,
  }) async {
    lastDraftProductIds = productIds;
    return const FromSuggestionsResult(
      invoicesCreatedCount: 2,
      skippedNoSupplierCount: 1,
      skippedAlreadyDraftedCount: 0,
    );
  }

  @override
  Future<AccuracySummary> getAccuracy() async => const AccuracySummary();

  @override
  Future<PredictionDetail> getPredictionDetail(int productId) =>
      throw UnimplementedError();

  @override
  Future<List<VsActualPoint>> getVsActual({
    int? productId,
    int days = 14,
  }) async => const [];

  @override
  Future<int> recompute() async => 1;
}

void main() {
  test('PredictionModel.fromJson memetakan JSON sesuai PredictionResource', () {
    final json = {
      'product': {'id': 7, 'name': 'Gula Pasir', 'stock_qty': 5, 'unit': 'kg'},
      'supplier': {'id': 2, 'name': 'UD Maju'},
      'computed_on': '2026-11-28',
      'model': 'moving_avg_7',
      'daily_rate': 3.5,
      'days_left': 1.4,
      'safety_stock': 4,
      'reorder_point': 15,
      'suggested_qty': 20,
      'est_cost': 280000,
      'confidence': 'high',
      'fallback_used': false,
      'abc': 'A',
      'needs_restock': true,
    };

    final model = PredictionModel.fromJson(json);
    expect(model.product?.id, 7);
    expect(model.product?.name, 'Gula Pasir');
    expect(model.supplier?.name, 'UD Maju');
    expect(model.dailyRate, 3.5);
    expect(model.reorderPoint, 15);
    expect(model.suggestedQty, 20);
    expect(model.estCost, 280000);
    expect(model.abc, 'A');
    expect(model.needsRestock, isTrue);
  });

  test('PredictionListController memfilter needs_restock dan menangani error state', () async {
    final repo = FakePredictionRepository();
    final container = ProviderContainer(
      overrides: [predictionRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final restock = await container.read(
      restockPredictionListControllerProvider.future,
    );
    expect(repo.lastNeedsRestockParam, isTrue);
    expect(restock.items.single.product?.id, 7);

    // Simulasi error state saat refresh
    repo.throwOnGetPredictions = true;
    await container
        .read(restockPredictionListControllerProvider.notifier)
        .refresh();
    final errorState = container.read(restockPredictionListControllerProvider);
    expect(errorState.hasError, isTrue);
    expect(errorState.error, isA<NetworkException>());
  });

  test('PredictionActionController.createDrafts mendukung pilihan product_ids dan tanpa pilihan', () async {
    final repo = FakePredictionRepository();
    final container = ProviderContainer(
      overrides: [predictionRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final action = container.read(predictionActionControllerProvider.notifier);

    // 1. Dengan pilihan produk
    container.read(predictionSelectionProvider.notifier).toggle(7);
    final resSelected = await action.createDrafts(productIds: [7]);
    expect(repo.lastDraftProductIds, [7]);
    expect(resSelected.invoicesCreatedCount, 2);
    expect(container.read(predictionSelectionProvider), isEmpty);

    // 2. Tanpa pilihan (semua)
    final resAll = await action.createDrafts(productIds: null);
    expect(repo.lastDraftProductIds, isNull);
    expect(resAll.skippedNoSupplierCount, 1);
  });
}
