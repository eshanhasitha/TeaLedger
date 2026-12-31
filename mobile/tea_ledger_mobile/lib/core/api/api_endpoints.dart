class ApiEndpoints {
  ApiEndpoints._();

  // Collector collection recording.
  static const String createCollection = '/api/collections';

  static String verifyCollectionWeight(String id) =>
      '/api/collections/$id/verify-weight';

  static const String syncOfflineCollections = '/api/sync/collections';

  static const String login = '/api/Auth/login';
  static const String currentUser = '/api/Auth/me';
  static const String profile = '/api/Profile/me';
  static const String changePassword = '/api/Auth/change-password';

  static const String farmerDashboard = '/api/dashboard/farmer';
  static const String collectorDashboard = '/api/dashboard/collector';

  // Farmer tea-ready requests.
  static const String createTeaReadyRequest = '/api/collection-requests';
  static const String myTeaReadyRequests = '/api/collection-requests/my';

  // Collector collection requests.
  static const String collectorCollectionRequests =
      '/api/collection-requests/collector';

  static String decideCollectionRequest(String id) =>
      '/api/collection-requests/$id/decision';

  // Collector assigned farmers.
  static const String collectorFarmers = '/api/collector/farmers';
  static const String collectorFarmerAccounts = '$collectorFarmers/accounts';

  static String collectorFarmerDetails(String id) =>
      '/api/collector/farmers/$id';

  // Collector profile.
  static const String collectorProfile = '/api/collector/profile';

  // Collector loans and advances.
  static const String collectorLoans = '/api/loans/collector';

  static String collectorLoanDetail(String loanId) =>
      '/api/loans/collector/$loanId';

  static String createFarmerLoan(String farmerId) =>
      '/api/loans/farmers/$farmerId';

  static String recordLoanRepayment(String loanId) =>
      '/api/loans/$loanId/repayments';

  // Farmer digital passbook.
  static const String farmerPassbook = '/api/farmers/me/passbook';

  // Notifications.
  static const String notifications = '/api/notifications';

  static String markNotificationAsRead(String id) =>
      '/api/notifications/$id/read';
  // Farmer collection details.

  static String farmerCollectionDetail(String id) => '/api/collections/$id';
  // Farmer and collector tea prices.

  static const String currentTeaPrice = '/api/tea-prices/current';

  static const String teaPriceHistory = '/api/tea-prices/history';

  static const String setMonthlyTeaPrice = '/api/tea-prices/monthly';
  // Farmer loans and deductions.

  static const String farmerLoans = '/api/loans/farmer';

  static String farmerLoanDetail(String loanId) => '/api/loans/farmer/$loanId';

  static const String farmerDeductions = '/api/deductions/farmer';

  // Collector deductions.
  static const String collectorDeductions = '/api/deductions/collector';

  static String createFarmerDeduction(String farmerId) =>
      '/api/deductions/farmers/$farmerId';

  static const String farmerSettlements = '/api/settlements/farmer';

  static String farmerSettlementDetail(String settlementId) =>
      '$farmerSettlements/$settlementId';

  // Collector monthly settlements.
  static const String collectorSettlements = '/api/settlements/collector';

  static String collectorSettlementDetail(String id) =>
      '$collectorSettlements/$id';

  static const String generateCollectorSettlements =
      '$collectorSettlements/generate';

  // Collector reports.
  static const String collectorReportSummary = '/api/reports/collector/summary';

  static const String collectorCollectionsReport =
      '/api/reports/collector/collections';

  static const String recoveryStatus = '/api/recovery/status';

  static const String generateRecoveryCodes = '/api/recovery/generate';

  static const String recoveryReset = '/api/recovery/reset';
}
