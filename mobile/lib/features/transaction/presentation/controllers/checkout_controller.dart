import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/transaction_repository_impl.dart';
import '../../domain/entities/sale.dart';
import '../utils/receipt_opener.dart';
import 'cart_controller.dart';
import 'pos_catalog_controller.dart';

/// State proses checkout, pembayaran, dan struk kasir.
class CheckoutState {
  final bool isSubmitting;
  final bool isDownloadingReceipt;
  final Sale? pendingSale;
  final Sale? completedSale;

  const CheckoutState({
    this.isSubmitting = false,
    this.isDownloadingReceipt = false,
    this.pendingSale,
    this.completedSale,
  });

  CheckoutState copyWith({
    bool? isSubmitting,
    bool? isDownloadingReceipt,
    Sale? pendingSale,
    bool clearPendingSale = false,
    Sale? completedSale,
    bool clearCompletedSale = false,
  }) {
    return CheckoutState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isDownloadingReceipt: isDownloadingReceipt ?? this.isDownloadingReceipt,
      pendingSale: clearPendingSale ? null : (pendingSale ?? this.pendingSale),
      completedSale: clearCompletedSale
          ? null
          : (completedSale ?? this.completedSale),
    );
  }
}

/// Controller alur Bayar (pending -> pay / cancel), Tunda, dan Struk PDF.
class CheckoutController extends Notifier<CheckoutState> {
  final _random = Random();
  int _seq = 0;

  @override
  CheckoutState build() => const CheckoutState();

  String _generateIdempotencyKey() {
    _seq++;
    final ts = DateTime.now().microsecondsSinceEpoch;
    final rand = _random.nextInt(0xFFFFF).toRadixString(16);
    return 'pos-$ts-$_seq-$rand';
  }

