import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';

void main() {
  group('ApiException.fromDioException', () {
    test('memetakan status 401 menjadi UnauthorizedException', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/me'),
        response: Response(
          requestOptions: RequestOptions(path: '/me'),
          statusCode: 401,
          data: {'message': 'Unauthenticated.'},
        ),
      );

      final exception = ApiException.fromDioException(dioException);

      expect(exception, isA<UnauthorizedException>());
      expect(exception.message, 'Unauthenticated.');
    });

    test('memetakan status 409 konflik stok menjadi ConflictException dengan detail stok', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/sales'),
        response: Response(
          requestOptions: RequestOptions(path: '/sales'),
          statusCode: 409,
          data: {
            'message': 'Stok tidak mencukupi.',
            'code': 'insufficient_stock',
            'product_id': 42,
            'available': 3,
          },
        ),
      );

      final exception = ApiException.fromDioException(dioException);

      expect(exception, isA<ConflictException>());
      final conflict = exception as ConflictException;
      expect(conflict.message, 'Stok tidak mencukupi.');
      expect(conflict.code, 'insufficient_stock');
      expect(conflict.productId, 42);
      expect(conflict.available, 3);
      expect(conflict.isInsufficientStock, isTrue);
    });

    test('memetakan status 422 menjadi ValidationException dengan fieldErrors lengkap', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/login'),
        response: Response(
          requestOptions: RequestOptions(path: '/login'),
          statusCode: 422,
          data: {
            'message': 'Data yang dikirim tidak valid.',
            'errors': {
              'email': ['Email wajib diisi.', 'Format email salah.'],
              'password': ['Kata sandi minimal 8 karakter.'],
            },
          },
        ),
      );

      final exception = ApiException.fromDioException(dioException);

      expect(exception, isA<ValidationException>());
      final validation = exception as ValidationException;
      expect(validation.fieldErrors.containsKey('email'), isTrue);
      expect(validation.fieldErrors['email'], [
        'Email wajib diisi.',
        'Format email salah.',
      ]);
      expect(validation.firstErrorFor('email'), 'Email wajib diisi.');
      expect(
        validation.firstErrorFor('password'),
        'Kata sandi minimal 8 karakter.',
      );
    });

    test('memetakan connection timeout menjadi NetworkException', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/products'),
        type: DioExceptionType.connectionTimeout,
      );

      final exception = ApiException.fromDioException(dioException);

      expect(exception, isA<NetworkException>());
    });

    test(
      'memetakan status 403 pin_change_required menjadi ForbiddenException',
      () {
        final dioException = DioException(
          requestOptions: RequestOptions(path: '/sales'),
          response: Response(
            requestOptions: RequestOptions(path: '/sales'),
            statusCode: 403,
            data: {
              'message': 'Wajib ganti PIN terlebih dahulu.',
              'code': 'pin_change_required',
            },
          ),
        );

        final exception = ApiException.fromDioException(dioException);

        expect(exception, isA<ForbiddenException>());
        final forbidden = exception as ForbiddenException;
        expect(forbidden.isPinChangeRequired, isTrue);
      },
    );

    test('memetakan status 429 throttle menjadi RateLimitException', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/me/pin'),
        response: Response(
          requestOptions: RequestOptions(path: '/me/pin'),
          statusCode: 429,
          data: {'message': 'Too Many Attempts.'},
        ),
      );

      final exception = ApiException.fromDioException(dioException);

      expect(exception, isA<RateLimitException>());
      expect(
        exception.message,
        'Terlalu banyak percobaan, coba lagi beberapa saat.',
      );
    });
  });
}
