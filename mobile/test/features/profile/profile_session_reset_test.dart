import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/session/session_provider.dart';
import 'package:kulak/features/auth/data/auth_repository_impl.dart';
import 'package:kulak/features/auth/domain/auth_repository.dart';
import 'package:kulak/features/auth/domain/user.dart';
import 'package:kulak/features/auth/presentation/auth_controller.dart';
import 'package:kulak/features/profile/data/models/profile_models.dart';
import 'package:kulak/features/profile/data/profile_api.dart';
import 'package:kulak/features/profile/data/profile_repository.dart';
import 'package:kulak/features/profile/presentation/controllers/profile_controller.dart';

class _FakeAuthRepository implements AuthRepository {
  User? currentUser;
  String? currentToken;

  @override
  Future<User?> restoreSession() async => currentUser;

  @override
  Future<({String token, User user})> loginOwner({
    required String email,
    required String password,
  }) async {
    currentToken = 'owner-token';
    currentUser = const User(
      id: 1,
      businessId: 1,
      role: UserRole.owner,
      name: 'Pemilik Toko',
      email: 'owner@kulak.id',
    );
    return (token: currentToken!, user: currentUser!);
  }

  @override
  Future<({String token, User user})> loginCashier({
    required String username,
    required String pin,
  }) async {
    currentToken = 'cashier-token';
    currentUser = const User(
      id: 2,
      businessId: 1,
      role: UserRole.cashier,
      name: 'Kasir Budi',
      username: 'budi',
    );
    return (token: currentToken!, user: currentUser!);
  }

  @override
  Future<void> logout() async {
    currentUser = null;
    currentToken = null;
  }

  @override
  Future<String> registerOwner({
    required String businessName,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async => '';

  @override
  Future<({String token, User user})> verifyOtp({
    required String email,
    required String code,
  }) async => throw UnimplementedError();

  @override
  Future<String> resendOtp({required String email}) async => '';

  @override
  Future<void> updatePin({
    required String pin,
    required String pinConfirmation,
    String? currentPin,
  }) async {}
}

class _FakeProfileRepository extends ProfileRepository {
  final _FakeAuthRepository auth;

  _FakeProfileRepository(this.auth) : super(ProfileApi(Dio()));

  @override
  Future<MeProfileModel> getMe() async {
    final u = auth.currentUser!;
    return MeProfileModel(
      id: u.id,
      businessId: u.businessId,
      role: u.role.value,
      name: u.name,
      email: u.email,
      username: u.username,
      isActive: true,
      hasPin: true,
      mustChangePin: false,
    );
  }
}

void main() {
  test('logout resets myProfileControllerProvider so cashier sees cashier profile after owner logout', () async {
    final authRepo = _FakeAuthRepository();
    final profileRepo = _FakeProfileRepository(authRepo);

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        profileRepositoryProvider.overrideWithValue(profileRepo),
      ],
    );
    addTearDown(container.dispose);

    // 1. Login Pemilik & buka Profil
    await container
        .read(authControllerProvider.notifier)
        .loginOwner('owner@kulak.id', 'secret');
    final ownerProfile = await container.read(
      myProfileControllerProvider.future,
    );
    expect(ownerProfile.role, 'owner');
    expect(ownerProfile.name, 'Pemilik Toko');

    // 2. Logout
    await container.read(authControllerProvider.notifier).logout();
    expect(container.read(sessionProvider), isNull);

    // 3. Login Kasir & buka Profil
    await container
        .read(authControllerProvider.notifier)
        .loginCashier('budi', '123456');
    final cashierProfile = await container.read(
      myProfileControllerProvider.future,
    );
    expect(cashierProfile.role, 'cashier');
    expect(cashierProfile.name, 'Kasir Budi');
    expect(cashierProfile.username, 'budi');
  });
}
