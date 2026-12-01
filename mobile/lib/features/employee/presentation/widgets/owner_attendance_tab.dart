import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/employee_models.dart';
import '../controllers/attendance_controller.dart';
import 'employee_report_filter_bar.dart';

/// Tab Absensi Pemilik di halaman Pegawai.
class OwnerAttendanceTab extends ConsumerWidget {
  const OwnerAttendanceTab({super.key});

  String _formatMinutes(int? minutes) {
    if (minutes == null) return '-';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m mnt';
    if (m == 0) return '$h jam';
    return '$h jam $m mnt';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(ownerAttendanceControllerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const EmployeeReportFilterBar(),
        Expanded(
          child: asyncState.when(
            loading: () =>
                const StateView.loading(message: 'Memuat laporan absensi...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat laporan absensi.',
              onRetry: () => ref
                  .read(ownerAttendanceControllerProvider.notifier)
                  .refresh(),
            ),
            data: (data) {
              if (data.summary.isEmpty && data.records.isEmpty) {
                return const StateView.empty(
                  message:
                      'Tidak ada catatan absensi pada rentang yang dipilih.',
                  icon: Icons.event_busy_outlined,
                );
              }
              return RefreshIndicator(
                onRefresh: () => ref
                    .read(ownerAttendanceControllerProvider.notifier)
                    .refresh(),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (data.summary.isNotEmpty) ...[
                      Text(
                        'Ringkasan per kasir',
                        style: AppTextStyles.sectionTitle,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final item in data.summary) ...[
                        _SummaryTile(
                          item: item,
                          durationLabel: _formatMinutes(item.totalMinutes),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      const SizedBox(height: AppSpacing.md),
                    ],
                    Text('Riwayat absensi', style: AppTextStyles.sectionTitle),
                    const SizedBox(height: AppSpacing.sm),
                    if (data.records.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        child: StateView.empty(
                          message:
                              'Tidak ada log masuk/pulang pada periode ini.',
                          icon: Icons.access_time_outlined,
                        ),
                      )
                    else ...[
                      for (final record in data.records) ...[
                        _AttendanceRecordTile(
                          record: record,
                          durationLabel: _formatMinutes(record.durationMinutes),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (data.hasMore)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: KButton(
                            text: 'Muat lebih banyak',
                            variant: KButtonVariant.text,
                            isLoading: data.isLoadingMore,
                            onPressed: () => ref
                                .read(
                                  ownerAttendanceControllerProvider.notifier,
                                )
                                .loadMore(),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final AttendanceReportItemModel item;
  final String durationLabel;

  const _SummaryTile({required this.item, required this.durationLabel});

  @override
  Widget build(BuildContext context) {
    return KCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.userName, style: AppTextStyles.bodyBold),
                const SizedBox(height: 2),
                Text(
                  '${item.daysPresent} hari hadir • Total $durationLabel',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (item.openCount > 0)
            KBadge(
              text: '${item.openCount} aktif',
              variant: KBadgeVariant.success,
            ),
        ],
      ),
    );
  }
}

class _AttendanceRecordTile extends StatelessWidget {
  final AttendanceModel record;
  final String durationLabel;

  const _AttendanceRecordTile({
    required this.record,
    required this.durationLabel,
  });

  @override
  Widget build(BuildContext context) {
    final localIn = record.clockIn.toLocal();
    final localOut = record.clockOut?.toLocal();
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
                Text(record.userName, style: AppTextStyles.bodyBold),
                const SizedBox(height: 2),
                Text(
                  '${formatDate(localIn)} • $inTime - $outTime',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (record.isOpen)
            const KBadge(text: 'Berjalan', variant: KBadgeVariant.success)
          else
            Text(durationLabel, style: AppTextStyles.bodyBold),
        ],
      ),
    );
  }
}
