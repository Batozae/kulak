import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/approval/presentation/pages/approval_list_page.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/pages/change_pin_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/catalog/presentation/pages/customers_page.dart';
import '../../features/catalog/presentation/pages/inventory_page.dart';
import '../../features/catalog/presentation/pages/promos_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/employee/presentation/pages/cashier_attendance_page.dart';
import '../../features/employee/presentation/pages/employees_page.dart';
import '../../features/notification/presentation/pages/notifications_page.dart';
import '../../features/prediction/presentation/pages/prediction_detail_page.dart';
import '../../features/prediction/presentation/pages/prediction_page.dart';
import '../../features/profile/presentation/pages/business_profile_page.dart';
import '../../features/profile/presentation/pages/my_profile_page.dart';
import '../../features/report/presentation/pages/report_page.dart';
import '../../features/shift/presentation/pages/cashier_shift_page.dart';
import '../../features/shift/presentation/pages/owner_shift_detail_page.dart';
import '../../features/shift/presentation/pages/owner_shift_list_page.dart';
import '../../features/transaction/presentation/pages/pos_page.dart';
import '../../features/transaction/presentation/pages/sales_history_page.dart';
import '../session/session_provider.dart';
import '../shell/cashier_shell.dart';
import '../shell/more_tab_page.dart';
import '../shell/owner_shell.dart';
import '../widgets/widget_gallery_page.dart';

/// Kumpulan rute khusus pemilik
const Set<String> ownerRoutes = {
  '/dashboard',
  '/inventory',
  '/prediction',
  '/predictions',
  '/reports',
  '/settings',
  '/shifts',
  '/sales-history',
  '/approvals',
  '/employees',
  '/business-profile',
  '/promos',
  '/customers',
};

/// Kumpulan rute khusus kasir
const Set<String> cashierRoutes = {
  '/pos',
  '/orders',
  '/shift',
  '/cashier-more',
  '/attendance',
};

/// Logika evaluasi pengalihan (redirect) murni dan dapat diuji (Dokumen 05 Bagian 4).
String? routerRedirect({
  required SessionState? session,
  required String location,
  bool isDebug = false,
}) {
  final atLogin = location == '/login';
  final atRegister = location == '/register';
  final atChangePin = location == '/change-pin';
  final atGallery = isDebug && location == '/gallery';

  // 1. Tanpa sesi aktif: arahkan ke /login kecuali sedang membuka /login, /register, atau /gallery
  if (session == null) {
    if (atLogin || atRegister || atGallery) return null;
    return '/login';
  }

  // 2. Sesi kasir dengan kewajiban ganti PIN: kunci hanya ke /change-pin
  if (session.isCashier && session.mustChangePin) {
    if (atChangePin) return null;
    return '/change-pin';
  }

  // 3. Pengguna yang sudah login mengakses /login, /register, atau /change-pin (tanpa kewajiban)
  if (atLogin || atRegister || atChangePin) {
    return session.isOwner ? '/dashboard' : '/pos';
  }

  // 4. Root path ('/') diarahkan ke halaman awal peran masing-masing
  if (location == '/') {
    return session.isOwner ? '/dashboard' : '/pos';
  }

  // 5. Kasir dilarang ke rute pemilik (Dokumen 05 Bagian 4)
  if (session.isCashier) {
    final isOwnerRoute = ownerRoutes.any(
      (r) => location == r || location.startsWith('$r/'),
    );
    if (isOwnerRoute) {
      return '/pos';
    }
  }

  // 6. Pemilik mengakses rute kasir (pemilik tidak bertransaksi dan tidak membuka shift)
  if (session.isOwner) {
    final isCashierRoute = cashierRoutes.any(
      (r) => location == r || location.startsWith('$r/'),
    );
    if (isCashierRoute) {
      return '/dashboard';
    }
  }

  // Rute valid dan diizinkan
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);

  // Pantau sessionProvider sebagai sumber tunggal router
  ref.listen(sessionProvider, (_, _) => refresh.value++);

  // Pantau authControllerProvider agar router memproses perubahan status login/logout/restore
  ref.listen(authControllerProvider, (_, _) => refresh.value++);

  ref.onDispose(refresh.dispose);

  return GoRouter(
    refreshListenable: refresh,
    initialLocation: '/',
    redirect: (context, state) {
      // Tunggu pemulihan sesi awal dari AuthController jika sedang proses
      final auth = ref.read(authControllerProvider);
      if (auth.isLoading && auth.value == null && !auth.hasError) {
        return null;
      }

      final session = ref.read(sessionProvider);
      return routerRedirect(
        session: session,
        location: state.matchedLocation,
        isDebug: kDebugMode,
      );
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/change-pin', builder: (_, _) => const ChangePinPage()),
      if (kDebugMode)
        GoRoute(path: '/gallery', builder: (_, _) => const WidgetGalleryPage()),

      // StatefulShellRoute untuk Pemilik (Owner)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            OwnerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (_, _) => const DashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/inventory',
                builder: (_, state) {
                  final tabIndex =
                      int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
                  return InventoryPage(initialTabIndex: tabIndex);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/predictions',
                builder: (_, _) => const PredictionPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/reports', builder: (_, _) => const ReportPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const MoreTabPage(title: 'Lainnya'),
              ),
            ],
          ),
        ],
      ),

      // StatefulShellRoute untuk Kasir (Cashier)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            CashierShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/pos', builder: (_, _) => const PosPage())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (_, _) => const SalesHistoryPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/shift',
                builder: (_, _) => const CashierShiftPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cashier-more',
                builder: (_, _) => const MoreTabPage(title: 'Lainnya'),
              ),
            ],
          ),
        ],
      ),

      // Rute Khusus Pemilik: Daftar & Rincian Shift
      GoRoute(
        path: '/shifts',
        builder: (_, _) => const OwnerShiftListPage(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return OwnerShiftDetailPage(shiftId: id);
            },
          ),
        ],
      ),

      // Rute Khusus Pemilik: Riwayat Transaksi
      GoRoute(
        path: '/sales-history',
        builder: (_, _) => const SalesHistoryPage(),
      ),

      // Rute Khusus Pemilik: Persetujuan Void & Refund
      GoRoute(path: '/approvals', builder: (_, _) => const ApprovalListPage()),

      // Rute Semua Peran (Login): Notifikasi & Profil Saya
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const MyProfilePage(),
        routes: [
          GoRoute(
            path: 'change-pin',
            builder: (_, _) => const ChangePinPage(),
          ),
        ],
      ),

      // Rute Khusus Pemilik: Pegawai & Profil Usaha
      GoRoute(
        path: '/employees',
        builder: (_, _) => const EmployeesPage(),
      ),
      // Rute Khusus Kasir: Absensi
      GoRoute(
        path: '/attendance',
        builder: (_, _) => const CashierAttendancePage(),
      ),
      GoRoute(
        path: '/business-profile',
        builder: (_, _) => const BusinessProfilePage(),
      ),
      GoRoute(
        path: '/promos',
        builder: (_, _) => const PromosPage(),
      ),
      GoRoute(
        path: '/customers',
        builder: (_, _) => const CustomersPage(),
      ),

      // Rute Khusus Pemilik: Prediksi & Detail Prediksi
      GoRoute(
        path: '/prediction',
        builder: (_, _) => const PredictionPage(),
        routes: [
          GoRoute(
            path: ':productId',
            builder: (_, state) {
              final id =
                  int.tryParse(state.pathParameters['productId'] ?? '') ?? 0;
              return PredictionDetailPage(productId: id);
            },
          ),
        ],
      ),
    ],
  );
});
