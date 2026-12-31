import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_controller.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_model.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_repository.dart';

CollectionRequest _request(
  String id,
  CollectionRequestStatus status, {
  int hour = 8,
}) => CollectionRequest(
  id: id,
  farmerId: 'farmer-$id',
  farmerName: 'Farmer $id',
  farmerCode: 'F$id',
  estimatedQuantityKg: 30,
  status: status,
  requestedAt: DateTime.utc(2026, 12, 30, hour),
);

class _Repository extends Fake implements CollectionRequestRepository {
  List<CollectionRequest> requests = [
    _request('1', CollectionRequestStatus.pending, hour: 6),
    _request('2', CollectionRequestStatus.accepted),
    _request('3', CollectionRequestStatus.pending, hour: 9),
    _request('4', CollectionRequestStatus.collected),
  ];
  Object? error;
  Completer<void>? decisionGate;
  int reads = 0;
  final decisions = <String>[];

  @override
  Future<List<CollectionRequest>> getRequests({
    CollectionRequestStatus? status,
    bool todayOnly = false,
  }) async {
    reads++;
    if (error case final error?) throw error;
    return requests;
  }

  @override
  Future<CollectionRequest> decideRequest({
    required String requestId,
    required String decision,
    String? note,
  }) async {
    decisions.add('$requestId $decision');
    await decisionGate?.future;
    if (error case final error?) throw error;
    return _request(
      requestId,
      decision == 'accept'
          ? CollectionRequestStatus.accepted
          : CollectionRequestStatus.rejected,
    );
  }

  @override
  String getErrorMessage(Object error) => 'Failed';
}

void main() {
  late _Repository repository;
  late CollectionRequestController controller;

  setUp(() {
    repository = _Repository();
    controller = CollectionRequestController(repository);
  });

  List<String> ids() => controller.requests.map((item) => item.id).toList();

  test('shows pending requests first, newest on top', () async {
    await controller.refresh();

    expect(controller.selectedStatus, CollectionRequestStatus.pending);
    expect(ids(), ['3', '1']);
  });

  test('keeps the pending count when the filter changes', () async {
    await controller.refresh();

    controller.setFilter(CollectionRequestStatus.accepted);
    expect(ids(), ['2']);
    expect(controller.pendingCount, 2);

    controller.setFilter(null);
    expect(ids(), hasLength(4));
    expect(controller.pendingCount, 2);

    // Changing the filter does not load the list again.
    expect(repository.reads, 1);
  });

  test('moves an accepted request out of Pending', () async {
    await controller.refresh();
    final request = controller.requests.first;

    expect(
      await controller.decideRequest(request: request, accept: true),
      true,
    );
    expect(ids(), ['1']);
    expect(controller.pendingCount, 1);
    expect(controller.successMessage, 'Request accepted successfully.');

    controller.setFilter(CollectionRequestStatus.accepted);
    expect(ids(), containsAll(['2', '3']));
  });

  test('keeps the request pending when the decision fails', () async {
    await controller.refresh();
    repository.error = Exception();

    final saved = await controller.decideRequest(
      request: controller.requests.first,
      accept: false,
    );

    expect(saved, false);
    expect(controller.errorMessage, 'Failed');
    expect(controller.pendingCount, 2);
    expect(controller.isProcessing, false);
  });

  test('ignores a second decision and a refresh while saving', () async {
    await controller.refresh();
    final [first, second] = controller.requests;
    repository.decisionGate = Completer();

    final saving = controller.decideRequest(request: first, accept: true);

    expect(
      await controller.decideRequest(request: second, accept: false),
      false,
    );
    await controller.refresh();
    expect(repository.decisions, ['3 accept']);
    expect(repository.reads, 1);

    repository.decisionGate!.complete();
    expect(await saving, true);
  });

  test('does not send a decision for a request that is not pending', () async {
    await controller.refresh();

    final saved = await controller.decideRequest(
      request: _request('2', CollectionRequestStatus.accepted),
      accept: false,
    );

    expect(saved, false);
    expect(repository.decisions, isEmpty);
  });

  test('can be closed while a decision is being saved', () async {
    await controller.refresh();
    repository.decisionGate = Completer();
    final saving = controller.decideRequest(
      request: controller.requests.first,
      accept: true,
    );

    controller.dispose();
    repository.decisionGate!.complete();

    await expectLater(saving, completes);
  });
}
