import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'app_scaffold.dart';
import 'glass_container.dart';
import 'k_badge.dart';
import 'k_bottom_sheet.dart';
import 'k_button.dart';
import 'k_card.dart';
import 'k_confirm_dialog.dart';
import 'k_logo.dart';
import 'k_text_field.dart';
import 'money_text.dart';
import 'state_view.dart';

/// Halaman galeri pengujian seluruh widget dan logo bersama Kulak (Fase 5).
class WidgetGalleryPage extends StatefulWidget {
  const WidgetGalleryPage({super.key});

  @override
  State<WidgetGalleryPage> createState() => _WidgetGalleryPageState();
}

class _WidgetGalleryPageState extends State<WidgetGalleryPage> {
  final _textController = TextEditingController(text: 'Contoh teks');
  final _pinController = TextEditingController(text: '123456');
  final _rupiahController = TextEditingController(text: '125000');
  int _stateViewTab = 0;

  @override
  void dispose() {
    _textController.dispose();
    _pinController.dispose();
    _rupiahController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(title: const Text('Galeri Widget Kulak')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Logo
            _buildSection(
              title: '1. Logo & Monogram',
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        KLogo(size: 48),
                        SizedBox(height: AppSpacing.xs),
                        Text('Warna', style: AppTextStyles.caption),
                      ],
                    ),
                    Column(
                      children: [
                        KLogo(size: 48, isMono: true),
                        SizedBox(height: AppSpacing.xs),
                        Text('Mono', style: AppTextStyles.caption),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Center(child: KLogo(size: 40, withWordmark: true)),
                const SizedBox(height: AppSpacing.sm),
                const Center(
                  child: KLogo(size: 40, withWordmark: true, isMono: true),
                ),
              ],
            ),

            // 2. Tipografi & Mata Uang
            _buildSection(
              title: '2. Tipografi & MoneyText',
              children: [
                const Text(
                  'Judul Layar 22/700',
                  style: AppTextStyles.screenTitle,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Judul Seksi 16/600',
                  style: AppTextStyles.sectionTitle,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text('Teks Isi Body 14/400', style: AppTextStyles.body),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Teks Keterangan Caption 12/400',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.md),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Belanja:', style: AppTextStyles.sectionTitle),
                    MoneyText(
                      amount: 1250000,
                      style: AppTextStyles.totalAmount,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Nominal Kecil:', style: AppTextStyles.body),
                    MoneyText(amount: 12500),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Nol & Negatif:', style: AppTextStyles.body),
                    Row(
                      children: [
                        MoneyText(amount: 0),
                        SizedBox(width: AppSpacing.md),
                        MoneyText(amount: -25000),
                      ],
                    ),
                  ],
                ),
              ],
            ),

