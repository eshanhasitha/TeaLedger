import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/database/database_tables.dart';
import '../../../core/database/local_database.dart';
import 'collection_request_model.dart';

class CollectionRequestRepository {
  CollectionRequestRepository(this._apiClient, this.collectorUserId);

  final ApiClient _apiClient;
  final String collectorUserId;

  Future<List<CollectionRequest>> getRequests({
    CollectionRequestStatus? status,
    bool todayOnly = false,
  }) async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.every((result) => result == ConnectivityResult.none)) {
      final cached = await getCachedRequests();
      if (cached.isEmpty) {
        throw StateError(
          'No collection requests are saved on this device. Connect once to load requests.',
        );
      }
      return _applyFilters(cached, status: status, todayOnly: todayOnly);
    }

    List<dynamic> rows;
    try {
      final response = await _apiClient.dio.get(
        ApiEndpoints.collectorCollectionRequests,
      );
      if (response.data is! List) {
        throw const FormatException('Unexpected collection request response.');
      }
      rows = List<dynamic>.from(response.data as List);
      await _cacheRows(rows);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        rethrow;
      }
      rows = await _readCachedRows();
      if (rows.isEmpty) {
        throw StateError(
          'No collection requests are saved on this device. Connect once to load requests.',
        );
      }
    }

    final requests = rows
        .map(
          (item) => CollectionRequest.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
    return _applyFilters(requests, status: status, todayOnly: todayOnly);
  }

  Future<List<CollectionRequest>> getCachedRequests() async {
    final rows = await _readCachedRows();
    return rows
        .map(
          (item) => CollectionRequest.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  List<CollectionRequest> _applyFilters(
    List<CollectionRequest> source, {
    CollectionRequestStatus? status,
    required bool todayOnly,
  }) {
    var requests = source;
    if (status != null) {
      requests = requests.where((request) => request.status == status).toList();
    }
    if (todayOnly) {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final end = start.add(const Duration(days: 1));
      requests = requests.where((request) {
        final date = request.requestedAt.toLocal();
        return !date.isBefore(start) && date.isBefore(end);
      }).toList();
    }
    return requests;
  }

  // The server returns the complete list, so requests that are missing from it
  // are removed from this device as well.
  Future<void> _cacheRows(List<dynamic> rows) async {
    final db = await LocalDatabase.instance.database;
    await db.transaction((txn) async {
      await txn.delete(
        DatabaseTables.cachedCollectionRequests,
        where: 'collectorUserId = ?',
        whereArgs: [collectorUserId],
      );

      final batch = txn.batch();
      for (final row in rows) {
        if (row is! Map || row['id'] == null) continue;
        batch.insert(
          DatabaseTables.cachedCollectionRequests,
          _cacheEntry(row),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> _cacheSingleRequest(Map<String, dynamic> row) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(
      DatabaseTables.cachedCollectionRequests,
      _cacheEntry(row),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Map<String, Object?> _cacheEntry(Map<dynamic, dynamic> row) => {
    'collectorUserId': collectorUserId,
    'requestId': row['id'].toString(),
    'payload': jsonEncode(row),
    'cachedAt': DateTime.now().toUtc().toIso8601String(),
  };

  Future<List<dynamic>> _readCachedRows() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      DatabaseTables.cachedCollectionRequests,
      where: 'collectorUserId = ?',
      whereArgs: [collectorUserId],
      orderBy: 'cachedAt DESC',
    );
    return rows.map((row) => jsonDecode(row['payload']! as String)).toList();
  }

  Future<CollectionRequest> decideRequest({
    required String requestId,
    required String decision,
    String? note,
  }) async {
    final response = await _apiClient.dio.patch(
      ApiEndpoints.decideCollectionRequest(requestId),
      data: {
        'decision': decision,
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
      },
    );

    final row = Map<String, dynamic>.from(response.data as Map);
    final updated = CollectionRequest.fromJson(row);

    try {
      await _cacheSingleRequest(row);
    } catch (_) {
      // The server has already saved the decision. A local cache problem must
      // not report it as failed.
    }

    return updated;
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }

      switch (error.response?.statusCode) {
        case 400:
          return 'The request decision is invalid.';
        case 401:
          return 'Your session has expired. Please log in again.';
        case 403:
          return 'You are not allowed to manage this request.';
        case 404:
          return 'The collection request was not found.';
        case 409:
          return 'This request has already been processed. Refresh the list.';
        case 500:
          return 'Server error. Please try again later.';
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Cannot connect to TeaLedger. Check your internet connection.';
      }
    }

    if (error is FormatException) {
      return error.message;
    }

    if (error is StateError) {
      return error.message;
    }

    return 'Something went wrong. Please try again.';
  }
}
