import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import 'farmer_finance_model.dart';

class FarmerFinanceRepository {
  FarmerFinanceRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<FarmerFinanceData> getFinance({
    DateTime? reportingMonth,
    CancelToken? cancelToken,
  }) async {
    final date = reportingMonth ?? DateTime.now().toUtc();

    final month = DateTime.utc(date.year, date.month);

    final results = await Future.wait([
      _getLoans(cancelToken: cancelToken),

      _getDeductions(month, cancelToken: cancelToken),
    ]);

    return FarmerFinanceData(
      reportingMonth: month,

      loans: results[0] as List<FarmerLoan>,

      deductions: results[1] as List<FarmerDeduction>,
    );
  }

  Future<List<FarmerLoan>> _getLoans({CancelToken? cancelToken}) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.farmerLoans,

      cancelToken: cancelToken,
    );

    return financeList(
      response.data,
    ).map((item) => FarmerLoan.fromJson(financeObject(item))).toList();
  }

  Future<List<FarmerDeduction>> _getDeductions(
    DateTime month, {
    CancelToken? cancelToken,
  }) async {
    final firstDay = DateTime.utc(month.year, month.month, 1);

    final lastDay = DateTime.utc(month.year, month.month + 1, 0);

    final formatter = DateFormat('yyyy-MM-dd', 'en');

    final response = await _apiClient.dio.get(
      ApiEndpoints.farmerDeductions,

      queryParameters: {
        'from': formatter.format(firstDay),
        'to': formatter.format(lastDay),
      },

      cancelToken: cancelToken,
    );

    return financeList(
      response.data,
    ).map((item) => FarmerDeduction.fromJson(financeObject(item))).toList();
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 400:
          return 'Invalid finance request.';

        case 401:
          return 'Your session has expired.';

        case 403:
          return 'You cannot access finance records.';

        case 500:
          return 'Server error. Please try again.';
      }

      return 'Unable to connect. '
          'Check your internet connection.';
    }

    if (error is FormatException) {
      return 'Invalid finance information.';
    }

    return 'Unable to load finance information.';
  }
}
