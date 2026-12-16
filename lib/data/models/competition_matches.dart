import 'api_failure.dart';
import 'football.dart';
import '../../core/time/touchline_time.dart';

class CompetitionMatches {
  const CompetitionMatches(
    this.code,
    this.matches, {
    this.error,
    this.isLoading = false,
  });
  final String code;
  final List<Match> matches;
  final ApiFailure? error;
  final bool isLoading;
}

enum MatchStatusFilter { upcoming, live, finished, all }

class VisibleMatchGroup {
  const VisibleMatchGroup({
    required this.code,
    required this.matches,
    this.error,
  });

  final String code;
  final List<Match> matches;
  final ApiFailure? error;
}

List<VisibleMatchGroup> filterAndGroupMatches(
  Iterable<CompetitionMatches> groups, {
  required DateTime date,
  required MatchStatusFilter status,
  DateTime? dateFrom,
  DateTime? dateTo,
  String? selectedCode,
}) {
  final seen = <int>{};
  final day = DateTime(date.year, date.month, date.day);
  final visible = <VisibleMatchGroup>[];
  for (final group in groups) {
    if (selectedCode != null && selectedCode != group.code) continue;
    final matches = group.matches.where((match) {
      final local = TouchlineTime.jakartaDate(match.utcDate);
      final sameDay = dateFrom == null && dateTo == null
          ? local.year == day.year &&
                local.month == day.month &&
                local.day == day.day
          : !local.isBefore(
                  DateTime(
                    (dateFrom ?? date).year,
                    (dateFrom ?? date).month,
                    (dateFrom ?? date).day,
                  ),
                ) &&
                local.isBefore(
                  DateTime(
                    (dateTo ?? dateFrom ?? date).year,
                    (dateTo ?? dateFrom ?? date).month,
                    (dateTo ?? dateFrom ?? date).day + 1,
                  ),
                );
      final sameStatus = switch (status) {
        MatchStatusFilter.upcoming =>
          match.status == 'SCHEDULED' || match.status == 'TIMED',
        MatchStatusFilter.live => match.live,
        MatchStatusFilter.finished => match.finished,
        MatchStatusFilter.all => true,
      };
      return sameDay && sameStatus && seen.add(match.id);
    }).toList()..sort((a, b) => a.utcDate.compareTo(b.utcDate));
    if (matches.isNotEmpty ||
        group.error != null ||
        (selectedCode != null && group.code == selectedCode)) {
      visible.add(
        VisibleMatchGroup(
          code: group.code,
          matches: matches,
          error: group.error,
        ),
      );
    }
  }
  return visible;
}
