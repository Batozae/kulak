import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/catalog_repository.dart';
import '../../data/models/promo_model.dart';

/// Controller daftar promo pemilik (/promos).
class PromoController extends AsyncNotifier<List<PromoModel>> {
  @override
  Future<List<PromoModel>> build() async {
    return ref.read(catalogRepositoryProvider).getPromos();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(catalogRepositoryProvider).getPromos(),
    );
  }

  /// Menonaktifkan promo lewat DELETE /promos/{id} lalu memuat ulang daftar.
  Future<void> deactivatePromo(int id) async {
    await ref.read(catalogRepositoryProvider).deletePromo(id);
    await refresh();
  }
}

final promoControllerProvider =
    AsyncNotifierProvider<PromoController, List<PromoModel>>(
      PromoController.new,
    );

/// State form tambah/ubah promo dengan galat validasi 422 per field.
class PromoFormState {
  final bool isSubmitting;
  final Map<String, String> fieldErrors;
  final String? generalError;

  const PromoFormState({
    this.isSubmitting = false,
    this.fieldErrors = const {},
    this.generalError,
  });

  PromoFormState copyWith({
    bool? isSubmitting,
    Map<String, String>? fieldErrors,
    String? generalError,
    bool clearGeneralError = false,
  }) {
    return PromoFormState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      generalError: clearGeneralError
          ? null
          : (generalError ?? this.generalError),
    );
  }
}

class PromoFormController extends Notifier<PromoFormState> {
  @override
  PromoFormState build() => const PromoFormState();

  void reset() {
    state = const PromoFormState();
  }

  Future<bool> submit({
    int? id,
    required String name,
    required String type,
    required String scope,
    int? productId,
    required int value,
    int? minPurchase,
    DateTime? startsAt,
    DateTime? endsAt,
    required bool isActive,
  }) async {
    state = const PromoFormState(isSubmitting: true);

    final payload = <String, dynamic>{
      'name': name.trim(),
      'type': type,
      'scope': scope,
      if (scope == 'product') 'product_id': productId,
      'value': value,
      'min_purchase': minPurchase,
      'starts_at': startsAt != null
          ? DateFormat('yyyy-MM-dd').format(startsAt)
          : null,
      'ends_at': endsAt != null
          ? DateFormat('yyyy-MM-dd').format(endsAt)
          : null,
      'is_active': isActive,
    };

    try {
      final repo = ref.read(catalogRepositoryProvider);
      if (id == null) {
        await repo.createPromo(payload);
      } else {
        await repo.updatePromo(id, payload);
      }

      if (ref.exists(promoControllerProvider)) {
        await ref.read(promoControllerProvider.notifier).refresh();
      }
      state = const PromoFormState(isSubmitting: false);
      return true;
    } on ValidationException catch (e) {
      final mapped = <String, String>{};
      e.fieldErrors.forEach((key, messages) {
        if (messages.isNotEmpty) {
          mapped[key] = messages.first;
        }
      });
      state = PromoFormState(
        isSubmitting: false,
        fieldErrors: mapped,
        generalError: e.message,
      );
      return false;
    } on ApiException catch (e) {
      state = PromoFormState(
        isSubmitting: false,
        generalError: e.message,
      );
      return false;
    } catch (e) {
      state = PromoFormState(
        isSubmitting: false,
        generalError: 'Gagal menyimpan promo: $e',
      );
      return false;
    }
  }
}

final promoFormControllerProvider =
    NotifierProvider<PromoFormController, PromoFormState>(
      PromoFormController.new,
    );
