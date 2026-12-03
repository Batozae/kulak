import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog_repository.dart';
import '../../data/models/category_model.dart';

/// Pengendali data kategori produk (Fase 5 Modul Katalog).
class CategoryController extends AsyncNotifier<List<CategoryModel>> {
  @override
  Future<List<CategoryModel>> build() async {
    return _fetchCategories();
  }

  Future<List<CategoryModel>> _fetchCategories() async {
    return await ref.read(catalogRepositoryProvider).getCategories();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchCategories);
  }

  Future<void> createCategory(String name) async {
    final newCategory = await ref
        .read(catalogRepositoryProvider)
        .createCategory(name);
    state = AsyncData([...state.value ?? [], newCategory]);
  }

  Future<void> updateCategory(int id, String name) async {
    final updated = await ref
        .read(catalogRepositoryProvider)
        .updateCategory(id, name);
    state = AsyncData(
      (state.value ?? []).map((c) => c.id == id ? updated : c).toList(),
    );
  }

  Future<void> deleteCategory(int id) async {
    await ref.read(catalogRepositoryProvider).deleteCategory(id);
    state = AsyncData((state.value ?? []).where((c) => c.id != id).toList());
  }
}

final categoryControllerProvider =
    AsyncNotifierProvider<CategoryController, List<CategoryModel>>(
      CategoryController.new,
    );

/// Provider daftar kategori untuk dropdown form produk atau filter inventori.
final categoriesProvider = Provider<List<CategoryModel>>((ref) {
  return ref.watch(categoryControllerProvider).value ?? const [];
});
