part of 'visits_bloc.dart';

sealed class VisitsEvent extends Equatable {
  const VisitsEvent();

  @override
  List<Object?> get props => [];
}

/// Start listening to today's visits.
final class VisitsSubscriptionRequested extends VisitsEvent {
  const VisitsSubscriptionRequested();
}

/// Start listening to network status.
final class ConnectivitySubscriptionRequested extends VisitsEvent {
  const ConnectivitySubscriptionRequested();
}

/// User asked to sync now (button or pull-to-refresh).
final class VisitsSyncRequested extends VisitsEvent {
  const VisitsSyncRequested();
}

final class VisitDeleted extends VisitsEvent {
  const VisitDeleted(this.visit);

  final Visit visit;

  @override
  List<Object?> get props => [visit];
}

final class VisitDeletionUndone extends VisitsEvent {
  const VisitDeletionUndone();
}
