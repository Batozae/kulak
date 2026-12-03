import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/core/network/dio_client.dart';
import 'package:kulak/core/session/session_provider.dart';
import 'package:kulak/core/storage/token_storage.dart';
import 'package:kulak/features/auth/data/auth_repository_impl.dart';
import 'package:kulak/features/auth/domain/auth_repository.dart';
import 'package:kulak/features/auth/domain/user.dart';
import 'package:kulak/features/auth/presentation/auth_controller.dart';

class FakeTokenStorage extends TokenStorage {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}

class FakeAuthRepository implements AuthRepository {
  bool shouldThrow422 = false;
  User? userToRestore;

  @override
  Future<({String token, User user})> loginOwner({
    required String email,
    required String password,
  }) async {
    if (shouldThrow422) {
      throw const ValidationException(
        message: 'Data tidak valid.',
        fieldErrors: {
          'email': ['Format email tidak valid.'],
        },
      );
    }

    return (
      token: 'jwt-owner-token',
      user: const User(
        id: 1,
        businessId: 10,
        role: UserRole.owner,
        name: 'Pemilik Toko',
        email: 'owner@toko.com',
        businessName: 'Toko Berkah',
      ),
    );
  }

  @override
  Future<({String token, User user})> loginCashier({
    required String username,
    required String pin,
  }) async {
    if (shouldThrow422) {
      throw const ValidationException(
        message: 'Data tidak valid.',
        fieldErrors: {
          'pin': ['PIN kasir harus 6 digit angka.'],
        },
      );
    }

    return (
      token: 'jwt-cashier-token',
      user: const User(
        id: 2,
        businessId: 10,
        role: UserRole.cashier,
        name: 'Kasir Satu',
        username: 'kasir1',
        mustChangePin: true,
        businessName: 'Toko Berkah',
      ),
    );
  }

  @override
  Future<void> updatePin({
    required String pin,
    required String pinConfirmation,
    String? currentPin,
  }) async {
    if (currentPin == null || currentPin.isEmpty) {
      throw const ValidationException(
        message: 'PIN saat ini wajib diisi.',
        fieldErrors: {
          'current_pin': ['PIN saat ini tidak sesuai.'],
        },
      );
    }
    if (pin != pinConfirmation) {
      throw const ValidationException(
        message: 'Konfirmasi tidak cocok.',
        fieldErrors: {
          'pin_confirmation': ['Konfirmasi PIN tidak cocok.'],
        },
      );
    }
  }

  @override
  Future<User?> restoreSession() async => userToRestore;

  @override
  Future<void> logout() async {}

  @override
  Future<String> registerOwner({
    required String businessName,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async => 'Kode OTP terkirim.';

  @override
  Future<String> resendOtp({required String email}) async =>
      'Kode OTP baru terkirim.';

  @override
  Future<({String token, User user})> verifyOtp({
    required String email,
    required String code,
  }) async => (
    token: 'jwt-verify-token',
    user: const User(
      id: 3,
      businessId: 11,
      role: UserRole.owner,
      name: 'Owner Baru',
    ),
  );
}

void main() {
  late FakeAuthRepository fakeRepo;
  late FakeTokenStorage fakeTokens;
  late ProviderContainer container;

  setUp(() {
    fakeRepo = FakeAuthRepository();
    fakeTokens = FakeTokenStorage();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(fakeRepo),
        tokenStorageProvider.overrideWithValue(fakeTokens),
      ],
    );
  });

  tearDown(() => container.dispose());

  group('AuthController', () {
    test(
      '1. loginOwner sukses mengisi state user dan sessionProvider',
      () async {
        final controller = container.read(authControllerProvider.notifier);

        await controller.loginOwner('owner@toko.com', 'password123');

        final state = container.read(authControllerProvider);
        expect(state.hasValue, isTrue);
        expect(state.value?.role, UserRole.owner);
        expect(state.value?.email, 'owner@toko.com');

        // Memastikan sessionProvider ikut terisi sebagai sumber router
        final session = container.read(sessionProvider);
        expect(session, isNotNull);
        expect(session?.token, 'jwt-owner-token');
        expect(session?.role, UserRole.owner);
        expect(session?.isOwner, isTrue);
        expect(session?.mustChangePin, isFalse);
      },
    );

    test('2. loginOwner gagal validasi 422 menghasilkan AsyncError dengan ValidationException', () async {
      fakeRepo.shouldThrow422 = true;
      final controller = container.read(authControllerProvider.notifier);

      await controller.loginOwner('invalid-email', '123');

      final state = container.read(authControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.error, isA<ValidationException>());

      final valErr = state.error as ValidationException;
      expect(valErr.firstErrorFor('email'), 'Format email tidak valid.');

      // Sesi tetap kosong
      expect(container.read(sessionProvider), isNull);
    });

    test(
      '3. loginCashier dengan mustChangePin=true dan pembaruan PIN',
      () async {
        final controller = container.read(authControllerProvider.notifier);

        await controller.loginCashier('kasir1', '123456');

        // Memastikan login kasir mustChangePin terdeteksi
        final state = container.read(authControllerProvider);
        expect(state.value?.role, UserRole.cashier);
        expect(state.value?.mustChangePin, isTrue);

        final sessionBefore = container.read(sessionProvider);
        expect(sessionBefore?.isCashier, isTrue);
        expect(sessionBefore?.mustChangePin, isTrue);

        // Kasir memperbarui PIN
        await controller.updatePin(
          currentPin: '123456',
          pin: '654321',
          pinConfirmation: '654321',
        );

        final stateAfter = container.read(authControllerProvider);
        expect(stateAfter.value?.mustChangePin, isFalse);

        final sessionAfter = container.read(sessionProvider);
        expect(sessionAfter?.mustChangePin, isFalse);
      },
    );
  });
}
