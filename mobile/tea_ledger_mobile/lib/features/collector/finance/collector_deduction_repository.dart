import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/auth/auth_providers.dart';

import 'collector_deduction_model.dart';

final collectorDeductionRepositoryProvider =
    Provider<CollectorDeductionRepository>((ref) {
      return CollectorDeductionRepository(ref.watch(apiClientProvider));
    });

class CollectorDeductionRepository {
  CollectorDeductionRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<CollectorDeduction>> getDeductions({
    required String farmerId,
    required DateTime month,
  }) async {
    final from = DateTime(month.year, month.month, 1);

    final to = DateTime(month.year, month.month + 1, 0);

    final format = DateFormat('yyyy-MM-dd');

    final response = await _apiClient.dio.get(
      ApiEndpoints.collectorDeductions,
      queryParameters: {
        'farmerId': farmerId,
        'from': format.format(from),
        'to': format.format(to),
      },
    );

    if (response.data is! List) {
      throw const FormatException('Invalid deduction history response.');
    }

    final deductions = (response.data as List)
        .map(
          (item) => CollectorDeduction.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();

    deductions.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    return deductions;
  }

  Future<CollectorDeduction> createDeduction({
    required String farmerId,
    required CollectorDeductionCategory category,
    required String description,
    required double quantity,
    required String unit,
    required double unitPrice,
    required DateTime occurredAt,
    String? notes,
  }) async {
    final idempotencyKey = const Uuid().v4();
    final response = await _apiClient.dio.post(
      ApiEndpoints.createFarmerDeduction(farmerId),
      options: Options(
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      data: {
        'category': category.value,
        'description': description.trim(),
        'quantity': quantity,
        'unit': unit.trim(),
        'unitPrice': unitPrice,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        'notes': notes == null || notes.trim().isEmpty ? null : notes.trim(),
      },
    );

    return CollectorDeduction.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map) {
        final message = data['message'];

        if (message is String && message.trim().isNotEmpty) {
          return message;
        }

        final errors = data['errors'];

        if (errors is Map) {
          final messages = <String>[];

          for (final value in errors.values) {
            if (value is List) {
              messages.addAll(value.map((item) => item.toString()));
            }
          }

          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }
      }

      switch (error.response?.statusCode) {
        case 400:
          return 'Invalid deduction information.';
        case 401:
          return 'Your session has expired.';
        case 403:
          return 'You do not have permission '
              'to record this deduction.';
        case 404:
          return 'Farmer or API endpoint not found.';
        case 409:
          return 'The deduction could not be recorded '
              'because of a conflict.';
        case 429:
          return 'Too many requests. Try again later.';
      }

      return 'Unable to complete the request. '
          'Check your connection.';
    }

    return 'Unable to process deduction information.';
  }
}
