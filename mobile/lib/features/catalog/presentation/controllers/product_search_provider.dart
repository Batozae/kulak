import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog_repository.dart';
import '../../data/models/product_model.dart';

/// Provider pencarian produk yang dapat dipakai ulang oleh modul lain (misal: modul Transaksi/Kasir).
final productSearchProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, String>((ref, query) async {
      if (query.trim().isEmpty) {
        return const [];
      }

      final repo = ref.watch(catalogRepositoryProvider);
      final result = await repo.getProducts(q: query.trim(), perPage: 30);

      return result.items;
    });
