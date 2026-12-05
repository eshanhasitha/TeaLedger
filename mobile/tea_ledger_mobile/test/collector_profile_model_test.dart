import 'package:flutter_test/flutter_test.dart';
import 'package:tea_ledger_mobile/features/collector/profile/collector_profile_model.dart';

void main() {
  group('CollectorProfile', () {
    test('parses the collector profile returned by the API', () {
      final profile = CollectorProfile.fromJson({
        'id': '11111111-1111-1111-1111-111111111111',
        'userId': '22222222-2222-2222-2222-222222222222',
        'collectorCode': 'COL-12345',
        'fullName': 'Test Collector',
        'phoneNumber': '0771234567',
        'area': 'Ratnapura',
        'isActive': true,
        'createdAt': '2026-12-01T10:00:00Z',
        'assignedFarmerCount': 12,
      });

      expect(profile.fullName, 'Test Collector');
      expect(profile.collectorCode, 'COL-12345');
      expect(profile.area, 'Ratnapura');
      expect(profile.isActive, isTrue);
      expect(profile.assignedFarmerCount, 12);
    });

    test('serializes the profile update using backend property names', () {
      const request = UpdateCollectorProfileRequest(
        fullName: 'Updated Collector',
        phoneNumber: '0771234567',
        area: 'Galle',
      );

      final json = request.toJson();

      expect(json['fullName'], 'Updated Collector');
      expect(json['phoneNumber'], '0771234567');
      expect(json['area'], 'Galle');
    });

    test('supports a collector without an assigned area', () {
      final profile = CollectorProfile.fromJson({
        'id': '11111111-1111-1111-1111-111111111111',
        'userId': '22222222-2222-2222-2222-222222222222',
        'collectorCode': 'COL-12345',
        'fullName': 'Test Collector',
        'phoneNumber': '0771234567',
        'area': null,
        'isActive': true,
        'createdAt': '2026-12-01T10:00:00Z',
        'assignedFarmerCount': 0,
      });

      expect(profile.area, isNull);
      expect(profile.assignedFarmerCount, 0);
    });
  });
}
