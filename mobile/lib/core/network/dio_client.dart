import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../session/session_provider.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

final tokenStorageProvider = Provider((_) => TokenStorage());

/// Callback opsional saat sesi berakhir (401), dapat dioverride pada test.
final onSessionExpiredProvider = Provider<void Function()>((ref) {
  return () async {
    await ref.read(tokenStorageProvider).clear();
    ref.read(sessionProvider.notifier).clearSession();
  };
});

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      headers: {'Accept': 'application/json'},
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Ambil token dari sessionProvider atau fallback tokenStorage
        final sessionToken = ref.read(sessionProvider)?.token;
        final token =
            sessionToken ?? await ref.read(tokenStorageProvider).read();

        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) async {
        final apiException = ApiException.fromDioException(err);

        // Saat 401 panggil callback sesi berakhir (Dokumen 05 Bagian 3)
        if (apiException is UnauthorizedException) {
          final onExpired = ref.read(onSessionExpiredProvider);
          onExpired();
        }

        handler.reject(
          DioException(
            requestOptions: err.requestOptions,
            response: err.response,
            type: err.type,
            error: apiException,
            message: apiException.message,
          ),
        );
      },
    ),
  );

  return dio;
});
