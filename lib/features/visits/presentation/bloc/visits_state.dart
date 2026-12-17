part of 'visits_bloc.dart';

enum VisitsStatus { initial, loading, success, failure }

final class VisitsState extends Equatable {
  const VisitsState({
    this.status = VisitsStatus.initial,
    this.history = const VisitHistory(),
    this.isOnline = true,
    this.isSyncing = false,
    this.lastDeleted,
    this.errorMessage,
  });

  final VisitsStatus status;

  final VisitHistory history;
  final bool isOnline;

  /// True while a sync the user started is running.
  final bool isSyncing;

  /// Last deleted visit, kept so it can be restored with Undo.
  final Visit? lastDeleted;
  final String? errorMessage;

  /// Today's visits, newest first.
  List<Visit> get visits => history.today;

  int get syncedCount => visits.where((v) => v.isSynced).length;

  /// Every visit not uploaded yet, whichever day it is from.
  int get waitingCount => history.all.where((v) => !v.isSynced).length;

  /// Spin the sync icon for user syncs *and* background syncs.
  bool get showSyncActivity =>
      isSyncing || history.all.any((v) => v.syncStatus == SyncStatus.syncing);

  VisitsState copyWith({
    VisitsStatus? status,
    VisitHistory? history,
    bool? isOnline,
    bool? isSyncing,
    Visit? Function()? lastDeleted,
    String? Function()? errorMessage,
  }) {
    return VisitsState(
      status: status ?? this.status,
      history: history ?? this.history,
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      lastDeleted: lastDeleted != null ? lastDeleted() : this.lastDeleted,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [status, history, isOnline, isSyncing, lastDeleted, errorMessage];
}
