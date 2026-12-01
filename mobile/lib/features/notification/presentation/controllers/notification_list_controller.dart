import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/notification_model.dart';
import '../../data/notification_repository.dart';
import 'notification_polling_controller.dart';

/// State daftar notifikasi pada halaman /notifications.
class NotificationListState {
  final List<NotificationModel> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final bool unreadOnly;
  final bool isLoadingMore;

  const NotificationListState({
    this.items = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.unreadOnly = false,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  NotificationListState copyWith({
    List<NotificationModel>? items,
    int? currentPage,
    int? lastPage,
    int? total,
    bool? unreadOnly,
    bool? isLoadingMore,
  }) {
    return NotificationListState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class NotificationListController extends AsyncNotifier<NotificationListState> {
  @override
  Future<NotificationListState> build() async {
    return _fetch(page: 1, unreadOnly: false);
  }

  Future<NotificationListState> _fetch({
    required int page,
    required bool unreadOnly,
  }) async {
    final res = await ref
        .read(notificationRepositoryProvider)
        .getNotifications(unreadOnly: unreadOnly, page: page);
    return NotificationListState(
      items: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
      unreadOnly: unreadOnly,
    );
  }

  Future<void> setUnreadOnly(bool unreadOnly) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(page: 1, unreadOnly: unreadOnly),
    );
  }

  Future<void> refresh() async {
    final unreadOnly = state.value?.unreadOnly ?? false;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(page: 1, unreadOnly: unreadOnly),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetch(
        page: current.currentPage + 1,
        unreadOnly: current.unreadOnly,
      );
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...next.items],
          currentPage: next.currentPage,
          lastPage: next.lastPage,
          total: next.total,
          isLoadingMore: false,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> markAsRead(NotificationModel item) async {
    if (!item.isUnread) return;
    final updated = await ref
        .read(notificationRepositoryProvider)
        .markAsRead(item.id);
    ref.read(notificationPollingProvider.notifier).decrementUnread();

    final current = state.value;
    if (current != null) {
      final nextItems = current.unreadOnly
          ? current.items.where((n) => n.id != item.id).toList()
          : current.items
                .map((n) => n.id == item.id ? updated : n)
                .toList();
      state = AsyncData(current.copyWith(items: nextItems));
    }
  }

  Future<void> markAllAsRead() async {
    await ref.read(notificationRepositoryProvider).markAllAsRead();
    ref.read(notificationPollingProvider.notifier).clearUnread();

    final current = state.value;
    if (current != null) {
      final now = DateTime.now();
      final nextItems = current.unreadOnly
          ? const <NotificationModel>[]
          : current.items
                .map((n) => n.isUnread ? n.copyWith(readAt: now) : n)
                .toList();
      state = AsyncData(current.copyWith(items: nextItems));
    }
  }
}

final notificationListControllerProvider =
    AsyncNotifierProvider<NotificationListController, NotificationListState>(
      NotificationListController.new,
    );
