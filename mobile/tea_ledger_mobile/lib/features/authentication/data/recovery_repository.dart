import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/auth/auth_providers.dart';

import '../models/recovery_status.dart';

final recoveryRepositoryProvider = Provider<RecoveryRepository>((ref) {
  final authenticatedDio = ref.read(apiClientProvider).dio;

  final anonymousDio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      responseType: ResponseType.json,
    ),
  );

  ref.onDispose(() {
    anonymousDio.close(force: true);
  });

  return RecoveryRepository(authenticatedDio, anonymousDio);
});

class RecoveryRepository {
  RecoveryRepository(this._authenticatedDio, this._anonymousDio);

  final Dio _authenticatedDio;
  final Dio _anonymousDio;

  Future<RecoveryStatus> getStatus() async {
    final response = await _authenticatedDio.get(ApiEndpoints.recoveryStatus);

    return RecoveryStatus.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<List<String>> generateCodes({required String currentPassword}) async {
    final response = await _authenticatedDio.post(
      ApiEndpoints.generateRecoveryCodes,
      data: {'currentPassword': currentPassword},
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return List<String>.from(data['codes'] as List);
  }

  Future<void> resetPassword({
    required String phoneNumber,
    required String recoveryCode,
    required String newPassword,
    required String confirmNewPassword,
    CancelToken? cancelToken,
  }) async {
    await _anonymousDio.post(
      ApiEndpoints.recoveryReset,
      data: {
        'phoneNumber': phoneNumber,
        'recoveryCode': recoveryCode,
        'newPassword': newPassword,
        'confirmNewPassword': confirmNewPassword,
      },
      cancelToken: cancelToken,
    );
  }
}
