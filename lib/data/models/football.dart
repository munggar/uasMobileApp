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
  final List<Map<String, dynamic>> goals;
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
    final comp = json['competition'] as Map<String, dynamic>? ?? {};
    final goals = json['goals'] as List<dynamic>? ?? [];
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
    );
  }
}
