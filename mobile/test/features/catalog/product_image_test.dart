import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/features/catalog/presentation/widgets/product_image.dart';

void main() {
  group('ProductImage.resolveUrl', () {
    test('1. Mengembalikan null bila URL null atau kosong', () {
      expect(ProductImage.resolveUrl(null), isNull);
      expect(ProductImage.resolveUrl(''), isNull);
      expect(ProductImage.resolveUrl('   '), isNull);
    });

    test('2. Mempertahankan URL yang sudah absolut (http/https)', () {
      const urlHttp = 'http://example.com/api/media/products/1/kopi.jpg';
      const urlHttps = 'https://cdn.kulak.id/images/product.png';

      expect(ProductImage.resolveUrl(urlHttp), urlHttp);
      expect(ProductImage.resolveUrl(urlHttps), urlHttps);
    });

    test('3. Menggabungkan path relatif dengan base URL', () {
      // Path relatif berawalan /api/
      final resolvedApi = ProductImage.resolveUrl(
        '/api/media/products/1/test.jpg',
      );
      expect(resolvedApi, contains('/api/media/products/1/test.jpg'));
      expect(resolvedApi, startsWith('http'));

      // Path relatif berawalan /media/
      final resolvedMedia = ProductImage.resolveUrl(
        '/media/products/1/test.jpg',
      );
      expect(resolvedMedia, contains('/api/media/products/1/test.jpg'));
      expect(resolvedMedia, startsWith('http'));

      // Path relatif tanpa leading slash
      final resolvedNoSlash = ProductImage.resolveUrl(
        'media/products/1/test.jpg',
      );
      expect(resolvedNoSlash, contains('media/products/1/test.jpg'));
      expect(resolvedNoSlash, startsWith('http'));
    });
  });
}
