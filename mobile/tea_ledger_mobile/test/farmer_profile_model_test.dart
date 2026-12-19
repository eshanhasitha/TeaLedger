import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/authentication/data/auth_models.dart';

Map<String, dynamic> profileJson() {
  return {
    'userId': 'user-001',
    'fullName': 'Kamal Perera',
    'phoneNumber': '0712345678',
    'role': 'Farmer',
    'isActive': true,
    'farmerId': 'farmer-001',
    'farmerCode': '8492',
    'address': 'Godakawela',
    'teaLandSize': 1.2,
    'assignedCollectorName': 'Nimal Silva',
    'farmerIsActive': true,
  };
}

void main() {
  group('Farmer profile model', () {
    test('parses Farmer profile information', () {
      final profile = UserProfile.fromJson(profileJson());

      expect(profile.fullName, 'Kamal Perera');
      expect(profile.farmerCode, '8492');
      expect(profile.address, 'Godakawela');
      expect(profile.teaLandSize, 1.2);

      expect(profile.assignedCollectorName, 'Nimal Silva');
    });

    test('generates initials from full name', () {
      final profile = UserProfile.fromJson(profileJson());

      expect(profile.initials, 'KP');
    });

    test('supports single-word names', () {
      final json = profileJson()..['fullName'] = 'Kamal';

      final profile = UserProfile.fromJson(json);

      expect(profile.initials, 'K');
    });

    test('supports nullable Farmer information', () {
      final json = profileJson()
        ..['address'] = null
        ..['teaLandSize'] = null
        ..['assignedCollectorName'] = null;

      final profile = UserProfile.fromJson(json);

      expect(profile.address, isNull);
      expect(profile.teaLandSize, isNull);
      expect(profile.assignedCollectorName, isNull);
    });

    test('accepts integer land sizes', () {
      final json = profileJson()..['teaLandSize'] = 2;

      final profile = UserProfile.fromJson(json);

      expect(profile.teaLandSize, 2.0);
    });

    test('recognizes inactive Farmer profile', () {
      final json = profileJson()..['farmerIsActive'] = false;

      final profile = UserProfile.fromJson(json);

      expect(profile.isFarmerActive, isFalse);
    });

    test('recognizes inactive user account', () {
      final json = profileJson()..['isActive'] = false;

      final profile = UserProfile.fromJson(json);

      expect(profile.isFarmerActive, isFalse);
    });

    test('supports older profile responses', () {
      final json = profileJson()
        ..remove('address')
        ..remove('teaLandSize')
        ..remove('assignedCollectorName')
        ..remove('farmerIsActive');

      final profile = UserProfile.fromJson(json);

      expect(profile.fullName, 'Kamal Perera');
      expect(profile.address, isNull);
      expect(profile.teaLandSize, isNull);
    });
  });
}
