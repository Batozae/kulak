import 'package:dio/dio.dart';

import 'models/profile_models.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint /business dan /me (02 §4).
class ProfileApi {
  final Dio _dio;

  const ProfileApi(this._dio);

  Future<BusinessModel> getBusiness() async {
    final res = await _dio.get('/business');
    final body = res.data as Map<String, dynamic>;
    return BusinessModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<BusinessModel> updateBusiness({
    required String name,
    String? address,
    String? phone,
  }) async {
    final trimmedAddr = address?.trim();
    final trimmedPhone = phone?.trim();
    final res = await _dio.put(
      '/business',
      data: {
        'name': name.trim(),
        'address': (trimmedAddr != null && trimmedAddr.isNotEmpty)
            ? trimmedAddr
            : null,
        'phone': (trimmedPhone != null && trimmedPhone.isNotEmpty)
            ? trimmedPhone
            : null,
      },
    );
    final body = res.data as Map<String, dynamic>;
    return BusinessModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<MeProfileModel> getMe() async {
    final res = await _dio.get('/me');
    final body = res.data as Map<String, dynamic>;
    return MeProfileModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<MeProfileModel> updateMe({required String name}) async {
    final res = await _dio.put('/me', data: {'name': name.trim()});
    final body = res.data as Map<String, dynamic>;
    return MeProfileModel.fromJson(body['data'] as Map<String, dynamic>);
  }
}
