enum VisitOutcome {
  order('Order placed'),
  followUp('Follow-up needed'),
  declined('Not interested'),
  closed('Shop closed');

  const VisitOutcome(this.label);
  final String label;
}

enum SyncStatus { pending, syncing, synced, failed }

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.createdAt,
    this.note,
    this.syncStatus = SyncStatus.pending,
    this.attempts = 0,
    this.lastError,
    this.nextRetryAt,
  });
  final String id, shopName;
  final VisitOutcome outcome;
  final String? note, lastError;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final int attempts;
  final DateTime? nextRetryAt;

  // Only delivery metadata changes after insertion.
  Visit copyWith({
    SyncStatus? syncStatus,
    int? attempts,
    String? lastError,
    DateTime? nextRetryAt,
    bool clearFailure = false,
  }) => Visit(
    id: id,
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: createdAt,
    syncStatus: syncStatus ?? this.syncStatus,
    attempts: attempts ?? this.attempts,
    lastError: clearFailure ? null : lastError ?? this.lastError,
    nextRetryAt: clearFailure ? null : nextRetryAt ?? this.nextRetryAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'shopName': shopName,
    'outcome': outcome.name,
    'note': note,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'syncStatus': syncStatus.name,
    'attempts': attempts,
    'lastError': lastError,
    'nextRetryAt': nextRetryAt?.millisecondsSinceEpoch,
  };
  factory Visit.fromMap(Map<String, Object?> row) {
    final retry = row['nextRetryAt'] as int?;
    return Visit(
      id: row['id'] as String,
      shopName: row['shopName'] as String,
      outcome: VisitOutcome.values.byName(row['outcome'] as String),
      note: row['note'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['createdAt'] as int),
      syncStatus: SyncStatus.values.byName(row['syncStatus'] as String),
      attempts: row['attempts'] as int,
      lastError: row['lastError'] as String?,
      nextRetryAt: retry == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(retry),
    );
  }
}
