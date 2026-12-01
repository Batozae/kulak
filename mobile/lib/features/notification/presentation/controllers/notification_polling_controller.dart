import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session_provider.dart';
import '../../../approval/presentation/controllers/approval_controller.dart';
import '../../data/notification_repository.dart';

/// State tunggal polling notifikasi (hitungan belum dibaca & sinyal notifikasi baru).
class NotificationPollingState {
  final int unreadCount;
  final bool hasInitialized;
  final int newNotificationEventSeq;
  final bool isPollingActive;

  const NotificationPollingState({
    this.unreadCount = 0,
    this.hasInitialized = false,
    this.newNotificationEventSeq = 0,
    this.isPollingActive = false,
  });

  NotificationPollingState copyWith({
    int? unreadCount,
    bool? hasInitialized,
    int? newNotificationEventSeq,
    bool? isPollingActive,
  }) {
    return NotificationPollingState(
      unreadCount: unreadCount ?? this.unreadCount,
      hasInitialized: hasInitialized ?? this.hasInitialized,
      newNotificationEventSeq:
          newNotificationEventSeq ?? this.newNotificationEventSeq,
      isPollingActive: isPollingActive ?? this.isPollingActive,
    );
  }
}

/// Controller tunggal polling `GET /notifications/unread-count` tiap 30 detik.
/// Mulai saat login, berhenti saat logout, dan jeda saat aplikasi tidak aktif.
class NotificationPollingController extends Notifier<NotificationPollingState>
    with WidgetsBindingObserver {
  static const Duration pollInterval = Duration(seconds: 30);

  Timer? _timer;
  bool _isResumed = true;
  bool _observerRegistered = false;

  @override
  NotificationPollingState build() {
    if (!_observerRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _observerRegistered = true;
    }

    ref.onDispose(() {
      _stopTimer();
      if (_observerRegistered) {
        WidgetsBinding.instance.removeObserver(this);
        _observerRegistered = false;
      }
    });

    ref.listen(sessionProvider, (_, session) {
      final hasSession =
          session != null && !(session.isCashier && session.mustChangePin);
      if (!hasSession) {
        _stopTimer();
        state = const NotificationPollingState();
        return;
      }

      if (_isResumed) {
        _startTimer();
        state = state.copyWith(isPollingActive: true);
        pollNow(isInitial: !state.hasInitialized);
      }
    });

    final session = ref.read(sessionProvider);
    final hasSession =
        session != null && !(session.isCashier && session.mustChangePin);
    if (!hasSession) {
      _stopTimer();
      return const NotificationPollingState();
    }

    Future.microtask(() {
      if (_isResumed) {
        _startTimer();
        pollNow(isInitial: !state.hasInitialized);
      }
    });

    return const NotificationPollingState(isPollingActive: true);
  }

  void _startTimer() {
    if (_timer != null) return;
    _timer = Timer.periodic(pollInterval, (_) {
      pollNow(isInitial: false);
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = ref.read(sessionProvider);
    final hasSession =
        session != null && !(session.isCashier && session.mustChangePin);

    if (state == AppLifecycleState.resumed) {
      _isResumed = true;
      if (hasSession) {
        _startTimer();
        pollNow(isInitial: !this.state.hasInitialized);
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _isResumed = false;
      _stopTimer();
    }
  }

  /// Menjalankan satu tick polling secara senyap (galat jaringan tidak memunculkan dialog).
  Future<void> pollNow({bool isInitial = false}) async {
    final session = ref.read(sessionProvider);
    if (session == null || (session.isCashier && session.mustChangePin)) {
      return;
    }

    try {
      final count = await ref
          .read(notificationRepositoryProvider)
          .getUnreadCount();

      final prevCount = state.unreadCount;
      final shouldNotify =
          state.hasInitialized && !isInitial && count > prevCount;

      state = state.copyWith(
        unreadCount: count,
        hasInitialized: true,
        newNotificationEventSeq: shouldNotify
            ? state.newNotificationEventSeq + 1
            : state.newNotificationEventSeq,
        isPollingActive: _timer != null,
      );

      // Untuk Pemilik, perbarui juga jumlah persetujuan pending memakai provider modul approval.
      if (session.isOwner) {
        ref.read(approvalListControllerProvider.notifier).refresh();
      }
    } catch (_) {
      // Galat polling ditahan secara senyap dan dicoba lagi pada tick berikutnya.
    }
  }

  void decrementUnread() {
    if (state.unreadCount > 0) {
      state = state.copyWith(unreadCount: state.unreadCount - 1);
    }
  }

  void clearUnread() {
    state = state.copyWith(unreadCount: 0);
  }
}

final notificationPollingProvider =
    NotifierProvider<NotificationPollingController, NotificationPollingState>(
      NotificationPollingController.new,
    );
