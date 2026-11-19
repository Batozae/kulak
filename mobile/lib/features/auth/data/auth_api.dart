import 'package:dio/dio.dart';

import 'models/auth_response_dto.dart';
import 'models/user_dto.dart';

/// Lapisan pemanggilan HTTP API langsung untuk fitur otentikasi (Dokumen 02 Bagian 4).
class AuthApi {
  final Dio _dio;

  const AuthApi(this._dio);

  Future<AuthResponseDto> loginOwner({
    required String email,
    required String password,
    String deviceName = 'web',
  }) async {
    final response = await _dio.post(
      '/login',
      data: {'email': email, 'password': password, 'device_name': deviceName},
    );
    return AuthResponseDto.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AuthResponseDto> loginCashier({
    required String username,
    required String pin,
    String deviceName = 'web',
  }) async {
    final response = await _dio.post(
      '/login/cashier',
      data: {'username': username, 'pin': pin, 'device_name': deviceName},
    );
    return AuthResponseDto.fromJson(response.data as Map<String, dynamic>);
  }

  Future<String> register({
    required String businessName,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _dio.post(
      '/register',
      data: {
        'business_name': businessName,
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    final data = response.data as Map<String, dynamic>;
    return (data['data'] as Map<String, dynamic>?)?['message'] as String? ??
        'Kode OTP telah dikirim ke email Anda.';
  }

  Future<AuthResponseDto> verifyOtp({
    required String email,
    required String code,
  }) async {
    final response = await _dio.post(
      '/register/verify',
      data: {'email': email, 'code': code},
    );
    return AuthResponseDto.fromJson(response.data as Map<String, dynamic>);
  }

  Future<String> resendOtp({required String email}) async {
    final response = await _dio.post(
      '/register/resend',
      data: {'email': email},
    );
    final data = response.data as Map<String, dynamic>;
    return (data['data'] as Map<String, dynamic>?)?['message'] as String? ??
        'Kode OTP baru telah dikirim.';
  }

  Future<UserDto> getMe() async {
    final response = await _dio.get('/me');
    final data = response.data as Map<String, dynamic>;
    return UserDto.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<void> updatePin({
    required String pin,
    required String pinConfirmation,
    String? currentPin,
  }) async {
    await _dio.post(
      '/me/pin',
      data: {
        'pin': pin,
        'pin_confirmation': pinConfirmation,
        'current_pin': ?currentPin,
      },
    );
  }

  Future<void> logout() async {
    await _dio.post('/logout');
  }
}
