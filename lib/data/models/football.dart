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
    this.source = 'football-data',
    this.sourceId,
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
  final List<MatchEvent> events;
  final String? eventsWarning;
  final String source;
  final int? sourceId;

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
    source: source,
    sourceId: sourceId,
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
    );
  }

  factory Match.fromApiFootballJson(Map<String, dynamic> json) {
    final fixture = json['fixture'] as Map<String, dynamic>? ?? {};
    final teams = json['teams'] as Map<String, dynamic>? ?? {};
    final home = teams['home'] as Map<String, dynamic>? ?? {};
    final away = teams['away'] as Map<String, dynamic>? ?? {};
    final league = json['league'] as Map<String, dynamic>? ?? {};
    final goals = json['goals'] as Map<String, dynamic>? ?? {};
    final fullTime =
        (json['score'] as Map<String, dynamic>?)?['fulltime']
            as Map<String, dynamic>? ??
        const <String, dynamic>{};
    final fixtureId = fixture['id'] as int? ?? 0;
    final leagueId = league['id'] as int?;
    final scoreHome = fullTime['home'] as int? ?? goals['home'] as int?;
    final scoreAway = fullTime['away'] as int? ?? goals['away'] as int?;
    final events = _apiFootballEvents(json['events']);
    return Match(
      id: fixtureId,
      sourceId: fixtureId,
      source: 'api-football',
      utcDate: _providerDate(fixture['date'] as String?),
      status: _apiFootballStatus(
        (fixture['status'] as Map<String, dynamic>?)?['short'] as String?,
      ),
      home: home['name'] as String? ?? 'Tuan rumah',
      away: away['name'] as String? ?? 'Tim tamu',
      homeCrest: home['logo'] as String?,
      awayCrest: away['logo'] as String?,
      homeScore: scoreHome,
      awayScore: scoreAway,
      competition: league['name'] as String?,
      competitionCode: leagueId == apiFootballIndonesiaLiga1Id ? 'ID1' : null,
      matchday: null,
      venue: (fixture['venue'] as Map<String, dynamic>?)?['name'] as String?,
      competitionEmblem: league['logo'] as String?,
      events: events,
    );
  }

  factory Match.fromSportMonksJson(Map<String, dynamic> json) {
    final participants =
        (json['participants'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        const <Map<String, dynamic>>[];
    final home = participants.firstWhere(
      (team) => (team['meta'] as Map<String, dynamic>?)?['location'] == 'home',
      orElse: () => const <String, dynamic>{},
    );
    final away = participants.firstWhere(
      (team) => (team['meta'] as Map<String, dynamic>?)?['location'] == 'away',
      orElse: () => const <String, dynamic>{},
    );
    final league = json['league'] as Map<String, dynamic>? ?? {};
    final country = league['country'] as Map<String, dynamic>? ?? {};
    final scores =
        (json['scores'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        const <Map<String, dynamic>>[];
    Map<String, dynamic>? currentScore(String participant) {
      final candidates = scores.where((item) {
        final value = item['score'] as Map<String, dynamic>?;
        return value?['participant'] == participant;
      });
      return candidates.cast<Map<String, dynamic>?>().firstWhere(
        (item) => item?['description'] == 'CURRENT',
        orElse: () => candidates.isEmpty ? null : candidates.last,
      );
    }

    final homeScoreData =
        currentScore('home')?['score'] as Map<String, dynamic>?;
    final awayScoreData =
        currentScore('away')?['score'] as Map<String, dynamic>?;
    final id = json['id'] as int? ?? 0;
    final isLiga1 = _isIndonesiaLiga1(
      league['name'] as String?,
      country['name'] as String?,
    );
    final state =
        (json['state'] as Map<String, dynamic>?)?['developer_name']
            as String? ??
        (json['state'] as Map<String, dynamic>?)?['name'] as String?;
    final events = _sportMonksEvents(json['events']);
    return Match(
      id: id,
      sourceId: id,
      source: 'sportmonks',
      utcDate: _providerDate(json['starting_at'] as String?),
      status: _sportMonksStatus(state),
      home: home['name'] as String? ?? 'Tuan rumah',
      away: away['name'] as String? ?? 'Tim tamu',
      homeCrest: home['image_path'] as String?,
      awayCrest: away['image_path'] as String?,
      homeScore: homeScoreData?['goals'] as int?,
      awayScore: awayScoreData?['goals'] as int?,
      competition: league['name'] as String?,
      competitionCode: isLiga1 ? 'ID1' : null,
      venue: (json['venue'] as Map<String, dynamic>?)?['name'] as String?,
      competitionEmblem: league['image_path'] as String?,
      events: events,
    );
  }
}

List<MatchEvent> _apiFootballEvents(Object? rawEvents) {
  if (rawEvents is! List<dynamic>) return const [];
  final events = <MatchEvent>[];
  for (final event in rawEvents.whereType<Map<String, dynamic>>()) {
    final kind = switch ((event['type'] as String?)?.toLowerCase()) {
      'goal' => 'goal',
      'card' => 'booking',
      'subst' || 'substitution' => 'substitution',
      _ => null,
    };
    if (kind == null) continue;

    final time = event['time'] as Map<String, dynamic>? ?? const {};
    final team = event['team'] as Map<String, dynamic>? ?? const {};
    final player = event['player'] as Map<String, dynamic>? ?? const {};
    final relatedPlayer = event['assist'] as Map<String, dynamic>? ?? const {};
    final detail = (event['detail'] as String? ?? '').toLowerCase();
    final card = switch (detail) {
      'yellow card' => 'YELLOW',
      'red card' => 'RED',
      'second yellow card' => 'YELLOW_RED',
      _ => null,
    };
    events.add(
      MatchEvent(
        type: kind,
        minute: time['elapsed'] as int?,
        injuryTime: time['extra'] as int?,
        team: team['name'] as String?,
        player: kind == 'substitution' ? null : player['name'] as String?,
        assist: kind == 'goal' ? relatedPlayer['name'] as String? : null,
        card: card,
        playerOut: kind == 'substitution' ? player['name'] as String? : null,
        playerIn: kind == 'substitution'
            ? relatedPlayer['name'] as String?
            : null,
      ),
    );
  }
  return _sortMatchEvents(events);
}

List<MatchEvent> _sportMonksEvents(Object? rawEvents) {
  if (rawEvents is! List<dynamic>) return const [];
  final events = <MatchEvent>[];
  for (final event in rawEvents.whereType<Map<String, dynamic>>()) {
    final rawType = event['type'];
    final typeData = rawType is Map<String, dynamic>
        ? rawType
        : const <String, dynamic>{};
    final typeName =
        (typeData['code'] as String? ??
                typeData['developer_name'] as String? ??
                typeData['name'] as String? ??
                (rawType is String ? rawType : null) ??
                '')
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z]'), '');
    final typeId = event['type_id'] as int?;
    final kind = switch (typeId) {
      14 || 15 || 16 || 23 => 'goal',
      18 => 'substitution',
      19 || 20 || 21 => 'booking',
      _ => switch (typeName) {
        'goal' || 'owngoal' || 'penalty' || 'penaltyshootoutgoal' => 'goal',
        'substitution' => 'substitution',
        'yellowcard' || 'redcard' || 'yellowredcard' => 'booking',
        _ => null,
      },
    };
    if (kind == null) continue;

    final participant =
        event['participant'] as Map<String, dynamic>? ?? const {};
    final player = event['player'] as Map<String, dynamic>? ?? const {};
    final relatedPlayer =
        event['relatedPlayer'] as Map<String, dynamic>? ?? const {};
    final detail = (typeData['code'] as String? ?? typeName).toLowerCase();
    final card = switch (typeId) {
      19 => 'YELLOW',
      20 => 'RED',
      21 => 'YELLOW_RED',
      _ => switch (detail.replaceAll(RegExp(r'[^a-z]'), '')) {
        'yellowcard' => 'YELLOW',
        'redcard' => 'RED',
        'yellowredcard' => 'YELLOW_RED',
        _ => null,
      },
    };
    events.add(
      MatchEvent(
        type: kind,
        minute: event['minute'] as int?,
        injuryTime: event['extra_minute'] as int?,
        team:
            event['participant_name'] as String? ??
            participant['name'] as String?,
        player: kind == 'substitution'
            ? null
            : event['player_name'] as String? ?? player['name'] as String?,
        assist: kind == 'goal'
            ? event['related_player_name'] as String? ??
                  relatedPlayer['name'] as String?
            : null,
        card: card,
        playerOut: kind == 'substitution'
            ? event['player_name'] as String? ?? player['name'] as String?
            : null,
        playerIn: kind == 'substitution'
            ? event['related_player_name'] as String? ??
                  relatedPlayer['name'] as String?
            : null,
      ),
    );
  }
  return _sortMatchEvents(events);
}

List<MatchEvent> _sortMatchEvents(List<MatchEvent> events) =>
    events..sort((a, b) {
      final minuteOrder = (a.minute ?? 0).compareTo(b.minute ?? 0);
      if (minuteOrder != 0) return minuteOrder;
      return (a.injuryTime ?? 0).compareTo(b.injuryTime ?? 0);
    });

const apiFootballIndonesiaLiga1Id = 274;

DateTime _providerDate(String? value) {
  if (value == null || value.isEmpty) {
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
  final hasTimezone =
      value.endsWith('Z') || RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(value);
  return DateTime.tryParse(hasTimezone ? value : '${value}Z') ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

String _apiFootballStatus(String? status) => switch (status) {
  'NS' || 'TBD' => 'SCHEDULED',
  '1H' || '2H' || 'ET' || 'P' || 'LIVE' => 'IN_PLAY',
  'HT' || 'BT' => 'PAUSED',
  'FT' || 'AET' || 'PEN' => 'FINISHED',
  'PST' => 'POSTPONED',
  'CANC' => 'CANCELLED',
  'ABD' => 'ABANDONED',
  'SUSP' => 'SUSPENDED',
  _ => status ?? 'UNKNOWN',
};

String _sportMonksStatus(String? status) => switch (status?.toUpperCase()) {
  'NS' || 'NOT STARTED' => 'SCHEDULED',
  'INPLAY' || 'LIVE' || '1ST HALF' || '2ND HALF' => 'IN_PLAY',
  'HT' || 'HALF TIME' => 'PAUSED',
  'FT' || 'AET' || 'PEN' || 'FINISHED' => 'FINISHED',
  'POSTPONED' || 'PST' => 'POSTPONED',
  'CANCELLED' || 'CANC' => 'CANCELLED',
  'ABANDONED' || 'ABD' => 'ABANDONED',
  'SUSPENDED' || 'SUSP' => 'SUSPENDED',
  _ => status?.toUpperCase() ?? 'UNKNOWN',
};

bool _isIndonesiaLiga1(String? league, String? country) =>
    league?.toLowerCase().contains('liga 1') == true &&
    country?.toLowerCase() == 'indonesia';
