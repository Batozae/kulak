import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/session/session_provider.dart';
import 'package:kulak/features/notification/data/models/notification_model.dart';
import 'package:kulak/features/notification/data/notification_api.dart';
import 'package:kulak/features/notification/data/notification_repository.dart';
import 'package:kulak/features/notification/presentation/controllers/notification_list_controller.dart';
import 'package:kulak/features/notification/presentation/controllers/notification_polling_controller.dart';

class FakeNotificationRepository extends NotificationRepository {
  FakeNotificationRepository() : super(NotificationApi(Dio()));

  int unreadCountResponse = 2;
  int unreadCalls = 0;

  @override
  Future<int> getUnreadCount() async {
    unreadCalls++;
    return unreadCountResponse;
  }

  @override
  Future<
    ({int currentPage, List<NotificationModel> items, int lastPage, int total})
  >
  getNotifications({bool unreadOnly = false, int page = 1}) async {
    return (
      items: [
        NotificationModel(
          id: 1,
          type: 'stock.low',
          title: 'Peringatan Stok Menipis',
          body: 'Stok produk Gula tersisa 2.',
          data: const {'product_id': 7},
          readAt: null,
          createdAt: DateTime.parse('2026-12-01T01:00:00Z'),
        ),
        NotificationModel(
          id: 2,
          type: 'cash.difference',
          title: 'Selisih Kas Shift',
          body: 'Terdapat selisih kas.',
          data: const {'shift_id': 5},
          readAt: DateTime.parse('2026-12-01T01:05:00Z'),
          createdAt: DateTime.parse('2026-12-01T01:00:00Z'),
        ),
      ],
      currentPage: 1,
      lastPage: 1,
      total: 2,
    );
  }

  @override
  Future<NotificationModel> markAsRead(int id) async {
    return NotificationModel(
      id: id,
      type: 'stock.low',
      title: 'Peringatan Stok Menipis',
      body: 'Stok produk Gula tersisa 2.',
      data: const {'product_id': 7},
      readAt: DateTime.parse('2026-12-01T01:10:00Z'),
    );
  }

  @override
  Future<int> markAllAsRead() async => 1;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'NotificationModel.fromJson memetakan JSON sesuai NotificationResource',
    () {
      final json = {
        'id': 12,
        'type': 'approval.requested',
        'title': 'Pengajuan Persetujuan',
        'body': 'Kasir Budi mengajukan refund untuk transaksi.',
        'data': {'approval_id': 9, 'sale_id': 33},
        'read_at': null,
        'created_at': '2026-12-01T01:00:00Z',
      };

      final model = NotificationModel.fromJson(json);
      expect(model.id, 12);
      expect(model.type, 'approval.requested');
      expect(model.isUnread, isTrue);
      expect(model.approvalId, 9);
      expect(model.saleId, 33);
    },
  );

  test('polling mulai saat login, berhenti saat logout, dan snackbar hanya saat hitungan naik', () {
    fakeAsync((async) {
      final repo = FakeNotificationRepository()..unreadCountResponse = 1;
      final container = ProviderContainer(
        overrides: [notificationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Awal tanpa sesi: tidak polling
      final sub = container.listen(notificationPollingProvider, (_, _) {});
      addTearDown(sub.close);
      async.flushMicrotasks();
      expect(repo.unreadCalls, 0);

      // Login sebagai kasir (agar tidak memicu refresh approval pemilik)
      container
          .read(sessionProvider.notifier)
          .setSession(
            const SessionState(
              token: 'tok',
              role: UserRole.cashier,
              mustChangePin: false,
            ),
          );
      async.flushMicrotasks();
      expect(repo.unreadCalls, 1);
      expect(container.read(notificationPollingProvider).unreadCount, 1);
      // Polling pertama tidak memicu event snackbar
      expect(
        container.read(notificationPollingProvider).newNotificationEventSeq,
        0,
      );

      // Tick 30 detik berikutnya dengan count naik -> memicu event snackbar
      repo.unreadCountResponse = 3;
      async.elapse(const Duration(seconds: 30));
      expect(repo.unreadCalls, 2);
      expect(container.read(notificationPollingProvider).unreadCount, 3);
      expect(
        container.read(notificationPollingProvider).newNotificationEventSeq,
        1,
      );

      // Tick 30 detik berikutnya dengan count sama -> tidak memicu event baru
      async.elapse(const Duration(seconds: 30));
      expect(repo.unreadCalls, 3);
      expect(
        container.read(notificationPollingProvider).newNotificationEventSeq,
        1,
      );

      // Logout -> timer berhenti & unreadCount reset ke 0
      container.read(sessionProvider.notifier).clearSession();
      async.flushMicrotasks();
      expect(container.read(notificationPollingProvider).unreadCount, 0);
      async.elapse(const Duration(seconds: 60));
      expect(repo.unreadCalls, 3);
    });
  });

  test(
    'markAsRead mengurangi hitungan dan markAllAsRead me-nol-kan hitungan',
    () async {
      final repo = FakeNotificationRepository()..unreadCountResponse = 2;
      final container = ProviderContainer(
        overrides: [notificationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container
          .read(sessionProvider.notifier)
          .setSession(
            const SessionState(
              token: 'tok',
              role: UserRole.cashier,
              mustChangePin: false,
            ),
          );
      await container
          .read(notificationPollingProvider.notifier)
          .pollNow(isInitial: true);
      expect(container.read(notificationPollingProvider).unreadCount, 2);

      final listState = await container.read(
        notificationListControllerProvider.future,
      );
      await container
          .read(notificationListControllerProvider.notifier)
          .markAsRead(listState.items.first);
      expect(container.read(notificationPollingProvider).unreadCount, 1);

      await container
          .read(notificationListControllerProvider.notifier)
          .markAllAsRead();
      expect(container.read(notificationPollingProvider).unreadCount, 0);
    },
  );
}
