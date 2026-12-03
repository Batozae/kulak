import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/transaction_repository_impl.dart';
import '../../domain/entities/customer.dart';

/// Controller daftar dan pembuatan pelanggan pada layar transaksi kasir.
class CustomerController extends AsyncNotifier<List<Customer>> {
  @override
  Future<List<Customer>> build() async {
    return ref.read(transactionRepositoryProvider).getCustomers();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(transactionRepositoryProvider).getCustomers(),
    );
  }

  Future<Customer> createCustomer({
    required String name,
    required String phone,
  }) async {
    final created = await ref
        .read(transactionRepositoryProvider)
        .createCustomer(name: name, phone: phone);
    final current = state.value ?? const [];
    state = AsyncData([created, ...current]);
    return created;
  }

  Future<Customer> updateCustomer(
    int id, {
    required String name,
    required String phone,
  }) async {
    final updated = await ref
        .read(transactionRepositoryProvider)
        .updateCustomer(id, name: name, phone: phone);
    final current = state.value ?? const [];
    state = AsyncData(
      current.map((c) => c.id == updated.id ? updated : c).toList(),
    );
    return updated;
  }
}

final customerControllerProvider =
    AsyncNotifierProvider<CustomerController, List<Customer>>(
      CustomerController.new,
    );
