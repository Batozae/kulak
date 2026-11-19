import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';
import 'auth_api.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthApi _api;
  final TokenStorage _tokens;

  AuthRepositoryImpl(this._api, this._tokens);

  Never _handleError(Object error) {
    if (error is ApiException) {
      throw error;
    }
    if (error is DioException) {
      if (error.error is ApiException) {
        throw error.error as ApiException;
      }
      throw ApiException.fromDioException(error);
    }
    throw UnknownApiException(
      message: 'Terjadi kesalahan sistem: $error',
      originalError: error,
    );
  }

  @override
  Future<({String token, User user})> loginOwner({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.loginOwner(email: email, password: password);
      await _tokens.write(res.token);
      return (token: res.token, user: res.user.toEntity());
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<({String token, User user})> loginCashier({
    required String username,
    required String pin,
  }) async {
    try {
      final res = await _api.loginCashier(username: username, pin: pin);
      await _tokens.write(res.token);
      return (token: res.token, user: res.user.toEntity());
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<String> registerOwner({
    required String businessName,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      return await _api.register(
        businessName: businessName,
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<({String token, User user})> verifyOtp({
    required String email,
    required String code,
  }) async {
    try {
      final res = await _api.verifyOtp(email: email, code: code);
      await _tokens.write(res.token);
      return (token: res.token, user: res.user.toEntity());
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<String> resendOtp({
    required String email,
  }) async {
    try {
      return await _api.resendOtp(email: email);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<User?> restoreSession() async {
    final token = await _tokens.read();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final userDto = await _api.getMe();
      return userDto.toEntity();
    } on UnauthorizedException {
      await _tokens.clear();
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || e.error is UnauthorizedException) {
        await _tokens.clear();
        return null;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> updatePin({
    required String pin,
    required String pinConfirmation,
    String? currentPin,
  }) async {
    try {
      await _api.updatePin(
        pin: pin,
        pinConfirmation: pinConfirmation,
        currentPin: currentPin,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {
      // Abaikan galat logout di jaringan
    } finally {
      await _tokens.clear();
    }
  }
}

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authApiProvider),
    ref.watch(tokenStorageProvider),
  );
});
