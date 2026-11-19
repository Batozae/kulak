import 'package:dio/dio.dart';

/// Kelas hierarki tertutup (sealed) untuk seluruh galat API Kulak (Dokumen 05 Bagian 3 & Dokumen 02 Bagian 3).
sealed class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;

  /// Memetakan [DioException] menjadi turunan [ApiException] bertipe sesuai kontrak API 02.
  factory ApiException.fromDioException(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    String defaultMessage = 'Terjadi kesalahan pada sistem.';
    if (data is Map &&
        data['message'] is String &&
        (data['message'] as String).isNotEmpty) {
      defaultMessage = data['message'] as String;
    }

    if (statusCode != null) {
      switch (statusCode) {
        case 401:
          return UnauthorizedException(
            data is Map && data['message'] != null
                ? data['message'].toString()
                : 'Sesi telah berakhir atau tidak sah.',
          );

        case 403:
          final code = data is Map ? data['code']?.toString() : null;
          return ForbiddenException(
            message: data is Map && data['message'] != null
                ? data['message'].toString()
                : 'Akses ditolak.',
            code: code,
          );

        case 404:
          return NotFoundException(
            data is Map && data['message'] != null
                ? data['message'].toString()
                : 'Data tidak ditemukan.',
          );

        case 409:
          String? code;
          int? productId;
          int? available;

          if (data is Map) {
            code = data['code']?.toString();
            if (data['product_id'] != null) {
              productId = int.tryParse(data['product_id'].toString());
            }
            if (data['available'] != null) {
              available = int.tryParse(data['available'].toString());
            }
          }

          return ConflictException(
            message: defaultMessage,
            code: code,
            productId: productId,
            available: available,
          );

        case 422:
          final fieldErrors = <String, List<String>>{};
          if (data is Map && data['errors'] is Map) {
            (data['errors'] as Map).forEach((key, value) {
              if (value is List) {
                fieldErrors[key.toString()] = value
                    .map((e) => e.toString())
                    .toList();
              } else if (value != null) {
                fieldErrors[key.toString()] = [value.toString()];
              }
            });
          }

          return ValidationException(
            message: defaultMessage,
            fieldErrors: fieldErrors,
          );

        case 429:
          return const RateLimitException(
            'Terlalu banyak percobaan, coba lagi beberapa saat.',
          );

        default:
          return UnknownApiException(
            message: defaultMessage,
            statusCode: statusCode,
            originalError: error,
          );
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        );
      case DioExceptionType.cancel:
        return const UnknownApiException(message: 'Permintaan dibatalkan.');
      default:
        return UnknownApiException(
          message: error.message ?? 'Terjadi kesalahan jaringan.',
          originalError: error,
        );
    }
  }
}

/// Galat 401: Token tidak ada atau telah kedaluwarsa.
class UnauthorizedException extends ApiException {
  const UnauthorizedException([
    super.message = 'Sesi telah berakhir atau tidak sah.',
  ]);
}

/// Galat 403: Akses ditolak karena peran tidak sesuai atau wajib ganti PIN.
class ForbiddenException extends ApiException {
  final String? code;

  const ForbiddenException({String message = 'Akses ditolak.', this.code})
    : super(message);

  bool get isPinChangeRequired => code == 'pin_change_required';
}

/// Galat 404: Sumber daya tidak ditemukan atau milik bisnis lain.
class NotFoundException extends ApiException {
  const NotFoundException([super.message = 'Data tidak ditemukan.']);
}

/// Galat 409: Konflik data atau status (misal: stok kurang dengan code 'insufficient_stock').
class ConflictException extends ApiException {
  final String? code;
  final int? productId;
  final int? available;

  const ConflictException({
    String message = 'Terjadi konflik data.',
    this.code,
    this.productId,
    this.available,
  }) : super(message);

  bool get isInsufficientStock => code == 'insufficient_stock';
}

/// Galat 422: Validasi input gagal dengan rincian galat per field.
class ValidationException extends ApiException {
  final Map<String, List<String>> fieldErrors;

  const ValidationException({
    String message = 'Data yang dikirim tidak valid.',
    this.fieldErrors = const {},
  }) : super(message);

  String? firstErrorFor(String field) => fieldErrors[field]?.firstOrNull;
}

/// Galat 429: Terlalu banyak percobaan (rate limit/throttle).
class RateLimitException extends ApiException {
  const RateLimitException([
    super.message = 'Terlalu banyak percobaan, coba lagi beberapa saat.',
  ]);
}

/// Galat koneksi jaringan, batas waktu (timeout), atau ketiadaan internet.
class NetworkException extends ApiException {
  const NetworkException([
    super.message = 'Tidak dapat terhubung ke jaringan internet.',
  ]);
}

/// Galat yang tidak diketahui atau respons kode status lain di luar kontrak.
class UnknownApiException extends ApiException {
  final int? statusCode;
  final dynamic originalError;

  const UnknownApiException({
    String message = 'Terjadi kesalahan yang tidak diketahui.',
    this.statusCode,
    this.originalError,
  }) : super(message);
}
