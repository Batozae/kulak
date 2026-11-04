import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dio, this._tokens);
  final Dio _dio;
  final dynamic _tokens; // TokenStorage

  @override
  Future<AppUser> login(String email, String password) async {
    try {
      final res = await _dio.post(
        '/login',
        data: {'email': email, 'password': password, 'device_name': 'web'},
      );
      await _tokens.write(res.data['token'] as String);
      return AppUser.fromJson(res.data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
        final errors = e.response?.data['errors'] as Map<String, dynamic>?;
        final first = errors?.values.first as List?;
        throw AuthException(first?.first?.toString() ?? 'Data tidak valid.');
      }
      throw AuthException('Tidak dapat terhubung ke server.');
    }
  }

  @override
  Future<AppUser?> restoreSession() async {
    if (await _tokens.read() == null) return null;
    try {
      final res = await _dio.get('/me');
      return AppUser.fromJson(res.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) await _tokens.clear();
      return null;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _dio.post('/logout');
    } on DioException catch (_) {}
    await _tokens.clear();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) =>
      AuthRepositoryImpl(ref.read(dioProvider), ref.read(tokenStorageProvider)),
);
