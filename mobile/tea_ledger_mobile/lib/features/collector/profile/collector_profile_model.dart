
class CollectorProfile {
  const CollectorProfile({
    required this.id,
    required this.userId,
    required this.collectorCode,
    required this.fullName,
    required this.phoneNumber,
    required this.isActive,
    required this.createdAt,
    required this.assignedFarmerCount,
    this.area,
  });

  final String id;
  final String userId;
  final String collectorCode;
  final String fullName;
  final String phoneNumber;
  final String? area;
  final bool isActive;
  final DateTime createdAt;
  final int assignedFarmerCount;

  factory CollectorProfile.fromJson(Map<String, dynamic> json) {
    return CollectorProfile(
      id: json['id'].toString(),
      userId: json['userId'].toString(),
      collectorCode: json['collectorCode'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      area: json['area'] as String?,
      isActive: json['isActive'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'].toString()),
      assignedFarmerCount:
          (json['assignedFarmerCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class UpdateCollectorProfileRequest {
  const UpdateCollectorProfileRequest({
    required this.fullName,
    required this.phoneNumber,
    this.area,
  });

  final String fullName;
  final String phoneNumber;
  final String? area;

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName.trim(),
      'phoneNumber': phoneNumber.trim(),
      'area': area?.trim(),
    };
  }
}
