import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session_provider.dart';
import '../../data/models/profile_models.dart';
import '../../data/profile_repository.dart';

class BusinessController extends AsyncNotifier<BusinessModel> {
  @override
  Future<BusinessModel> build() async {
    return ref.read(profileRepositoryProvider).getBusiness();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).getBusiness(),
    );
  }

  Future<BusinessModel> updateBusiness({
    required String name,
    String? address,
    String? phone,
  }) async {
    final updated = await ref
        .read(profileRepositoryProvider)
        .updateBusiness(name: name, address: address, phone: phone);
    state = AsyncData(updated);

    final session = ref.read(sessionProvider);
    if (session != null) {
      ref
          .read(sessionProvider.notifier)
          .setSession(session.copyWith(businessName: updated.name));
    }

    return updated;
  }
}

final businessControllerProvider =
    AsyncNotifierProvider<BusinessController, BusinessModel>(
      BusinessController.new,
    );

class MyProfileController extends AsyncNotifier<MeProfileModel> {
  @override
  Future<MeProfileModel> build() async {
    return ref.read(profileRepositoryProvider).getMe();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).getMe(),
    );
  }

  Future<MeProfileModel> updateMe({required String name}) async {
    final updated = await ref
        .read(profileRepositoryProvider)
        .updateMe(name: name);
    state = AsyncData(updated);

    final session = ref.read(sessionProvider);
    if (session != null) {
      ref
          .read(sessionProvider.notifier)
          .setSession(session.copyWith(userName: updated.name));
    }

    return updated;
  }
}

final myProfileControllerProvider =
    AsyncNotifierProvider<MyProfileController, MeProfileModel>(
      MyProfileController.new,
    );
