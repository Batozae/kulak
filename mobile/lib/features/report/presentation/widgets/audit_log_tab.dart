import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/report_models.dart';
import '../controllers/report_controller.dart';

/// Sub-tab Audit Log (/audit-logs) dengan filter aksi, pengguna, tanggal, paginasi, dan sheet before/after.
class AuditLogTab extends ConsumerStatefulWidget {
  const AuditLogTab({super.key});

  @override
  ConsumerState<AuditLogTab> createState() => _AuditLogTabState();
}

class _AuditLogTabState extends ConsumerState<AuditLogTab> {
  final _userIdController = TextEditingController();

  static const _actions = [
    'cashier.reset_pin',
    'pay_setting.update',
    'product.price_update',
    'shift.force_close',
    'stock.adjust',
    'stock.opname',
    'purchase_invoice.receive',
    'approval.approve',
    'approval.reject',
  ];

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  void _openDetail(AuditLogModel log) {
    const encoder = JsonEncoder.withIndent('  ');
    KBottomSheet.show<void>(
      context: context,
      title: 'Detail Audit Log',
      blur: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(log.action, style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Pengguna: ${log.userName ?? '-'} | ${log.createdAt != null ? formatDateTime(log.createdAt!.toLocal()) : '-'}',
                style: AppTextStyles.caption,
              ),
              if (log.subjectType != null)
                Text(
                  'Subjek: ${log.subjectType} #${log.subjectId ?? '-'}',
                  style: AppTextStyles.caption,
                ),
              const SizedBox(height: AppSpacing.md),
              const Text('Sebelum (Before)', style: AppTextStyles.bodyBold),
              const SizedBox(height: AppSpacing.xs),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  log.before != null ? encoder.convert(log.before) : '-',
                  style: AppTextStyles.caption,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Sesudah (After)', style: AppTextStyles.bodyBold),
              const SizedBox(height: AppSpacing.xs),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  log.after != null ? encoder.convert(log.after) : '-',
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auditAsync = ref.watch(auditLogControllerProvider);
    final current = auditAsync.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<String?>(
                  initialValue: current?.actionFilter,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Semua Aksi',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    filled: true,
                    fillColor: AppColors.field,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusButton,
                      ),
                      borderSide: const BorderSide(color: AppColors.outline),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Semua Aksi'),
                    ),
                    ..._actions.map(
                      (a) => DropdownMenuItem<String?>(
                        value: a,
                        child: Text(a, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (val) => ref
                      .read(auditLogControllerProvider.notifier)
                      .setFilters(action: val, clearAction: val == null),
                ),
              ),
              SizedBox(
                width: 170,
                child: KTextField(
                  controller: _userIdController,
                  hint: 'ID Pengguna',
                  keyboardType: TextInputType.number,
                  onSubmitted: (val) {
                    final parsed = int.tryParse(val.trim());
                    ref
                        .read(auditLogControllerProvider.notifier)
                        .setFilters(
                          userId: parsed,
                          clearUserId: parsed == null,
                        );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: auditAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat audit log...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat audit log.',
              onRetry: () =>
                  ref.read(auditLogControllerProvider.notifier).refresh(),
            ),
            data: (data) {
              if (data.items.isEmpty) {
                return const StateView.empty(
                  icon: Icons.history_outlined,
                  message: 'Belum ada catatan audit pada filter ini.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: data.items.length + (data.hasMore ? 1 : 0),
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  if (index >= data.items.length) {
                    return Center(
                      child: KButton(
                        text: 'Muat Lagi',
                        variant: KButtonVariant.secondary,
                        fullWidth: false,
                        isLoading: data.isLoadingMore,
                        onPressed: () => ref
                            .read(auditLogControllerProvider.notifier)
                            .loadMore(),
                      ),
                    );
                  }
                  final log = data.items[index];
                  return KCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    onTap: () => _openDetail(log),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              KBadge(
                                text: log.action,
                                variant: KBadgeVariant.secondary,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Pengguna: ${log.userName ?? '-'}',
                                style: AppTextStyles.bodyBold,
                              ),
                              if (log.createdAt != null)
                                Text(
                                  formatDateTime(log.createdAt!.toLocal()),
                                  style: AppTextStyles.caption,
                                ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
