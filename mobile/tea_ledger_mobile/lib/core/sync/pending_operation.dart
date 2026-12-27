class PendingCollectionOperation {
  const PendingCollectionOperation({
    required this.collectorUserId,
    required this.clientOperationId,
    required this.requestId,
    required this.collectedAt,
    required this.grossWeight,
    required this.waterReduction,
    required this.bagWeight,
    required this.otherReduction,
    required this.requestNeedsAcceptance,
    required this.attempts,
    required this.status,
    this.lastError,
    this.syncedAt,
  });

  final String collectorUserId;
  final String clientOperationId;
  final String requestId;
  final DateTime collectedAt;
  final double grossWeight;
  final double waterReduction;
  final double bagWeight;
  final double otherReduction;
  final bool requestNeedsAcceptance;
  final int attempts;
  final String status;
  final String? lastError;
  final DateTime? syncedAt;

  factory PendingCollectionOperation.fromRow(Map<String, Object?> row) =>
      PendingCollectionOperation(
        collectorUserId: row['collectorUserId']! as String,
        clientOperationId: row['clientOperationId']! as String,
        requestId: row['requestId']! as String,
        collectedAt: DateTime.parse(row['collectedAt']! as String).toUtc(),
        grossWeight: (row['grossWeight']! as num).toDouble(),
        waterReduction: (row['waterReduction']! as num).toDouble(),
        bagWeight: (row['bagWeight']! as num).toDouble(),
        otherReduction: (row['otherReduction']! as num).toDouble(),
        requestNeedsAcceptance:
            ((row['requestNeedsAcceptance'] as num?)?.toInt() ?? 0) == 1,
        attempts: (row['attempts']! as num).toInt(),
        status: row['status'] as String? ?? 'pending',
        lastError: row['lastError'] as String?,
        syncedAt: row['syncedAt'] == null
            ? null
            : DateTime.parse(row['syncedAt']! as String).toUtc(),
      );

  Map<String, Object?> toRow() => {
    'collectorUserId': collectorUserId,
    'clientOperationId': clientOperationId,
    'requestId': requestId,
    'collectedAt': collectedAt.toUtc().toIso8601String(),
    'grossWeight': grossWeight,
    'waterReduction': waterReduction,
    'bagWeight': bagWeight,
    'otherReduction': otherReduction,
    'requestNeedsAcceptance': requestNeedsAcceptance ? 1 : 0,
    'attempts': attempts,
    'status': status,
    'lastError': lastError,
    'syncedAt': syncedAt?.toUtc().toIso8601String(),
  };

  Map<String, dynamic> toCreateSyncJson() => {
    'clientOperationId': clientOperationId,
    'requestId': requestId,
    'collectedAt': collectedAt.toUtc().toIso8601String(),
    'grossWeight': grossWeight,
    'waterReduction': waterReduction,
    'bagWeight': bagWeight,
    'otherReduction': otherReduction,
  };

  Map<String, dynamic> toWeightJson() => {
    'grossWeight': grossWeight,
    'waterReduction': waterReduction,
    'bagWeight': bagWeight,
    'otherReduction': otherReduction,
  };
}
