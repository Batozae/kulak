import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/catalog/data/catalog_api.dart';
import 'package:kulak/features/catalog/data/catalog_repository.dart';
import 'package:kulak/features/catalog/data/models/category_model.dart';
import 'package:kulak/features/catalog/data/models/supplier_model.dart';
import 'package:kulak/features/catalog/presentation/controllers/category_controller.dart';
import 'package:kulak/features/catalog/presentation/controllers/supplier_controller.dart';

class FakeCategorySupplierRepository extends CatalogRepository {
  FakeCategorySupplierRepository() : super(CatalogApi(Dio()));

  final List<CategoryModel> categories = [
    const CategoryModel(
      id: 1,
      businessId: 1,
      name: 'Minuman',
      productsCount: 5,
    ),
    const CategoryModel(
      id: 2,
      businessId: 1,
      name: 'Makanan',
      productsCount: 0,
    ),
  ];

  final List<SupplierModel> suppliers = [
    const SupplierModel(
      id: 1,
      businessId: 1,
      name: 'PT ABC',
      phone: '08123',
      leadTimeDays: 2,
    ),
    const SupplierModel(
      id: 2,
      businessId: 1,
      name: 'CV XYZ',
      phone: null,
      leadTimeDays: 3,
    ),
  ];

  @override
  Future<List<CategoryModel>> getCategories() async => List.from(categories);

  @override
  Future<CategoryModel> createCategory(String name) async {
    final cat = CategoryModel(
      id: categories.length + 1,
      businessId: 1,
      name: name,
    );
    categories.add(cat);
    return cat;
  }

  @override
  Future<CategoryModel> updateCategory(int id, String name) async {
    final idx = categories.indexWhere((c) => c.id == id);
    final updated = categories[idx].copyWith(name: name);
    categories[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteCategory(int id) async {
    final cat = categories.firstWhere((c) => c.id == id);
    if (cat.productsCount > 0) {
      throw const ConflictException(
        message:
            'Kategori tidak dapat dihapus karena masih digunakan oleh produk.',
      );
    }
    categories.removeWhere((c) => c.id == id);
  }

  @override
  Future<List<SupplierModel>> getSuppliers() async => List.from(suppliers);

  @override
  Future<SupplierModel> createSupplier({
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    final sup = SupplierModel(
      id: suppliers.length + 1,
      businessId: 1,
      name: name,
      phone: phone,
      leadTimeDays: leadTimeDays ?? 3,
    );
    suppliers.add(sup);
    return sup;
  }

  @override
  Future<SupplierModel> updateSupplier(
    int id, {
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    final idx = suppliers.indexWhere((s) => s.id == id);
    final updated = suppliers[idx].copyWith(
      name: name,
      phone: phone,
      leadTimeDays: leadTimeDays ?? suppliers[idx].leadTimeDays,
    );
    suppliers[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteSupplier(int id) async {
    if (id == 1) {
      throw const ConflictException(
        message:
            'Supplier tidak dapat dihapus karena masih digunakan oleh produk.',
      );
    }
    suppliers.removeWhere((s) => s.id == id);
  }
}

void main() {
  late FakeCategorySupplierRepository fakeRepo;
  ProviderContainer? container;

  setUp(() {
    fakeRepo = FakeCategorySupplierRepository();
    container = ProviderContainer(
      overrides: [catalogRepositoryProvider.overrideWithValue(fakeRepo)],
    );
  });

  tearDown(() => container?.dispose());

  group('CategoryController & categoriesProvider', () {
    test('1. Inisialisasi dan memuat data kategori', () async {
      final c = container!;
      final list = await c.read(categoryControllerProvider.future);
      expect(list.length, 2);
      expect(c.read(categoriesProvider).length, 2);
    });

    test('2. Tambah, edit, dan hapus kategori sukses', () async {
      final c = container!;
      final controller = c.read(categoryControllerProvider.notifier);
      await c.read(categoryControllerProvider.future);

      await controller.createCategory('Snack');
      expect(c.read(categoryControllerProvider).value?.length, 3);

      await controller.updateCategory(2, 'Makanan Berat');
      final updated = c
          .read(categoryControllerProvider)
          .value
          ?.firstWhere((x) => x.id == 2);
      expect(updated?.name, 'Makanan Berat');

      await controller.deleteCategory(2);
      expect(
        c.read(categoryControllerProvider).value?.any((x) => x.id == 2),
        isFalse,
      );
    });

    test('3. Hapus kategori berelasi memicu ConflictException 409', () async {
      final c = container!;
      final controller = c.read(categoryControllerProvider.notifier);
      await c.read(categoryControllerProvider.future);

      expect(
        () => controller.deleteCategory(1),
        throwsA(isA<ConflictException>()),
      );
    });
  });

  group('SupplierController & suppliersProvider', () {
    test('4. Inisialisasi dan memuat data supplier', () async {
      final c = container!;
      final list = await c.read(supplierControllerProvider.future);
      expect(list.length, 2);
      expect(c.read(suppliersProvider).length, 2);
    });

    test('5. Tambah, edit, dan hapus supplier sukses', () async {
      final c = container!;
      final controller = c.read(supplierControllerProvider.notifier);
      await c.read(supplierControllerProvider.future);

      await controller.createSupplier(
        name: 'PT Baru',
        phone: '08999',
        leadTimeDays: 5,
      );
      expect(c.read(supplierControllerProvider).value?.length, 3);

      await controller.updateSupplier(2, name: 'CV XYZ Baru', leadTimeDays: 4);
      final updated = c
          .read(supplierControllerProvider)
          .value
          ?.firstWhere((x) => x.id == 2);
      expect(updated?.name, 'CV XYZ Baru');
      expect(updated?.leadTimeDays, 4);

      await controller.deleteSupplier(2);
      expect(
        c.read(supplierControllerProvider).value?.any((x) => x.id == 2),
        isFalse,
      );
    });

    test('6. Hapus supplier berelasi memicu ConflictException 409', () async {
      final c = container!;
      final controller = c.read(supplierControllerProvider.notifier);
      await c.read(supplierControllerProvider.future);

      expect(
        () => controller.deleteSupplier(1),
        throwsA(isA<ConflictException>()),
      );
    });
  });
}
