import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/approval/data/approval_repository_impl.dart';
import 'package:kulak/features/approval/domain/entities/approval_request.dart';
import 'package:kulak/features/approval/domain/repositories/approval_repository.dart';
import 'package:kulak/features/approval/presentation/controllers/approval_controller.dart';

class FakeApprovalRepository implements ApprovalRepository {
  final List<ApprovalRequest> _items = [
    const ApprovalRequest(
      id: 1,
      type: 'refund',
      status: 'pending',
      reason: 'Barang rusak',
      requestedByName: 'Kasir 1',
      saleId: 10,
      invoiceNo: 'INV-20261126-0001',
      refundAmount: 15000,
      refundMethod: 'cash',
    ),
  ];

  String? lastSubmittedType;
  int? lastApprovedId;
  String? lastRejectedNote;

  @override
  Future<ApprovalRequest> submitReturnRequest({
    required int saleId,
    required String type,
    required String reason,
    List<({int qty, int saleItemId})>? items,
  }) async {
    lastSubmittedType = type;
    return ApprovalRequest(
      id: 2,
      type: type,
      status: 'pending',
      reason: reason,
      requestedByName: 'Kasir 1',
      saleId: saleId,
      invoiceNo: 'INV-20261126-0002',
      refundAmount: 12000,
      refundMethod: 'cash',
    );
  }

  @override
  Future<
    ({
      int currentPage,
      List<ApprovalRequest> items,
      int lastPage,
      int total,
    })
  >
  getApprovals({String? status, int page = 1}) async {
    final filtered = status == null
        ? _items
        : _items.where((a) => a.status == status).toList();
    return (
      items: filtered,
      currentPage: 1,
      lastPage: 1,
      total: filtered.length,
    );
  }

  @override
  Future<ApprovalRequest> approve(int id, {String? note}) async {
    lastApprovedId = id;
    return ApprovalRequest(
      id: id,
      type: 'refund',
      status: 'approved',
      reason: 'Barang rusak',
      requestedByName: 'Kasir 1',
      saleId: 10,
      invoiceNo: 'INV-20261126-0001',
      refundAmount: 15000,
      refundMethod: 'cash',
      note: note,
    );
  }

  @override
  Future<ApprovalRequest> reject(int id, {required String note}) async {
    lastRejectedNote = note;
    return ApprovalRequest(
      id: id,
      type: 'refund',
      status: 'rejected',
      reason: 'Barang rusak',
      requestedByName: 'Kasir 1',
      saleId: 10,
      invoiceNo: 'INV-20261126-0001',
      refundAmount: 15000,
      refundMethod: 'cash',
      note: note,
    );
  }
}

void main() {
  test('ReturnRequestController mengajukan refund berhasil', () async {
    final repo = FakeApprovalRepository();
    final container = ProviderContainer(
      overrides: [approvalRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final res = await container
        .read(returnRequestControllerProvider.notifier)
        .submit(
          saleId: 20,
          type: 'refund',
          reason: 'Kemasan penyok',
          items: [(saleItemId: 5, qty: 1)],
        );

    expect(repo.lastSubmittedType, 'refund');
    expect(res.status, 'pending');
    expect(res.type, 'refund');
  });

  test('ApprovalListController.approve menyetujui pengajuan dan menghapus dari daftar pending', () async {
    final repo = FakeApprovalRepository();
    final container = ProviderContainer(
      overrides: [approvalRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final initial = await container.read(approvalListControllerProvider.future);
    expect(initial.approvals.length, 1);

    final decided = await container
        .read(approvalListControllerProvider.notifier)
        .approve(1, note: 'Disetujui');

    expect(repo.lastApprovedId, 1);
    expect(decided.isApproved, isTrue);
    expect(
      container.read(approvalListControllerProvider).value!.approvals,
      isEmpty,
    );
    expect(
      container.read(approvalListControllerProvider).value!.pendingCount,
      0,
    );
    expect(
      container.read(approvalListControllerProvider).value!.total,
      0,
    );
  });

  test('ApprovalListController.reject tanpa catatan ditolak validasi dan dengan catatan sukses', () async {
    final repo = FakeApprovalRepository();
    final container = ProviderContainer(
      overrides: [approvalRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(approvalListControllerProvider.future);
    final notifier = container.read(approvalListControllerProvider.notifier);

    await expectLater(
      notifier.reject(1, note: '   '),
      throwsA(isA<ValidationException>()),
    );

    final rejected = await notifier.reject(1, note: 'Tidak sesuai bukti');
    expect(repo.lastRejectedNote, 'Tidak sesuai bukti');
    expect(rejected.isRejected, isTrue);
    expect(
      container.read(approvalListControllerProvider).value!.approvals,
      isEmpty,
    );
    expect(
      container.read(approvalListControllerProvider).value!.pendingCount,
      0,
    );
    expect(
      container.read(approvalListControllerProvider).value!.total,
      0,
    );
  });
}
