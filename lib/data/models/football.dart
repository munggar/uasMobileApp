class Standing {
  const Standing({
    required this.position,
    required this.name,
    this.crest,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.points,
    this.group,
  });
  final int position, played, won, drawn, lost, goalsFor, goalsAgainst, points;
  final String name;
  final String? crest;
  final String? group;
  int get goalDifference => goalsFor - goalsAgainst;
  factory Standing.fromJson(Map<String, dynamic> json) => Standing(
    position: json['position'] as int? ?? 0,
    name: (json['team'] as Map<String, dynamic>?)?['name'] as String? ?? 'Klub',
    crest: (json['team'] as Map<String, dynamic>?)?['crest'] as String?,
    group: json['_group'] as String? ?? json['group'] as String?,
    played: json['playedGames'] as int? ?? 0,
    won: json['won'] as int? ?? 0,
    drawn: json['draw'] as int? ?? 0,
    lost: json['lost'] as int? ?? 0,
    goalsFor: json['goalsFor'] as int? ?? 0,
    goalsAgainst: json['goalsAgainst'] as int? ?? 0,
    points: json['points'] as int? ?? 0,
  );
}

class FootballCompetition {
  const FootballCompetition({
    required this.id,
    required this.code,
    required this.name,
    this.area,
    this.type,
    this.emblem,
    this.currentSeason,
    this.seasons = const [],
  });

  final int id;
  final String code;
  final String name;
  final String? area;
  final String? type;
  final String? emblem;
  final FootballSeason? currentSeason;
  final List<FootballSeason> seasons;

  factory FootballCompetition.fromJson(Map<String, dynamic> json) {
    final area = json['area'] as Map<String, dynamic>?;
    return FootballCompetition(
      id: json['id'] as int? ?? 0,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? 'Kompetisi',
      area: area?['name'] as String?,
      type: json['type'] as String?,
      emblem: json['emblem'] as String?,
      currentSeason: json['currentSeason'] is Map<String, dynamic>
          ? FootballSeason.fromJson(
              json['currentSeason'] as Map<String, dynamic>,
            )
          : null,
      seasons: ((json['seasons'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FootballSeason.fromJson)
          .toList(),
    );
  }
}

class FootballSeason {
  const FootballSeason({
    required this.id,
    required this.startDate,
    required this.endDate,
    this.currentMatchday,
    this.winner,
    this.stages = const [],
  });

  final int id;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? currentMatchday;
  final String? winner;
  final List<String> stages;

  int? get startYear => startDate?.year;

  factory FootballSeason.fromJson(Map<String, dynamic> json) {
    final winner = json['winner'];
    return FootballSeason(
      id: json['id'] as int? ?? 0,
      startDate: DateTime.tryParse(json['startDate'] as String? ?? ''),
      endDate: DateTime.tryParse(json['endDate'] as String? ?? ''),
      currentMatchday: json['currentMatchday'] as int?,
      winner: winner is Map<String, dynamic> ? winner['name'] as String? : null,
      stages:
          (json['stages'] as List<dynamic>?)?.whereType<String>().toList() ??
          const [],
    );
  }
}

class Team {
  const Team({
    required this.id,
    required this.name,
    this.shortName,
    this.crest,
    this.tla,
    this.country,
    this.founded,
    this.venue,
    this.website,
  });
  final int id;
  final String name;
  final String? shortName, crest, tla, country, venue, website;
  final int? founded;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'shortName': shortName,
    'crest': crest,
    'tla': tla,
    'country': country,
    'founded': founded,
    'venue': venue,
    'website': website,
  };
  factory Team.fromJson(Map<String, dynamic> json) => Team(
    id: json['id'] as int? ?? 0,
    name: json['name'] as String? ?? 'Klub',
    shortName: json['shortName'] as String?,
    crest: json['crest'] as String?,
    tla: json['tla'] as String?,
    country: json['area'] is Map<String, dynamic>
        ? (json['area'] as Map<String, dynamic>)['name'] as String?
        : null,
    founded: json['founded'] as int?,
    venue: json['venue'] as String?,
    website: json['website'] as String?,
  );
}

class Scorer {
  const Scorer({
    required this.position,
    required this.name,
    required this.team,
    required this.goals,
    this.assists,
    this.crest,
    this.nationality,
  });
  final int position, goals;
  final int? assists;
  final String name, team;
  final String? crest, nationality;
  factory Scorer.fromJson(Map<String, dynamic> json, int position) {
    final player = json['player'] as Map<String, dynamic>? ?? {};
    final team = json['team'] as Map<String, dynamic>? ?? {};
    return Scorer(
      position: position,
      name: player['name'] as String? ?? 'Pemain',
      nationality: player['nationality'] as String?,
      team: team['shortName'] as String? ?? team['name'] as String? ?? 'Klub',
      crest: team['crest'] as String?,
      goals: json['goals'] as int? ?? 0,
      assists: json['assists'] as int?,
    );
  }
}

class MatchEvent {
  const MatchEvent({
    required this.type,
    required this.minute,
    this.injuryTime,
    this.team,
    this.player,
    this.assist,
    this.card,
    this.playerOut,
    this.playerIn,
  });

