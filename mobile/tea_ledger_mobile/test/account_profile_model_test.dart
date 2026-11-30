import 'package:flutter_test/flutter_test.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_models.dart';

void main() {
  group('UserProfile', () {
    test('parses a farmer profile correctly', () {
      final profile = UserProfile.fromJson({
        'userId': 'user-100',
        'fullName': 'Test Farmer',
        'phoneNumber': '0771234567',
        'role': 'Farmer',
        'isActive': true,
        'farmerId': 'farmer-100',
        'farmerCode': 'FARM001',
        'collectorId': null,
        'collectorCode': null,
      });

      expect(profile.userId, 'user-100');
      expect(profile.fullName, 'Test Farmer');
      expect(profile.phoneNumber, '0771234567');
      expect(profile.role, 'Farmer');
      expect(profile.isActive, isTrue);
      expect(profile.farmerCode, 'FARM001');
      expect(profile.collectorCode, isNull);
    });

    test('parses a collector profile correctly', () {
      final profile = UserProfile.fromJson({
        'userId': 'user-200',
        'fullName': 'Test Collector',
        'phoneNumber': '0711234567',
        'role': 'Collector',
        'isActive': true,
        'farmerId': null,
        'farmerCode': null,
        'collectorId': 'collector-200',
        'collectorCode': 'COL001',
      });

      expect(profile.role, 'Collector');
      expect(profile.collectorCode, 'COL001');
      expect(profile.farmerCode, isNull);
    });

    test('parses inactive accounts', () {
      final profile = UserProfile.fromJson({
        'userId': 'user-300',
        'fullName': 'Inactive Farmer',
        'phoneNumber': '0701234567',
        'role': 'Farmer',
        'isActive': false,
      });

      expect(profile.isActive, isFalse);
    });
  });
}
