import 'package:dio/dio.dart';

import 'models/notification_model.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint /notifications/* (02 §4).
class NotificationApi {
  final Dio _dio;

  const NotificationApi(this._dio);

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
    final res = await _dio.get(
      '/notifications',
      queryParameters: {
        'page': page,
        if (unreadOnly) 'unread': 1,
      },
    );
    final body = res.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<int> getUnreadCount() async {
    final res = await _dio.get('/notifications/unread-count');
    final body = res.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>? ?? const {};
    return (data['count'] as num?)?.toInt() ?? 0;
  }

  Future<NotificationModel> markAsRead(int id) async {
    final res = await _dio.post('/notifications/$id/read');
    final body = res.data as Map<String, dynamic>;
    return NotificationModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<int> markAllAsRead() async {
    final res = await _dio.post('/notifications/read-all');
    final body = res.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>? ?? const {};
    return (data['count'] as num?)?.toInt() ?? 0;
  }
}
