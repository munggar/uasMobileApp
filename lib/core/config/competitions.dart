/// Central registry for the Football-Data.org v4 competitions used by the app.
/// IDs and emblem URLs are the values verified from the API on 2026-12-14;
/// runtime metadata returned by the API takes precedence when available.
class Competition {
  const Competition(
    this.code,
    this.id,
    this.name,
    this.apiName,
    this.country,
    this.mark,
    this.emblemUrl, {
    this.standingsSupported = true,
    this.providerOnly = false,
  });

  final String code;
  final int id;
  final String name;
  final String apiName;
  final String country;
  final String mark;
  final String emblemUrl;
  final bool standingsSupported;
  final bool providerOnly;
}

const competitions = <Competition>[
  Competition(
    'WC',
    2000,
    'FIFA World Cup',
    'FIFA World Cup',
    'DUNIA',
    'WC',
    'https://crests.football-data.org/wm26.png',
  ),
  Competition(
    'CL',
    2001,
    'UEFA Champions League',
    'UEFA Champions League',
    'EROPA',
    'CL',
    'https://crests.football-data.org/CL.png',
  ),
  Competition(
    'BL1',
    2002,
    'Bundesliga',
    'Bundesliga',
    'JERMAN',
    'BL',
    'https://crests.football-data.org/BL1.png',
  ),
  Competition(
    'DED',
    2003,
    'Eredivisie',
    'Eredivisie',
    'BELANDA',
    'ED',
    'https://crests.football-data.org/ED.png',
  ),
  Competition(
    'BSA',
    2013,
    'Campeonato Brasileiro Série A',
    'Campeonato Brasileiro Série A',
    'BRASIL',
    'BSA',
    'https://crests.football-data.org/bsa.png',
  ),
  Competition(
    'PD',
    2014,
    'La Liga',
    'Primera Division',
    'SPANYOL',
    'LL',
    'https://crests.football-data.org/laliga.png',
  ),
  Competition(
    'FL1',
    2015,
    'Ligue 1',
    'Ligue 1',
    'PRANCIS',
    'L1',
    'https://crests.football-data.org/FL1.png',
  ),
  Competition(
    'ELC',
    2016,
    'EFL Championship',
    'Championship',
    'INGGRIS',
    'ELC',
    'https://crests.football-data.org/ELC.png',
  ),
  Competition(
    'PPL',
    2017,
    'Primeira Liga',
    'Primeira Liga',
    'PORTUGAL',
    'PPL',
    'https://crests.football-data.org/PPL.png',
  ),
  Competition(
    'EC',
    2018,
    'UEFA European Championship',
    'European Championship',
    'EROPA',
    'EC',
    'https://crests.football-data.org/ec.png',
    standingsSupported: false,
  ),
  Competition(
    'SA',
    2019,
    'Serie A',
    'Serie A',
    'ITALIA',
    'SA',
    'https://crests.football-data.org/c111.png',
  ),
  Competition(
    'PL',
    2021,
    'Premier League',
    'Premier League',
    'INGGRIS',
    'PL',
    'https://crests.football-data.org/PL.png',
  ),
  Competition(
    'ID1',
    0,
    'Liga 1 Indonesia',
    'Liga 1',
    'INDONESIA',
    'ID1',
    '',
    standingsSupported: false,
    providerOnly: true,
  ),
];

const allCompetition = Competition('ALL', 0, 'Semua', 'Semua', '', 'SEMUA', '');
const competitionOptions = <Competition>[allCompetition, ...competitions];

Competition competitionForCode(String code) => competitions.firstWhere(
  (competition) => competition.code == code,
  orElse: () => Competition(code, 0, code, code, '', code, ''),
);

String competitionDisplayName(String? code, [String? fallback]) {
  for (final competition in competitions) {
    if (competition.code == code) return competition.name;
  }
  return fallback ?? 'Pertandingan';
}
