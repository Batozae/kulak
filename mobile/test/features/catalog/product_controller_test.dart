import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/features/catalog/data/catalog_api.dart';
import 'package:kulak/features/catalog/data/catalog_repository.dart';
import 'package:kulak/features/catalog/data/models/pagination_meta.dart';
import 'package:kulak/features/catalog/data/models/product_model.dart';
import 'package:kulak/features/catalog/presentation/controllers/product_controller.dart';

class FakeCatalogRepository extends CatalogRepository {
  FakeCatalogRepository() : super(CatalogApi(Dio()));

  final List<ProductModel> mockProducts = [
    const ProductModel(
      id: 1,
      businessId: 1,
      categoryId: 1,
      name: 'Kopi Hitam',
      sellPrice: 5000,
      stockQty: 20,
      minStock: 5,
    ),
    const ProductModel(
      id: 2,
      businessId: 1,
      categoryId: 1,
      name: 'Kopi Susu',
      sellPrice: 10000,
      stockQty: 10,
      minStock: 5,
    ),
    const ProductModel(
      id: 3,
      businessId: 1,
      categoryId: 2,
      name: 'Teh Manis',
      sellPrice: 4000,
      stockQty: 15,
      minStock: 5,
    ),
  ];

  @override
  Future<({List<ProductModel> items, PaginationMeta meta})> getProducts({
    String? q,
    int? categoryId,
    String? barcode,
    int page = 1,
    int perPage = 50,
  }) async {
    var filtered = mockProducts;

    if (q != null && q.isNotEmpty) {
      filtered = filtered
          .where((p) => p.name.toLowerCase().contains(q.toLowerCase()))
          .toList();
    }

    if (categoryId != null) {
      filtered = filtered.where((p) => p.categoryId == categoryId).toList();
    }

    return (
      items: filtered,
      meta: PaginationMeta(
        currentPage: page,
        perPage: perPage,
        total: filtered.length,
        lastPage: 1,
      ),
    );
  }
}

void main() {
  late FakeCatalogRepository fakeRepo;
  ProviderContainer? container;

  setUp(() {
    fakeRepo = FakeCatalogRepository();
    container = ProviderContainer(
      overrides: [catalogRepositoryProvider.overrideWithValue(fakeRepo)],
    );
  });

  tearDown(() => container?.dispose());

  group('ProductController', () {
    test('1. Inisialisasi memuat semua produk awal (halaman 1)', () async {
      final c = container!;
      c.read(productControllerProvider.notifier);
      // Tunggu hingga build selesai
      final state = await c.read(productControllerProvider.future);

      expect(state.products.length, 3);
      expect(state.meta?.total, 3);
      expect(state.searchQuery, '');
      expect(state.selectedCategoryId, isNull);
    });

    test(
      '2. search() memperbarui kata kunci dan memfilter daftar produk',
      () async {
        final c = container!;
        final controller = c.read(productControllerProvider.notifier);
        await c.read(productControllerProvider.future);

        await controller.search('kopi');

        final state = c.read(productControllerProvider).value;
        expect(state, isNotNull);
        expect(state!.searchQuery, 'kopi');
        expect(state.products.length, 2);
        expect(state.products.every((p) => p.name.contains('Kopi')), isTrue);
      },
    );

    test('3. filterCategory() memperbarui kategori aktif dan memfilter daftar produk', () async {
      final c = container!;
      final controller = c.read(productControllerProvider.notifier);
      await c.read(productControllerProvider.future);

      await controller.filterCategory(2);

      final state = c.read(productControllerProvider).value;
      expect(state, isNotNull);
      expect(state!.selectedCategoryId, 2);
      expect(state.products.length, 1);
      expect(state.products.first.name, 'Teh Manis');
    });

    test(
      '4. search() melakukan debounce dan mengabaikan respons lama bila query berubah',
      () async {
        final c = container!;
        final controller = c.read(productControllerProvider.notifier);
        await c.read(productControllerProvider.future);

        // Panggilan cepat berturut-turut, timer lama dibatalkan
        controller.search('ko');
        controller.search('kop');
        await controller.search('teh');

        final state = c.read(productControllerProvider).value;
        expect(state, isNotNull);
        expect(state!.searchQuery, 'teh');
        expect(state.products.length, 1);
        expect(state.products.first.name, 'Teh Manis');
      },
    );
  });
}
