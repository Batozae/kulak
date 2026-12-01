import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../controllers/report_export_controller.dart';

enum ReportExportTarget { summary, productsSold }

/// Bottom sheet pilihan ekspor PDF atau CSV pada tab Penjualan dan Produk.
class ReportExportSheet extends ConsumerWidget {
  const ReportExportSheet({
    super.key,
    required this.target,
  });

  final ReportExportTarget target;

  static Future<void> show(
    BuildContext context, {
    required ReportExportTarget target,
  }) {
    return KBottomSheet.show<void>(
      context: context,
      title: 'Ekspor Laporan',
      blur: false,
      child: ReportExportSheet(target: target),
    );
  }

  Future<void> _runExport(
    BuildContext context,
    WidgetRef ref,
    String format,
  ) async {
    final notifier = ref.read(reportExportControllerProvider.notifier);
    final ok = target == ReportExportTarget.summary
        ? await notifier.exportSummary(format)
        : await notifier.exportProductsSold(format);

    if (ok && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exportState = ref.watch(reportExportControllerProvider);
    final isLoading = exportState.isLoading;
    final errorMessage = exportState.hasError
        ? (exportState.error is ApiException
              ? (exportState.error as ApiException).message
              : 'Gagal mengekspor laporan. Silakan coba lagi.')
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          target == ReportExportTarget.summary
              ? 'Pilih format ekspor untuk laporan penjualan.'
              : 'Pilih format ekspor untuk laporan produk terjual.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: AppSpacing.md),
        if (errorMessage != null) ...[
          KCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColors.danger,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    errorMessage,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        KButton(
          text: 'Ekspor PDF',
          icon: Icons.picture_as_pdf_outlined,
          variant: KButtonVariant.secondary,
          isLoading: isLoading,
          onPressed: isLoading
              ? null
              : () => _runExport(context, ref, 'pdf'),
        ),
        const SizedBox(height: AppSpacing.sm),
        KButton(
          text: 'Ekspor CSV',
          icon: Icons.table_chart_outlined,
          variant: KButtonVariant.secondary,
          isLoading: isLoading,
          onPressed: isLoading
              ? null
              : () => _runExport(context, ref, 'csv'),
        ),
      ],
    );
  }
}
