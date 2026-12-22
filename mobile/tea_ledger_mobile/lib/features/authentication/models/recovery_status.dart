class RecoveryStatus {
  const RecoveryStatus({
    required this.isConfigured,
    required this.remainingCodes,
  });

  final bool isConfigured;
  final int remainingCodes;

  factory RecoveryStatus.fromJson(Map<String, dynamic> json) {
    return RecoveryStatus(
      isConfigured: json['isConfigured'] as bool,
      remainingCodes: json['remainingCodes'] as int,
    );
  }
}
