import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/router/app_router.dart';
import 'package:kulak/core/session/session_provider.dart';

void main() {
  group('routerRedirect', () {
    test('Kasus 1: Pengguna tanpa sesi membuka rute terlindungi dialihkan ke /login', () {
      // Buka rute terlindungi tanpa sesi
      expect(
        routerRedirect(session: null, location: '/dashboard'),
        equals('/login'),
      );
      expect(
        routerRedirect(session: null, location: '/pos'),
        equals('/login'),
      );
      expect(
        routerRedirect(session: null, location: '/inventory'),
        equals('/login'),
      );

      // Membuka /login dan /register diizinkan
      expect(
        routerRedirect(session: null, location: '/login'),
        isNull,
      );
      expect(
        routerRedirect(session: null, location: '/register'),
        isNull,
      );
    });

    test('Kasus 2: Kasir dengan mustChangePin=true dikunci ke /change-pin', () {
      const cashierMustChange = SessionState(
        token: 'fake-token-123',
        role: UserRole.cashier,
        mustChangePin: true,
      );

      // Coba akses rute apa pun dialihkan ke /change-pin
      expect(
        routerRedirect(session: cashierMustChange, location: '/pos'),
        equals('/change-pin'),
      );
      expect(
        routerRedirect(session: cashierMustChange, location: '/login'),
        equals('/change-pin'),
      );
      expect(
        routerRedirect(session: cashierMustChange, location: '/dashboard'),
        equals('/change-pin'),
      );

      // Berada di /change-pin diizinkan
      expect(
        routerRedirect(session: cashierMustChange, location: '/change-pin'),
        isNull,
      );
    });

    test('Kasus 3: Kasir dilarang ke rute pemilik dan dialihkan ke rute kasir (/pos)', () {
      const cashierReady = SessionState(
        token: 'fake-token-456',
        role: UserRole.cashier,
        mustChangePin: false,
      );

      // Mencoba akses rute-rute milik Pemilik (Owner)
      expect(
        routerRedirect(session: cashierReady, location: '/dashboard'),
        equals('/pos'),
      );
      expect(
        routerRedirect(session: cashierReady, location: '/inventory'),
        equals('/pos'),
      );
      expect(
        routerRedirect(session: cashierReady, location: '/predictions'),
        equals('/pos'),
      );
      expect(
        routerRedirect(session: cashierReady, location: '/reports'),
        equals('/pos'),
      );
      expect(
        routerRedirect(session: cashierReady, location: '/settings'),
        equals('/pos'),
      );

      // Rute kasir sendiri diizinkan
      expect(
        routerRedirect(session: cashierReady, location: '/pos'),
        isNull,
      );
      expect(
        routerRedirect(session: cashierReady, location: '/orders'),
        isNull,
      );
      expect(
        routerRedirect(session: cashierReady, location: '/shift'),
        isNull,
      );
    });

    test('Pemilik yang sudah login dialihkan dari /login ke /dashboard', () {
      const owner = SessionState(
        token: 'owner-token-789',
        role: UserRole.owner,
        mustChangePin: false,
      );

      expect(
        routerRedirect(session: owner, location: '/login'),
        equals('/dashboard'),
      );
      expect(
        routerRedirect(session: owner, location: '/'),
        equals('/dashboard'),
      );
      expect(
        routerRedirect(session: owner, location: '/dashboard'),
        isNull,
      );
    });
  });
}
