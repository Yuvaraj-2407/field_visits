import 'package:equatable/equatable.dart';

/// Where a visit is on its way to the server.
enum SyncStatus { pending, syncing, synced, failed }

enum VisitOutcome { orderPlaced, followUp, notInterested, shopClosed }

/// One shop visit logged by a field agent. Pure Dart: no Flutter, no Hive.
class Visit extends Equatable {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.createdAt,
    required this.updatedAt,
    this.note = '',
    this.syncStatus = SyncStatus.pending,
    this.syncAttempts = 0,
    this.lastSyncError,
    this.hasPhoto = false,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;

  /// Changes on every edit. Used to detect edits made during an upload.
  final DateTime updatedAt;
  final SyncStatus syncStatus;
  final int syncAttempts;
  final String? lastSyncError;

  /// A shop-front photo is stored on the device for this visit.
  final bool hasPhoto;

  bool get isSynced => syncStatus == SyncStatus.synced;

  Visit copyWith({
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
    int? syncAttempts,
    String? lastSyncError,
    bool clearSyncError = false,
    bool? hasPhoto,
  }) {
    return Visit(
      id: id,
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError: clearSyncError ? null : (lastSyncError ?? this.lastSyncError),
      hasPhoto: hasPhoto ?? this.hasPhoto,
    );
  }

  @override
  List<Object?> get props => [
        id,
        shopName,
        outcome,
        note,
        createdAt,
        updatedAt,
        syncStatus,
        syncAttempts,
        lastSyncError,
        hasPhoto,
      ];
}
