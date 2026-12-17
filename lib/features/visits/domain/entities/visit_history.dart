import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_utils.dart';
import 'visit.dart';

/// Visits made on one day, newest first.
class VisitDay extends Equatable {
  const VisitDay(this.date, this.visits);

  final DateTime date;
  final List<Visit> visits;

  @override
  List<Object?> get props => [date, visits];
}

/// Every visit on the phone: today's, then each earlier day, newest first.
class VisitHistory extends Equatable {
  const VisitHistory({this.today = const [], this.pastDays = const []});

  /// [visits] must be sorted newest first.
  factory VisitHistory.from(List<Visit> visits, DateTime now) {
    final today = <Visit>[];
    final pastDays = <VisitDay>[];
    for (final visit in visits) {
      final at = visit.createdAt;
      if (AppDateUtils.isSameDay(at, now)) {
        today.add(visit);
      } else if (pastDays.isNotEmpty && AppDateUtils.isSameDay(pastDays.last.date, at)) {
        pastDays.last.visits.add(visit);
      } else {
        pastDays.add(VisitDay(DateTime(at.year, at.month, at.day), [visit]));
      }
    }
    return VisitHistory(today: today, pastDays: pastDays);
  }

  final List<Visit> today;
  final List<VisitDay> pastDays;

  Iterable<Visit> get all => [...today, for (final day in pastDays) ...day.visits];

  bool get isEmpty => today.isEmpty && pastDays.isEmpty;

  VisitHistory without(String id) {
    List<Visit> keep(List<Visit> visits) => visits.where((v) => v.id != id).toList();
    return VisitHistory(
      today: keep(today),
      pastDays: [
        for (final day in pastDays)
          if (keep(day.visits) case final left when left.isNotEmpty) VisitDay(day.date, left),
      ],
    );
  }

  @override
  List<Object?> get props => [today, pastDays];
}
