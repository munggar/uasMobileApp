import 'package:cloud_firestore/cloud_firestore.dart';

class ArenaProfile {
  const ArenaProfile({
    required this.nickname,
    required this.xp,
    required this.points,
    required this.gamesPlayed,
    required this.level,
    required this.rank,
    required this.nextLevelXp,
    this.checkInStreak = 0,
    this.checkInCount = 0,
    this.tier = 'Rookie',
    this.lastCheckInDate,
    this.achievements = const [],
    this.equippedFrameId,
    this.showcaseItemIds = const [],
  });

  final String nickname;
  final int xp;
  final int points;
  final int gamesPlayed;
  final int level;
  final String rank;
  final int nextLevelXp;
  final int checkInStreak;
  final int checkInCount;
  final String tier;
  final String? lastCheckInDate;
  final List<String> achievements;
  final String? equippedFrameId;
  final List<String> showcaseItemIds;

  factory ArenaProfile.fromJson(Map<String, dynamic> json) => ArenaProfile(
    nickname: json['nickname'] as String? ?? 'Penggemar TOUCHLINE',
    xp: (json['xp'] as num?)?.toInt() ?? 0,
    points: (json['points'] as num?)?.toInt() ?? 0,
    gamesPlayed: (json['gamesPlayed'] as num?)?.toInt() ?? 0,
    level: (json['level'] as num?)?.toInt() ?? 1,
    rank: json['rank'] as String? ?? 'Rookie',
    nextLevelXp: (json['nextLevelXp'] as num?)?.toInt() ?? 100,
    checkInStreak: (json['checkInStreak'] as num?)?.toInt() ?? 0,
    checkInCount: (json['checkInCount'] as num?)?.toInt() ?? 0,
    tier: json['tier'] as String? ?? 'Rookie',
    lastCheckInDate: json['lastCheckInDate'] as String?,
    achievements:
        (json['achievements'] as List<dynamic>?)
            ?.whereType<String>()
            .toList() ??
        const [],
    equippedFrameId: json['equippedFrameId'] as String?,
    showcaseItemIds:
        (json['showcaseItemIds'] as List<dynamic>?)
            ?.whereType<String>()
            .toList() ??
        const [],
  );
}

class ArenaLeaderboardEntry {
  const ArenaLeaderboardEntry({
    required this.nickname,
    required this.points,
    required this.xp,
    required this.level,
    required this.rank,
    this.tier = 'Rookie',
  });
  final String nickname;
  final int points, xp, level;
  final String rank;
  final String tier;
  factory ArenaLeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      ArenaLeaderboardEntry(
        nickname: json['nickname'] as String? ?? 'Pemain TOUCHLINE',
        points: (json['points'] as num?)?.toInt() ?? 0,
        xp: (json['xp'] as num?)?.toInt() ?? 0,
        level: (json['level'] as num?)?.toInt() ?? 1,
        rank: json['rank'] as String? ?? 'Rookie',
        tier: json['tier'] as String? ?? 'Rookie',
      );
}

class ArenaPrediction {
  const ArenaPrediction({
    required this.matchId,
    required this.home,
    required this.away,
    required this.homeGoals,
    required this.awayGoals,
    required this.status,
    this.competition,
    this.kickoff,
    this.actualHome,
    this.actualAway,
    this.outcome,
  });
  final int matchId, homeGoals, awayGoals;
  final int? actualHome, actualAway;
  final String home, away, status;
  final String? competition, outcome;
  final DateTime? kickoff;
  factory ArenaPrediction.fromJson(String id, Map<String, dynamic> json) =>
      ArenaPrediction(
        matchId: (json['matchId'] as num?)?.toInt() ?? int.tryParse(id) ?? 0,
        home: json['home'] as String? ?? 'Tuan rumah',
        away: json['away'] as String? ?? 'Tim tamu',
        homeGoals: (json['homeGoals'] as num?)?.toInt() ?? 0,
        awayGoals: (json['awayGoals'] as num?)?.toInt() ?? 0,
        status: json['status'] as String? ?? 'PENDING',
        competition: json['competition'] as String?,
        kickoff: _dateValue(json['kickoff']),
        actualHome: (json['actualHome'] as num?)?.toInt(),
        actualAway: (json['actualAway'] as num?)?.toInt(),
        outcome: json['outcome'] as String?,
      );
}

class ArenaHistoryEvent {
  const ArenaHistoryEvent({
    required this.type,
    required this.points,
    required this.xp,
    required this.createdAt,
    this.outcome,
    this.detail = const {},
  });
  final String type;
  final int points, xp;
  final String? outcome;
  final DateTime? createdAt;
  final Map<String, dynamic> detail;
  factory ArenaHistoryEvent.fromJson(Map<String, dynamic> json) =>
      ArenaHistoryEvent(
        type: json['type'] as String? ?? 'GAME',
        points: (json['points'] as num?)?.toInt() ?? 0,
        xp: (json['xp'] as num?)?.toInt() ?? 0,
        outcome: json['outcome'] as String?,
        createdAt: _dateValue(json['createdAt']),
        detail: json['detail'] as Map<String, dynamic>? ?? const {},
      );
}

class ArenaReward {
  const ArenaReward({
    required this.id,
    required this.type,
    required this.name,
    required this.cost,
    this.color,
    this.team,
    this.crest,
    this.goals,
    this.assists,
    this.competition,
  });
  final String id, type, name;
  final int cost;
  final String? color, team, crest, competition;
  final int? goals, assists;
  factory ArenaReward.fromJson(Map<String, dynamic> json) => ArenaReward(
    id: json['id'] as String? ?? '',
    type: json['type'] as String? ?? 'card',
    name: json['name'] as String? ?? 'Item',
    cost: (json['cost'] as num?)?.toInt() ?? 0,
    color: json['color'] as String?,
    team: json['team'] as String?,
    crest: json['crest'] as String?,
    goals: (json['goals'] as num?)?.toInt(),
    assists: (json['assists'] as num?)?.toInt(),
    competition: json['competition'] as String?,
  );
}

DateTime? _dateValue(Object? value) {
  if (value is DateTime) return value;
  if (value is Timestamp) return value.toDate();
  return value is String ? DateTime.tryParse(value) : null;
}