            // 3. Badges
            _buildSection(
              title: '3. KBadge',
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    KBadge.stock(24),
                    KBadge.stock(0),
                    KBadge.discount('Diskon 15%'),
                    const KBadge(
                      text: 'Netral',
                      variant: KBadgeVariant.neutral,
                    ),
                  ],
                ),
              ],
            ),

            // 4. Buttons
            _buildSection(
              title: '4. KButton',
              children: [
                KButton(
                  text: 'Tombol Primer (Bayar)',
                  variant: KButtonVariant.primary,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.sm),
                KButton(
                  text: 'Tombol Sekunder (Cetak Struk)',
                  variant: KButtonVariant.secondary,
                  icon: Icons.print_outlined,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.sm),
                KButton(
                  text: 'Tombol Bahaya (Void Transaksi)',
                  variant: KButtonVariant.danger,
                  icon: Icons.delete_outline,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.sm),
                KButton(
                  text: 'Tombol Teks (Kembali)',
                  variant: KButtonVariant.text,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.sm),
                const KButton(text: 'Sedang Memproses', isLoading: true),
              ],
            ),

            // 5. Text Fields
            _buildSection(
              title: '5. KTextField',
              children: [
                KTextField(
                  controller: _textController,
                  label: 'Nama Produk',
                  hint: 'Masukkan nama produk',
                ),
                const SizedBox(height: AppSpacing.md),
                const KTextField(
                  label: 'Input dengan Galat Validasi (422)',
                  hint: 'Masukkan email',
                  errorText: 'Email tidak valid atau sudah terdaftar.',
                ),
                const SizedBox(height: AppSpacing.md),
                KTextField(
                  controller: _pinController,
                  label: 'PIN Kasir (6 Digit)',
                  isPin: true,
                  maxLength: 6,
                ),
                const SizedBox(height: AppSpacing.md),
                KTextField(
                  controller: _rupiahController,
                  label: 'Harga Jual',
                  isRupiah: true,
                ),
              ],
            ),

            // 6. Cards
            _buildSection(
              title: '6. KCard',
              children: [
                const KCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('KCard Standar', style: AppTextStyles.sectionTitle),
                      SizedBox(height: AppSpacing.xs),
                      Text(
                        'Latar Sand Beige (#ECE8DF) dengan garis tepi Outline (#D9D3C7) 1 px tanpa bayangan.',
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                KCard(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('KCard diklik'),
                        backgroundColor: AppColors.secondary,
                      ),
                    );
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'KCard Dapat Diklik (onTap)',
                        style: AppTextStyles.bodyBold,
                      ),
                      Icon(Icons.chevron_right, color: AppColors.secondary),
                    ],
                  ),
                ),
              ],
            ),

            // 7. GlassContainer
            _buildSection(
              title: '7. GlassContainer (blur on / off)',
              children: [
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      GlassContainer(
                        blur: true,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: const Center(
                          child: Text(
                            'GlassContainer (blur: true, 70% opacity)',
                            style: AppTextStyles.bodyBold,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      GlassContainer(
                        blur: false,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: const Center(
                          child: Text(
                            'GlassContainer (blur: false, 92% fallback)',
                            style: AppTextStyles.bodyBold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // 8. Dialog & Bottom Sheet
            _buildSection(
              title: '8. Dialog & Bottom Sheet',
              children: [
                KButton(
                  text: 'Buka KBottomSheet',
                  variant: KButtonVariant.secondary,
                  icon: Icons.vertical_align_top_outlined,
                  onPressed: () {
                    KBottomSheet.show(
                      context: context,
                      title: 'Detail Pembayaran',
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Total Tagihan', style: AppTextStyles.body),
                              MoneyText(amount: 75000),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          KButton(
                            text: 'Selesaikan Pembayaran',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                KButton(
                  text: 'Buka Dialog Konfirmasi Normal',
                  variant: KButtonVariant.secondary,
                  icon: Icons.help_outline,
                  onPressed: () {
                    KConfirmDialog.show(
                      context: context,
                      title: 'Simpan Perubahan?',
                      message: 'Apakah Anda yakin ingin menyimpan perubahan data katalog?',
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                KButton(
                  text: 'Buka Dialog Destruktif (Void)',
                  variant: KButtonVariant.danger,
                  icon: Icons.warning_amber_outlined,
                  onPressed: () {
                    KConfirmDialog.show(
                      context: context,
                      title: 'Void Transaksi #TRX-001',
                      message: 'Tindakan ini tidak dapat dibatalkan dan memerlukan persetujuan pemilik.',
                      confirmLabel: 'Void Sekarang',
                      isDestructive: true,
                    );
                  },
                ),
              ],
            ),

            // 9. StateView
            _buildSection(
              title: '9. StateView (Loading / Error / Kosong)',
              children: [
                Row(
                  children: [
                    _buildTabButton(0, 'Loading'),
                    const SizedBox(width: AppSpacing.xs),
                    _buildTabButton(1, 'Error'),
                    const SizedBox(width: AppSpacing.xs),
                    _buildTabButton(2, 'Kosong'),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                KCard(child: _buildCurrentStateView()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(int index, String label) {
    final isSelected = _stateViewTab == index;
    return Expanded(
      child: KButton(
        text: label,
        variant: isSelected ? KButtonVariant.primary : KButtonVariant.secondary,
        onPressed: () => setState(() => _stateViewTab = index),
      ),
    );
  }

  Widget _buildCurrentStateView() {
    switch (_stateViewTab) {
      case 0:
        return const StateView.loading(message: 'Memuat data transaksi...');
      case 1:
        return StateView.error(
          message: 'Gagal menghubungkan ke server back-end.',
          onRetry: () {},
        );
      case 2:
      default:
        return StateView.empty(
          message: 'Belum ada transaksi pada shift ini.',
          action: KButton(
            text: 'Mulai Transaksi Baru',
            variant: KButtonVariant.secondary,
            fullWidth: false,
            onPressed: () {},
          ),
        );
    }
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppSpacing.xs),
          const Divider(color: AppColors.outline),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}
