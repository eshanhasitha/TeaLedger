import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tea_ledger_mobile/app/app.dart';
import 'package:tea_ledger_mobile/core/auth/auth_providers.dart';
import 'package:tea_ledger_mobile/core/localization/locale_controller.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_models.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_repository.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_controller.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_model.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_repository.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/collector_today_provider.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/widgets/dashboard_tea_price_card.dart';
import 'package:tea_ledger_mobile/features/collector/farmers/farmer_controller.dart';
import 'package:tea_ledger_mobile/features/collector/farmers/farmer_model.dart';
import 'package:tea_ledger_mobile/features/collector/farmers/farmer_repository.dart';

class FakeAuthRepository extends Fake implements AuthRepository {
  @override
  Future<CurrentUser> getCurrentUser() async => const CurrentUser(
    userId: '1',
    fullName: 'Test Collector',
    phoneNumber: '0771234567',
    role: 'Collector',
    isActive: true,
  );

  @override
  Future<void> logout() async {}
}

class FakeLocaleController extends Notifier<Locale>
    implements LocaleController {
  @override
  Locale build() => const Locale('en');

  @override
  Future<void> restoreLanguage() async {}

  @override
  Future<void> setLanguage(String languageCode) async {}
}

// Seven in the morning in Sri Lanka, [daysAgo] days before today.
DateTime morning(int daysAgo) {
  final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime.utc(now.year, now.month, now.day - daysAgo, 1, 30);
}

CollectionRequest testRequest(
  String id,
  String name,
  CollectionRequestStatus status, {
  int daysAgo = 0,
  String? note,
  DateTime? respondedAt,
  DateTime? acceptedAt,
  DateTime? collectedAt,
  double? finalWeightKg,
}) => CollectionRequest(
  id: '$id-47b1-4b26-8a51-8712ac680001',
  farmerId: id,
  farmerName: name,
  farmerCode: 'F001',
  estimatedQuantityKg: 30,
  numberOfBags: 3,
  status: status,
  requestedAt: morning(daysAgo),
  collectorNote: note,
  respondedAt: respondedAt,
  acceptedAt: acceptedAt,
  collectedAt: collectedAt,
  finalWeightKg: finalWeightKg,
);

class FakeRequestRepository extends Fake
    implements CollectionRequestRepository {
  List<CollectionRequest> requests = [
    testRequest('e3721042', 'Kamal Perera', CollectionRequestStatus.pending),
    testRequest(
      'e3721044',
      'Sunil Jayasuriya',
      CollectionRequestStatus.pending,
      daysAgo: 1,
    ),
    testRequest(
      'e3721041',
      'Anura Bandara',
      CollectionRequestStatus.accepted,
      note: 'Coming at noon',
    ),
  ];
  Object? error;
  final decisions = <String>[];

  @override
  Future<List<CollectionRequest>> getRequests({
    CollectionRequestStatus? status,
    bool todayOnly = false,
  }) async {
    if (error case final error?) throw error;
    return requests;
  }

  @override
  Future<CollectionRequest> decideRequest({
    required String requestId,
    required String decision,
    String? note,
  }) async {
    decisions.add('${requestId.substring(0, 8)} $decision "$note"');
    if (error case final error?) throw error;
    return testRequest(
      requestId.substring(0, 8),
      'Kamal Perera',
      decision == 'accept'
          ? CollectionRequestStatus.accepted
          : CollectionRequestStatus.rejected,
    );
  }

  @override
  String getErrorMessage(Object error) => 'Cannot connect to TeaLedger.';
}

class FakeFarmerRepository extends Fake implements FarmerRepository {
  bool fail = false;

  @override
  Future<Farmer> getFarmerDetails(String farmerId) async {
    if (fail) throw Exception();
    return Farmer(
      farmerId: farmerId,
      userId: farmerId,
      fullName: 'Kamal Perera',
      phoneNumber: '0771234567',
      farmerCode: 'F001',
      address: 'Highland Block 03',
      farmSizeHectares: 1,
      isActive: true,
      createdAt: DateTime.utc(2026),
    );
  }
}

// Opens the real app as a collector and goes to Collection Requests.
Future<void> openCollectionRequests(
  WidgetTester tester, {
  required FakeRequestRepository requests,
  FakeFarmerRepository? farmers,
  VoidCallback? onDashboardRead,
}) async {
  tester.view
    ..physicalSize = const Size(412, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        localeControllerProvider.overrideWith(FakeLocaleController.new),
        collectorTodayProvider.overrideWith((ref) async {
          onDashboardRead?.call();
          return const CollectorTodayData(requests: []);
        }),
        dashboardCurrentTeaPriceProvider.overrideWith((ref) async => null),
        collectionRequestRepositoryProvider.overrideWithValue(requests),
        farmerRepositoryProvider.overrideWithValue(
          farmers ?? FakeFarmerRepository(),
        ),
      ],
      child: const TeaLedgerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('View all collection requests'));
  await tester.pumpAndSettle();
}
