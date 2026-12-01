import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/employee_models.dart';
import '../controllers/attendance_controller.dart';

/// Halaman Absensi khusus Kasir (/attendance).
class CashierAttendancePage extends ConsumerStatefulWidget {
  const CashierAttendancePage({super.key});

  @override
  ConsumerState<CashierAttendancePage> createState() =>
      _CashierAttendancePageState();
}

class _CashierAttendancePageState extends ConsumerState<CashierAttendancePage> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _handleClockIn() async {
    final err = await ref
        .read(cashierAttendanceControllerProvider.notifier)
        .clockIn();
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Absen masuk berhasil dicatat.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _handleClockOut() async {
    final err = await ref
        .read(cashierAttendanceControllerProvider.notifier)
        .clockOut();
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Absen pulang berhasil dicatat.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  String _formatRunningDuration(DateTime clockIn) {
    final diff = _now.difference(clockIn.toLocal());
    final safe = diff.isNegative ? Duration.zero : diff;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _formatMinutes(int? minutes) {
    if (minutes == null) return '-';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m mnt';
    if (m == 0) return '$h jam';
    return '$h jam $m mnt';
  }

  @override
  Widget build(BuildContext context) {
    final attendanceAsync = ref.watch(cashierAttendanceControllerProvider);

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(title: const Text('Absensi')),
      body: attendanceAsync.when(
        loading: () => const StateView.loading(message: 'Memuat absensi...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat data absensi.',
          onRetry: () =>
              ref.read(cashierAttendanceControllerProvider.notifier).refresh(),
        ),
        data: (state) {
          final open = state.openAttendance;
          return RefreshIndicator(
            onRefresh: () => ref
                .read(cashierAttendanceControllerProvider.notifier)
                .refresh(),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _StatusCard(
                  openAttendance: open,
                  runningDuration: open != null
                      ? _formatRunningDuration(open.clockIn)
                      : null,
                  isSubmitting: state.isSubmitting,
                  actionError: state.actionError,
                  onClockIn: _handleClockIn,
                  onClockOut: _handleClockOut,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Riwayat absensi (30 hari terakhir)',
                  style: AppTextStyles.sectionTitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (state.history.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: StateView.empty(
                      message: 'Belum ada riwayat absensi. Catatan absen masuk dan pulang Anda akan muncul di sini.',
                      icon: Icons.access_time_outlined,
                    ),
                  )
                else ...[
                  for (final item in state.history) ...[
                    _AttendanceHistoryTile(
                      item: item,
                      durationLabel: _formatMinutes(item.durationMinutes),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (state.hasMore)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: KButton(
                        text: 'Muat lebih banyak',
                        variant: KButtonVariant.text,
                        isLoading: state.isLoadingMore,
                        onPressed: () => ref
                            .read(cashierAttendanceControllerProvider.notifier)
                            .loadMore(),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final AttendanceModel? openAttendance;
  final String? runningDuration;
  final bool isSubmitting;
  final String? actionError;
  final VoidCallback onClockIn;
  final VoidCallback onClockOut;

  const _StatusCard({
    required this.openAttendance,
    required this.runningDuration,
    required this.isSubmitting,
    required this.actionError,
    required this.onClockIn,
    required this.onClockOut,
  });

  @override
  Widget build(BuildContext context) {
    final isWorking = openAttendance != null;
    final clockInStr = isWorking
        ? DateFormat('HH:mm').format(openAttendance!.clockIn.toLocal())
        : null;

    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KBadge(
                text: isWorking ? 'Sedang bekerja' : 'Belum absen',
                variant: isWorking
                    ? KBadgeVariant.success
                    : KBadgeVariant.neutral,
                icon: isWorking
                    ? Icons.check_circle_outline
                    : Icons.schedule_outlined,
              ),
              const Spacer(),
              if (isWorking && runningDuration != null)
                Text(
                  runningDuration!,
                  style: AppTextStyles.sectionTitle.copyWith(
                    color: AppColors.secondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            isWorking
                ? 'Sedang bekerja sejak $clockInStr'
                : 'Anda belum melakukan absen masuk hari ini.',
            style: AppTextStyles.bodyBold,
          ),
          if (actionError != null && actionError!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              actionError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (isWorking)
            KButton(
              text: 'Absen pulang',
              variant: KButtonVariant.secondary,
              icon: Icons.logout_outlined,
              isLoading: isSubmitting,
              onPressed: onClockOut,
            )
          else
            KButton(
              text: 'Absen masuk',
              variant: KButtonVariant.primary,
              icon: Icons.login_outlined,
              isLoading: isSubmitting,
              onPressed: onClockIn,
            ),
        ],
      ),
    );
  }
}

class _AttendanceHistoryTile extends StatelessWidget {
  final AttendanceModel item;
  final String durationLabel;

  const _AttendanceHistoryTile({
    required this.item,
    required this.durationLabel,
  });

  @override
  Widget build(BuildContext context) {
    final localIn = item.clockIn.toLocal();
    final localOut = item.clockOut?.toLocal();
    final inTime = DateFormat('HH:mm').format(localIn);
    final outTime = localOut != null
        ? DateFormat('HH:mm').format(localOut)
        : 'Aktif';

    return KCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatDate(localIn), style: AppTextStyles.bodyBold),
                const SizedBox(height: 2),
                Text(
                  '$inTime - $outTime',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (item.isOpen)
            const KBadge(text: 'Berjalan', variant: KBadgeVariant.success)
          else
            Text(
              durationLabel,
              style: AppTextStyles.bodyBold.copyWith(color: AppColors.text),
            ),
        ],
      ),
    );
  }
}