  final String type;
  final int? minute;
  final int? injuryTime;
  final String? team;
  final String? player;
  final String? assist;
  final String? card;
  final String? playerOut;
  final String? playerIn;

  String get minuteLabel => minute == null
      ? '–'
      : '$minute${injuryTime == null ? '' : '+$injuryTime'}′';

  factory MatchEvent.fromJson(
    Map<String, dynamic> json, {
    required String type,
  }) {
    String? nameOf(Object? value) =>
        value is Map<String, dynamic> ? value['name'] as String? : null;

    return MatchEvent(
      type: type,
      minute: json['minute'] as int?,
      injuryTime: json['injuryTime'] as int?,
      team: nameOf(json['team']),
      player: nameOf(json['scorer']) ?? nameOf(json['player']),
      assist: nameOf(json['assist']),
      card: json['card'] as String?,
      playerOut: nameOf(json['playerOut']),
      playerIn: nameOf(json['playerIn']),
    );
  }
}

class MatchPlayer {
  const MatchPlayer({
    required this.id,
    required this.name,
    this.position,
    this.shirtNumber,
  });

  final int id;
  final String name;
  final String? position;
  final int? shirtNumber;

  factory MatchPlayer.fromJson(Map<String, dynamic> json) => MatchPlayer(
    id: json['id'] as int? ?? 0,
    name: json['name'] as String? ?? 'Pemain',
    position: json['position'] as String?,
    shirtNumber: json['shirtNumber'] as int?,
  );
}

class MatchTeamDetails {
  const MatchTeamDetails({
    this.formation,
    this.coach,
    this.lineup = const [],
    this.bench = const [],
    this.statistics = const {},
  });

  final String? formation;
  final String? coach;
  final List<MatchPlayer> lineup;
  final List<MatchPlayer> bench;
  final Map<String, num> statistics;

