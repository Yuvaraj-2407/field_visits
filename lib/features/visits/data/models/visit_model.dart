import '../../domain/entities/visit.dart';

/// Visit as stored in Hive and sent to the API.
/// Plain maps keep the project free of code generation.
class VisitModel extends Visit {
  const VisitModel({
    required super.id,
    required super.shopName,
    required super.outcome,
    required super.createdAt,
    required super.updatedAt,
    super.note,
    super.syncStatus,
    super.syncAttempts,
    super.lastSyncError,
    super.hasPhoto,
  });

  factory VisitModel.fromEntity(Visit visit) => VisitModel(
        id: visit.id,
        shopName: visit.shopName,
        outcome: visit.outcome,
        note: visit.note,
        createdAt: visit.createdAt,
        updatedAt: visit.updatedAt,
        syncStatus: visit.syncStatus,
        syncAttempts: visit.syncAttempts,
        lastSyncError: visit.lastSyncError,
        hasPhoto: visit.hasPhoto,
      );

  factory VisitModel.fromJson(Map<dynamic, dynamic> json) => VisitModel(
        id: json['id'] as String,
        shopName: json['shopName'] as String,
        outcome: VisitOutcome.values.byName(json['outcome'] as String),
        note: (json['note'] as String?) ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        syncStatus: SyncStatus.values.byName(json['syncStatus'] as String),
        syncAttempts: (json['syncAttempts'] as int?) ?? 0,
        lastSyncError: json['lastSyncError'] as String?,
        hasPhoto: (json['hasPhoto'] as bool?) ?? false,
      );

  /// Full record for local storage.
  Map<String, dynamic> toJson() => {
        'id': id,
        'shopName': shopName,
        'outcome': outcome.name,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'syncStatus': syncStatus.name,
        'syncAttempts': syncAttempts,
        'lastSyncError': lastSyncError,
        'hasPhoto': hasPhoto,
      };

  /// What the server receives. Sync bookkeeping stays on the phone.
  /// `id` doubles as an idempotency key, so a retried upload is safe.
  Map<String, dynamic> toApiPayload() => {
        'id': id,
        'shopName': shopName,
        'outcome': outcome.name,
        'note': note,
        'visitedAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        // A real backend would receive the image as a multipart upload.
        'hasPhoto': hasPhoto,
      };
}
