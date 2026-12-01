import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import 'models/profile_models.dart';
import 'profile_api.dart';

/// Repository konkret modul Profil Usaha & Profil Saya (modul ringkas, 05_FRONTEND §2).
class ProfileRepository {
  final ProfileApi _api;

  ProfileRepository(this._api);

  Never _handleError(Object error) {
    if (error is ApiException) throw error;
    if (error is DioException) {
      if (error.error is ApiException) throw error.error as ApiException;
      throw ApiException.fromDioException(error);
    }
    throw UnknownApiException(
      message: 'Terjadi kesalahan sistem: $error',
      originalError: error,
    );
  }

  Future<BusinessModel> getBusiness() async {
    try {
      return await _api.getBusiness();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<BusinessModel> updateBusiness({
    required String name,
    String? address,
    String? phone,
  }) async {
    try {
      return await _api.updateBusiness(
        name: name,
        address: address,
        phone: phone,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<MeProfileModel> getMe() async {
    try {
      return await _api.getMe();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<MeProfileModel> updateMe({required String name}) async {
    try {
      return await _api.updateMe(name: name);
    } catch (e) {
      _handleError(e);
    }
  }
}

final profileApiProvider = Provider<ProfileApi>((ref) {
  return ProfileApi(ref.watch(dioProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(profileApiProvider));
});
