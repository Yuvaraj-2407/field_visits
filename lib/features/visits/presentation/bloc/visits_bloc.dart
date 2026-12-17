import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/connectivity_service.dart';
import '../../../../core/sync/sync_scheduler.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/visit.dart';
import '../../domain/entities/visit_history.dart';
import '../../domain/usecases/visit_usecases.dart';

part 'visits_event.dart';
part 'visits_state.dart';

class VisitsBloc extends Bloc<VisitsEvent, VisitsState> {
  VisitsBloc({
    required WatchVisitHistory watchVisitHistory,
    required DeleteVisit deleteVisit,
    required RestoreVisit restoreVisit,
    required SyncScheduler syncScheduler,
    required ConnectivityService connectivity,
  })  : _watchVisitHistory = watchVisitHistory,
        _deleteVisit = deleteVisit,
        _restoreVisit = restoreVisit,
        _syncScheduler = syncScheduler,
        _connectivity = connectivity,
        super(const VisitsState()) {
    on<VisitsSubscriptionRequested>(_onSubscriptionRequested);
    on<ConnectivitySubscriptionRequested>(_onConnectivityRequested);
    on<VisitsSyncRequested>(_onSyncRequested);
    on<VisitDeleted>(_onVisitDeleted);
    on<VisitDeletionUndone>(_onDeletionUndone);
  }

  final WatchVisitHistory _watchVisitHistory;
  final DeleteVisit _deleteVisit;
  final RestoreVisit _restoreVisit;
  final SyncScheduler _syncScheduler;
  final ConnectivityService _connectivity;

  Future<void> _onSubscriptionRequested(
    VisitsSubscriptionRequested event,
    Emitter<VisitsState> emit,
  ) async {
    emit(state.copyWith(status: VisitsStatus.loading));
    await emit.forEach<VisitHistory>(
      _watchVisitHistory(const NoParams()),
      onData: (history) => state.copyWith(
        status: VisitsStatus.success,
        history: history,
        errorMessage: () => null,
      ),
      onError: (error, _) => state.copyWith(
        status: VisitsStatus.failure,
        errorMessage: () => error.toString(),
      ),
    );
  }

  Future<void> _onConnectivityRequested(
    ConnectivitySubscriptionRequested event,
    Emitter<VisitsState> emit,
  ) async {
    // Wait first, then read the state: the visits may load in the meantime,
    // and an older copy of the state would overwrite them.
    final isOnline = await _connectivity.isOnline;
    emit(state.copyWith(isOnline: isOnline));
    await emit.forEach<bool>(
      _connectivity.onStatusChange,
      onData: (online) => state.copyWith(isOnline: online),
    );
  }

  Future<void> _onSyncRequested(
    VisitsSyncRequested event,
    Emitter<VisitsState> emit,
  ) async {
    if (state.isSyncing) return;
    emit(state.copyWith(isSyncing: true));
    await _syncScheduler.runNow();
    emit(state.copyWith(isSyncing: false));
  }

  Future<void> _onVisitDeleted(
    VisitDeleted event,
    Emitter<VisitsState> emit,
  ) async {
    // Remove from the list right away so the swiped card doesn't flash back.
    emit(state.copyWith(history: state.history.without(event.visit.id)));
    final result = await _deleteVisit(event.visit.id);
    result.when(
      ok: (_) => emit(state.copyWith(lastDeleted: () => event.visit)),
      err: (failure) => emit(state.copyWith(errorMessage: () => failure.message)),
    );
  }

  Future<void> _onDeletionUndone(
    VisitDeletionUndone event,
    Emitter<VisitsState> emit,
  ) async {
    final visit = state.lastDeleted;
    if (visit == null) return;
    await _restoreVisit(visit);
    emit(state.copyWith(lastDeleted: () => null));
  }
}
