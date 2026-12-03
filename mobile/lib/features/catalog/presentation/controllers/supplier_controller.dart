import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog_repository.dart';
import '../../data/models/supplier_model.dart';

/// Pengendali data supplier produk (Fase 5 Modul Katalog).
class SupplierController extends AsyncNotifier<List<SupplierModel>> {
  @override
  Future<List<SupplierModel>> build() async {
    return _fetchSuppliers();
  }

  Future<List<SupplierModel>> _fetchSuppliers() async {
    return await ref.read(catalogRepositoryProvider).getSuppliers();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchSuppliers);
  }

  Future<void> createSupplier({
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    final newSupplier = await ref
        .read(catalogRepositoryProvider)
        .createSupplier(name: name, phone: phone, leadTimeDays: leadTimeDays);
    state = AsyncData([...state.value ?? [], newSupplier]);
  }

  Future<void> updateSupplier(
    int id, {
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    final updated = await ref
        .read(catalogRepositoryProvider)
        .updateSupplier(
          id,
          name: name,
          phone: phone,
          leadTimeDays: leadTimeDays,
        );
    state = AsyncData(
      (state.value ?? []).map((s) => s.id == id ? updated : s).toList(),
    );
  }

  Future<void> deleteSupplier(int id) async {
    await ref.read(catalogRepositoryProvider).deleteSupplier(id);
    state = AsyncData((state.value ?? []).where((s) => s.id != id).toList());
  }
}

final supplierControllerProvider =
    AsyncNotifierProvider<SupplierController, List<SupplierModel>>(
      SupplierController.new,
    );

/// Provider daftar supplier untuk dropdown form produk.
final suppliersProvider = Provider<List<SupplierModel>>((ref) {
  return ref.watch(supplierControllerProvider).value ?? const [];
});
