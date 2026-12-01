import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import 'models/notification_model.dart';
import 'notification_api.dart';

/// Repository konkret modul Notifikasi (modul ringkas, 05_FRONTEND §2).
class NotificationRepository {
  final NotificationApi _api;

  NotificationRepository(this._api);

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

  Future<
    ({
      List<NotificationModel> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getNotifications({
    bool unreadOnly = false,
    int page = 1,
  }) async {
    try {
      return await _api.getNotifications(unreadOnly: unreadOnly, page: page);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      return await _api.getUnreadCount();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<NotificationModel> markAsRead(int id) async {
    try {
      return await _api.markAsRead(id);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<int> markAllAsRead() async {
    try {
      return await _api.markAllAsRead();
    } catch (e) {
      _handleError(e);
    }
  }
}

final notificationApiProvider = Provider<NotificationApi>((ref) {
  return NotificationApi(ref.watch(dioProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(notificationApiProvider));
});