  factory MatchTeamDetails.fromJson(Map<String, dynamic> json) {
    final coach = json['coach'] as Map<String, dynamic>?;
    final rawStatistics = json['statistics'] as Map<String, dynamic>? ?? {};
    return MatchTeamDetails(
      formation: json['formation'] as String?,
      coach: coach?['name'] as String?,
      lineup: ((json['lineup'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MatchPlayer.fromJson)
          .toList(),
      bench: ((json['bench'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MatchPlayer.fromJson)
          .toList(),
      statistics: {
        for (final entry in rawStatistics.entries)
          if (entry.value is num) entry.key: entry.value as num,
      },
    );
  }
}

class Match {
  const Match({
    required this.id,
    required this.utcDate,
    required this.status,
    required this.home,
    required this.away,
    this.homeCrest,
    this.awayCrest,
    this.homeScore,
    this.awayScore,
    this.competition,
    this.competitionCode,
    this.matchday,
    this.venue,
    this.stage,
    this.group,
    this.competitionEmblem,
    this.goals = const [],
    this.events = const [],
    this.eventsWarning,
    this.minute,
    this.injuryTime,
    this.halfTimeHomeScore,
    this.halfTimeAwayScore,
    this.attendance,
    this.lastUpdated,
    this.homeDetails = const MatchTeamDetails(),
    this.awayDetails = const MatchTeamDetails(),
  });
  final int id;
  final DateTime utcDate;
  final String status, home, away;
  final String? homeCrest,
      awayCrest,
      competition,
      competitionCode,
      venue,
      stage,
      group,
      competitionEmblem;
  final int? homeScore, awayScore, matchday;
  final int? minute,
      injuryTime,
      halfTimeHomeScore,
      halfTimeAwayScore,
      attendance;
  final DateTime? lastUpdated;
  final MatchTeamDetails homeDetails, awayDetails;
  final List<Map<String, dynamic>> goals;
  final List<MatchEvent> events;
  final String? eventsWarning;

  Match copyWith({
    int? homeScore,
    int? awayScore,
    String? status,
    String? homeCrest,
    String? awayCrest,
    String? venue,
    String? competitionEmblem,
    List<MatchEvent>? events,
    String? eventsWarning,
    int? minute,
    int? injuryTime,
    MatchTeamDetails? homeDetails,
    MatchTeamDetails? awayDetails,
  }) => Match(
    id: id,
    utcDate: utcDate,
    status: status ?? this.status,
    home: home,
    away: away,
    homeCrest: this.homeCrest ?? homeCrest,
    awayCrest: this.awayCrest ?? awayCrest,
    homeScore: this.homeScore ?? homeScore,
    awayScore: this.awayScore ?? awayScore,
    competition: competition,
    competitionCode: competitionCode,
    matchday: matchday,
    venue: this.venue ?? venue,
    stage: stage,
    group: group,
    competitionEmblem: this.competitionEmblem ?? competitionEmblem,
    goals: goals,
    events: events ?? this.events,
    eventsWarning: eventsWarning ?? this.eventsWarning,
    minute: minute ?? this.minute,
    injuryTime: injuryTime ?? this.injuryTime,
    halfTimeHomeScore: halfTimeHomeScore,
    halfTimeAwayScore: halfTimeAwayScore,
    attendance: attendance,
    lastUpdated: lastUpdated,
    homeDetails: homeDetails ?? this.homeDetails,
    awayDetails: awayDetails ?? this.awayDetails,
  );
  bool get live => const {
    'IN_PLAY',
    'PAUSED',
    'LIVE',
    'HALFTIME',
    'EXTRA_TIME',
    'PENALTY_SHOOTOUT',
  }.contains(status);
  bool get finished => status == 'FINISHED';
  String get statusLabel => switch (status) {
    'SCHEDULED' || 'TIMED' => 'Akan datang',
    'IN_PLAY' || 'LIVE' => 'Live',
    'PAUSED' || 'HALFTIME' => 'Jeda',
    'FINISHED' => 'Selesai',
    'POSTPONED' => 'Ditunda',
    'CANCELLED' || 'ABANDONED' => 'Dibatalkan',
    'SUSPENDED' => 'Ditangguhkan',
    _ => status.replaceAll('_', ' ').toLowerCase(),
  };
  factory Match.fromJson(Map<String, dynamic> json) {
    final home = json['homeTeam'] as Map<String, dynamic>? ?? {};
    final away = json['awayTeam'] as Map<String, dynamic>? ?? {};
    final score = json['score'] as Map<String, dynamic>? ?? {};
    final full = score['fullTime'] as Map<String, dynamic>? ?? {};
    final half = score['halfTime'] as Map<String, dynamic>? ?? {};
    final comp = json['competition'] as Map<String, dynamic>? ?? {};
    final goals = json['goals'] as List<dynamic>? ?? [];
    final bookings = json['bookings'] as List<dynamic>? ?? [];
    final substitutions = json['substitutions'] as List<dynamic>? ?? [];
    final events =
        <MatchEvent>[
          ...goals.whereType<Map<String, dynamic>>().map(
            (event) => MatchEvent.fromJson(event, type: 'goal'),
          ),
          ...bookings.whereType<Map<String, dynamic>>().map(
            (event) => MatchEvent.fromJson(event, type: 'booking'),
          ),
          ...substitutions.whereType<Map<String, dynamic>>().map(
            (event) => MatchEvent.fromJson(event, type: 'substitution'),
          ),
        ]..sort((a, b) {
          final minuteOrder = (a.minute ?? 0).compareTo(b.minute ?? 0);
          if (minuteOrder != 0) return minuteOrder;
          return (a.injuryTime ?? 0).compareTo(b.injuryTime ?? 0);
        });
    return Match(
      id: json['id'] as int? ?? 0,
      utcDate:
          DateTime.tryParse(json['utcDate'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      status: json['status'] as String? ?? 'UNKNOWN',
      home: home['name'] as String? ?? 'Tuan rumah',
      away: away['name'] as String? ?? 'Tim tamu',
      homeCrest: home['crest'] as String?,
      awayCrest: away['crest'] as String?,
      homeScore: full['home'] as int?,
      awayScore: full['away'] as int?,
      competition: comp['name'] as String?,
      competitionCode: comp['code'] as String?,
      competitionEmblem: comp['emblem'] as String?,
      matchday: json['matchday'] as int?,
      venue: json['venue'] as String?,
      stage: json['stage'] as String?,
      group: json['group'] as String?,
      goals: goals.whereType<Map<String, dynamic>>().toList(),
      events: events,
      minute: json['minute'] as int?,
      injuryTime: json['injuryTime'] as int?,
      halfTimeHomeScore: half['home'] as int?,
      halfTimeAwayScore: half['away'] as int?,
      attendance: json['attendance'] as int?,
      lastUpdated: DateTime.tryParse(json['lastUpdated'] as String? ?? ''),
      homeDetails: MatchTeamDetails.fromJson(home),
      awayDetails: MatchTeamDetails.fromJson(away),
    );
  }
}
