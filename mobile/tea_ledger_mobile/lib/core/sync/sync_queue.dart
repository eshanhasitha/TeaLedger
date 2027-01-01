import 'dart:math';
import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../database/database_tables.dart';
import '../database/local_database.dart';
import 'pending_operation.dart';

class SyncQueue {
  static final StreamController<void> _changes =
      StreamController<void>.broadcast();

  static Stream<void> get changes => _changes.stream;

  static void notifyChanged() => _changes.add(null);

  SyncQueue({LocalDatabase? database})
    : _local = database ?? LocalDatabase.instance;

  final LocalDatabase _local;

  Future<PendingCollectionOperation> enqueue({
    required String collectorUserId,
    required String requestId,
    required DateTime collectedAt,
    required double grossWeight,
    required double waterReduction,
    required double bagWeight,
    required double otherReduction,
    required bool requestNeedsAcceptance,
  }) async {
    final db = await _local.database;
    final existing = await db.query(
      DatabaseTables.pendingCollectionOperations,
      where: 'collectorUserId = ? AND requestId = ?',
      whereArgs: [collectorUserId, requestId],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final operation = PendingCollectionOperation.fromRow(existing.single);
      if (!operation.collectedAt.isAtSameMomentAs(collectedAt.toUtc()) ||
          operation.grossWeight != grossWeight ||
          operation.waterReduction != waterReduction ||
          operation.bagWeight != bagWeight ||
          operation.otherReduction != otherReduction ||
          operation.requestNeedsAcceptance != requestNeedsAcceptance) {
        throw StateError(
          'This request already has saved measurements awaiting sync.',
        );
      }
      return operation;
    }

    final operation = PendingCollectionOperation(
      collectorUserId: collectorUserId,
      clientOperationId: _newGuid(),
      requestId: requestId,
      collectedAt: collectedAt.toUtc(),
      grossWeight: grossWeight,
      waterReduction: waterReduction,
      bagWeight: bagWeight,
      otherReduction: otherReduction,
      requestNeedsAcceptance: requestNeedsAcceptance,
      attempts: 0,
      status: 'pending',
    );
    await db.insert(
      DatabaseTables.pendingCollectionOperations,
      {
        ...operation.toRow(),
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    notifyChanged();
    return operation;
  }

  Future<List<PendingCollectionOperation>> pending(
    String collectorUserId,
  ) async {
    final db = await _local.database;
    final rows = await db.query(
      DatabaseTables.pendingCollectionOperations,
      where: 'collectorUserId = ? AND status != ?',
      whereArgs: [collectorUserId, 'synced'],
      orderBy: 'createdAt ASC',
    );
    return rows.map(PendingCollectionOperation.fromRow).toList();
  }

  Future<int> pendingCount(String collectorUserId) async {
    final db = await _local.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM ${DatabaseTables.pendingCollectionOperations} '
      'WHERE collectorUserId = ? AND status != ?',
      [collectorUserId, 'synced'],
    );
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  Future<List<PendingCollectionOperation>> all(String collectorUserId) async {
    final db = await _local.database;
    final rows = await db.query(
      DatabaseTables.pendingCollectionOperations,
      where: 'collectorUserId = ?',
      whereArgs: [collectorUserId],
      orderBy: 'createdAt DESC',
      limit: 100,
    );
    return rows.map(PendingCollectionOperation.fromRow).toList();
  }

  Future<PendingCollectionOperation?> forRequest({
    required String collectorUserId,
    required String requestId,
  }) async {
    final db = await _local.database;
    final rows = await db.query(
      DatabaseTables.pendingCollectionOperations,
      where: 'collectorUserId = ? AND requestId = ?',
      whereArgs: [collectorUserId, requestId],
      limit: 1,
    );
    return rows.isEmpty
        ? null
        : PendingCollectionOperation.fromRow(rows.single);
  }

  Future<void> failed(String operationId, Object error) async {
    final db = await _local.database;
    await db.rawUpdate(
      'UPDATE ${DatabaseTables.pendingCollectionOperations} '
      "SET attempts = attempts + 1, lastError = ?, status = 'failed' "
      'WHERE clientOperationId = ?',
      [error.toString(), operationId],
    );
    notifyChanged();
  }

  Future<void> remove(String operationId) async {
    final db = await _local.database;
    await db.delete(
      DatabaseTables.pendingCollectionOperations,
      where: 'clientOperationId = ?',
      whereArgs: [operationId],
    );
    notifyChanged();
  }

  Future<void> markSynced(String operationId) async {
    final db = await _local.database;
    await db.update(
      DatabaseTables.pendingCollectionOperations,
      {
        'status': 'synced',
        'syncedAt': DateTime.now().toUtc().toIso8601String(),
        'lastError': null,
      },
      where: 'clientOperationId = ?',
      whereArgs: [operationId],
    );
    notifyChanged();
  }

  String _newGuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
