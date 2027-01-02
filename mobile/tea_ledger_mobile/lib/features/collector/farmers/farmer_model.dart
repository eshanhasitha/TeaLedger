class Farmer {
  const Farmer({
    required this.farmerId,
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.farmerCode,
    required this.address,
    required this.farmSizeHectares,
    required this.isActive,
    required this.createdAt,
    this.updatedAt,
    this.collectionArea,
    this.assignedCollectorName,
    this.monthlyCollectedWeightKg,
    this.outstandingLoanBalance,
  });

  final String farmerId;
  final String userId;
  final String fullName;
  final String phoneNumber;
  final String farmerCode;
  final String address;
  final double farmSizeHectares;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? collectionArea;
  final String? assignedCollectorName;
  final double? monthlyCollectedWeightKg;
  final double? outstandingLoanBalance;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '?';

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static double? _nullableDouble(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString());
  }

  factory Farmer.fromJson(Map<String, dynamic> json) {
    return Farmer(
      farmerId: json['farmerId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString() ?? '',
      farmerCode: json['farmerCode']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      farmSizeHectares: (json['farmSizeHectares'] as num?)?.toDouble() ?? 0,
      isActive: json['isActive'] == true,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.tryParse(json['updatedAt'].toString()),
      collectionArea: json['collectionArea']?.toString(),
      assignedCollectorName: json['assignedCollectorName']?.toString(),
      monthlyCollectedWeightKg: _nullableDouble(
        json['monthlyCollectedWeightKg'],
      ),
      outstandingLoanBalance: _nullableDouble(
        json['outstandingLoanBalance'],
      ),
    );
  }
}

class FarmerListResponse {
  const FarmerListResponse({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
  });

  final List<Farmer> items;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;

  factory FarmerListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];

    return FarmerListResponse(
      items: rawItems is List
          ? rawItems
                .map(
                  (item) =>
                      Farmer.fromJson(Map<String, dynamic>.from(item as Map)),
                )
                .toList()
          : [],
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
    );
  }
}