  /// Langkah 1 Bayar: membuat transaksi pending di server agar harga & promo dihitung server.
  /// Mengembalikan ({Sale? sale, String? errorMessage}).
  Future<({Sale? sale, String? errorMessage})> startPayment() async {
    if (state.isSubmitting) return (sale: null, errorMessage: null);

    final cart = ref.read(cartControllerProvider);
    if (cart.isEmpty) {
      return (sale: null, errorMessage: 'Keranjang belanja masih kosong.');
    }

    state = state.copyWith(isSubmitting: true);
    final idempotencyKey = _generateIdempotencyKey();

    try {
      final sale = await ref
          .read(transactionRepositoryProvider)
          .createSale(
            idempotencyKey: idempotencyKey,
            status: 'pending',
            customerId: cart.selectedCustomer?.id,
            items: cart.items
                .map((i) => (productId: i.product.id, qty: i.qty))
                .toList(),
          );
      state = state.copyWith(isSubmitting: false, pendingSale: sale);
      return (sale: sale, errorMessage: null);
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false);
      return (sale: null, errorMessage: _mapError(e));
    } catch (_) {
      state = state.copyWith(isSubmitting: false);
      return (
        sale: null,
        errorMessage: 'Gagal memproses transaksi. Silakan coba lagi.',
      );
    }
  }

  /// Langkah 3 Konfirmasi Bayar: POST /sales/{id}/pay.
  Future<({Sale? sale, String? errorMessage, bool isStockConflict})>
  confirmPayment({
    required int saleId,
    required String method,
    required int amount,
    String? reference,
    bool clearCartOnSuccess = true,
    Sale? existingPendingSale,
  }) async {
    if (state.isSubmitting) {
      return (sale: null, errorMessage: null, isStockConflict: false);
    }

    state = state.copyWith(isSubmitting: true);

    try {
      final paidSale = await ref
          .read(transactionRepositoryProvider)
          .paySale(
            saleId,
            method: method,
            amount: amount,
            reference: reference,
          );

      if (clearCartOnSuccess) {
        ref.read(cartControllerProvider.notifier).clear();
      }
      // Segarkan stok katalog setelah transaksi selesai bila sudah dimuat
      if (ref.exists(posCatalogControllerProvider)) {
        ref.read(posCatalogControllerProvider.notifier).refresh();
      }

      state = state.copyWith(
        isSubmitting: false,
        clearPendingSale: true,
        completedSale: paidSale,
      );
      return (sale: paidSale, errorMessage: null, isStockConflict: false);
    } on ConflictException catch (e) {
      state = state.copyWith(isSubmitting: false);
      if (e.code == 'insufficient_stock' && e.productId != null) {
        if (existingPendingSale != null) {
          final matched = existingPendingSale.items
              .where((i) => i.productId == e.productId)
              .firstOrNull;
          final name = matched?.nameSnapshot ?? 'produk';
          return (
            sale: null,
            errorMessage:
                'Stok $name tidak mencukupi (tersedia: ${e.available ?? 0}).',
            isStockConflict: true,
          );
        }

        final msg = ref
            .read(cartControllerProvider.notifier)
            .applyInsufficientStock(e.productId!, e.available ?? 0);
        // Batalkan pending sale dari POS agar tidak tertinggal di daftar pending
        await _cancelSilently(saleId);
        state = state.copyWith(clearPendingSale: true);
        return (sale: null, errorMessage: msg, isStockConflict: true);
      }
      return (sale: null, errorMessage: e.message, isStockConflict: false);
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false);
      return (sale: null, errorMessage: _mapError(e), isStockConflict: false);
    } catch (_) {
      state = state.copyWith(isSubmitting: false);
      return (
        sale: null,
        errorMessage: 'Gagal menyelesaikan pembayaran. Silakan coba lagi.',
        isStockConflict: false,
      );
    }
  }

  /// Menutup sheet bayar tanpa membayar: POST /sales/{id}/cancel.
  Future<void> cancelPendingSale(int saleId) async {
    await _cancelSilently(saleId);
    state = state.copyWith(clearPendingSale: true);
  }

  Future<void> _cancelSilently(int saleId) async {
    try {
      await ref.read(transactionRepositoryProvider).cancelSale(saleId);
    } catch (_) {
      // Abaikan galat pembatalan latar belakang
    }
  }

  /// Tombol Tunda: POST /sales status=pending lalu kosongkan keranjang.
  Future<({Sale? sale, String? errorMessage})> holdTransaction() async {
    if (state.isSubmitting) return (sale: null, errorMessage: null);

    final cart = ref.read(cartControllerProvider);
    if (cart.isEmpty) {
      return (sale: null, errorMessage: 'Keranjang belanja masih kosong.');
    }

    state = state.copyWith(isSubmitting: true);
    final idempotencyKey = _generateIdempotencyKey();

    try {
      final sale = await ref
          .read(transactionRepositoryProvider)
          .createSale(
            idempotencyKey: idempotencyKey,
            status: 'pending',
            customerId: cart.selectedCustomer?.id,
            items: cart.items
                .map((i) => (productId: i.product.id, qty: i.qty))
                .toList(),
          );
      ref.read(cartControllerProvider.notifier).clear();
      state = state.copyWith(isSubmitting: false);
      return (sale: sale, errorMessage: null);
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false);
      return (sale: null, errorMessage: _mapError(e));
    } catch (_) {
      state = state.copyWith(isSubmitting: false);
      return (
        sale: null,
        errorMessage: 'Gagal menunda transaksi. Silakan coba lagi.',
      );
    }
  }

  /// Mengunduh struk PDF via dio (bytes + Bearer) lalu membukanya sebagai Blob URL di tab baru.
  Future<String?> openReceipt(int saleId, {String? invoiceNo}) async {
    if (state.isDownloadingReceipt) return null;
    state = state.copyWith(isDownloadingReceipt: true);

    try {
      final bytes = await ref
          .read(transactionRepositoryProvider)
          .getReceiptPdf(saleId);
      await openPdfBytes(bytes, '${invoiceNo ?? 'struk-$saleId'}.pdf');
      state = state.copyWith(isDownloadingReceipt: false);
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(isDownloadingReceipt: false);
      return e.message;
    } catch (_) {
      state = state.copyWith(isDownloadingReceipt: false);
      return 'Gagal mengunduh struk PDF.';
    }
  }

  void resetCompleted() {
    state = state.copyWith(clearCompletedSale: true);
  }

  String _mapError(ApiException e) {
    if (e is ConflictException &&
        e.code == 'insufficient_stock' &&
        e.productId != null) {
      return ref
          .read(cartControllerProvider.notifier)
          .applyInsufficientStock(e.productId!, e.available ?? 0);
    }
    if (e is ValidationException) {
      if (e.fieldErrors.isNotEmpty) {
        return e.fieldErrors.values.first.first;
      }
      return e.message;
    }
    if (e is NetworkException) {
      return 'Tidak dapat terhubung ke server. Periksa jaringan Anda.';
    }
    return e.message;
  }
}

final checkoutControllerProvider =
    NotifierProvider<CheckoutController, CheckoutState>(
      CheckoutController.new,
    );
