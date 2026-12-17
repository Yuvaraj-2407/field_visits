import 'package:equatable/equatable.dart';

/// Result of one sync pass.
class SyncReport extends Equatable {
  const SyncReport({
    required this.synced,
    required this.failed,
    required this.remaining,
    this.waitingSince,
  });

  const SyncReport.empty() : this(synced: 0, failed: 0, remaining: 0);

  final int synced;
  final int failed;

  /// Visits still unsynced after this pass (failed + edited mid-upload).
  final int remaining;

  /// When the longest-waiting unsynced visit was last saved.
  final DateTime? waitingSince;

  @override
  List<Object?> get props => [synced, failed, remaining, waitingSince];
}
