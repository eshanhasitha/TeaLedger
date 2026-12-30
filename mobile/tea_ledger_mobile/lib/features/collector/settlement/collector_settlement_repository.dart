import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/auth/auth_providers.dart';
import 'collector_settlement_model.dart';

final collectorSettlementRepositoryProvider =
    Provider<CollectorSettlementRepository>((ref) {
      return CollectorSettlementRepository(ref.watch(apiClientProvider).dio);
    });

class CollectorSettlementRepository {
  CollectorSettlementRepository(this._dio);

  final Dio _dio;

  Future<List<CollectorSettlement>> getSettlements({
    required int year,
    required int month,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.collectorSettlements,
      queryParameters: {'year': year, 'month': month},
    );

    final rows = response.data as List;

    return rows
        .map(
          (item) => CollectorSettlement.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<CollectorSettlement> getSettlementDetail(String settlementId) async {
    final response = await _dio.get(
      ApiEndpoints.collectorSettlementDetail(settlementId),
    );

    return CollectorSettlement.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<SettlementGenerationResult> generateSettlements({
    required int year,
    required int month,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.generateCollectorSettlements,
      data: {'year': year, 'month': month},
    );

    return SettlementGenerationResult.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}
