'use strict';

const API_FOOTBALL_LEAGUES = Object.freeze({
  WC: 1, CL: 2, BL1: 78, DED: 88, BSA: 71, PD: 140,
  FL1: 61, ELC: 40, PPL: 94, EC: 4, SA: 135, PL: 39,
});

const STATISTIC_KEYS = Object.freeze({
  'Ball Possession': 'ball_possession',
  'Total Shots': 'shots',
  'Shots on Goal': 'shots_on_goal',
  'Shots off Goal': 'shots_off_goal',
  'Corner Kicks': 'corner_kicks',
  Fouls: 'fouls',
  Offsides: 'offsides',
  'Goalkeeper Saves': 'saves',
  'Yellow Cards': 'yellow_cards',
  'Yellow Red Cards': 'yellow_red_cards',
  'Red Cards': 'red_cards',
  'Free Kicks': 'free_kicks',
  'Goal Kicks': 'goal_kicks',
  Throwins: 'throw_ins',
});
const ONE_WORD_TEAM_ALIASES = [
  ['benfica', 'benfica lisboa'],
  ['braga', 'sporting braga'],
  ['ajax', 'ajax amsterdam'],
  ['psv', 'psv eindhoven'],
];

function normalizeTeamName(name) {
  return String(name || '').normalize('NFKD').replace(/[\u0300-\u036f]/g, '')
    .toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim()
    .split(/\s+/).filter(token => token && !new Set([
      'fc', 'cf', 'afc', 'sc', 'ac', 'rc', 'rcd', 'club', 'clube', 'de', 'e', 'the', 'sport', 'football', 'lisboa',
    ]).has(token));
}

function sameTeamName(left, right) {
  const a = normalizeTeamName(left);
  const b = normalizeTeamName(right);
  if (!a.length || !b.length) return false;
  if (a.join(' ') === b.join(' ')) return true;
  const aliasPair = `${a.join(' ')}|${b.join(' ')}`;
  if (ONE_WORD_TEAM_ALIASES.some(([short, long]) =>
    aliasPair === `${short}|${long}` || aliasPair === `${long}|${short}`)) return true;
  const shorter = a.length <= b.length ? a : b;
  const longer = a.length <= b.length ? b : a;
  if (shorter.length === 1) return false;
  return shorter.every(token => longer.includes(token));
}

function findUniqueFixture(fixtures, match, toleranceHours = 12) {
  const kickoff = Date.parse(match?.utcDate || '');
  if (!Number.isFinite(kickoff) || !Array.isArray(fixtures)) return { status: 'invalid_response' };
  const candidates = fixtures.filter(row => {
    const fixture = row?.fixture;
    const teams = row?.teams;
    const timestamp = Date.parse(fixture?.date || '');
    return Number.isFinite(timestamp) && Math.abs(timestamp - kickoff) <= toleranceHours * 3600000 &&
      sameTeamName(match.homeTeam?.name, teams?.home?.name) &&
      sameTeamName(match.awayTeam?.name, teams?.away?.name);
  });
  if (candidates.length > 1) return { status: 'ambiguous_fixture' };
  if (!candidates.length) return { status: 'fixture_not_found' };
  const fixtureId = Number(candidates[0]?.fixture?.id);
  const homeId = Number(candidates[0]?.teams?.home?.id);
  const awayId = Number(candidates[0]?.teams?.away?.id);
  if (![fixtureId, homeId, awayId].every(value => Number.isInteger(value) && value > 0)) {
    return { status: 'invalid_response' };
  }
  return { status: 'available', fixtureId, homeId, awayId };
}

function parseProviderStatistics(payload, fixture) {
  if (!payload || typeof payload !== 'object' || !Array.isArray(payload.response)) {
    return { status: 'invalid_response' };
  }
  if (!payload.response.length) return { status: 'unavailable_not_provided' };
  const byTeam = new Map(payload.response.map(row => [Number(row?.team?.id), row]));
  const homeRow = byTeam.get(fixture.homeId);
  const awayRow = byTeam.get(fixture.awayId);
  if (!homeRow || !awayRow || !Array.isArray(homeRow.statistics) || !Array.isArray(awayRow.statistics)) {
    return { status: 'invalid_response' };
  }
  const parse = entries => {
    const values = {};
    for (const entry of entries) {
      const key = STATISTIC_KEYS[entry?.type];
      if (!key || entry.value == null) continue;
      const numeric = Number(String(entry.value).replace('%', '').trim());
      if (Number.isFinite(numeric)) values[key] = numeric;
    }
    return values;
  };
  const home = parse(homeRow.statistics);
  const away = parse(awayRow.statistics);
  if (!Object.keys(home).length || !Object.keys(away).length) {
    return { status: 'unavailable_not_provided' };
  }
  return { status: 'available', home, away };
}

function classifyProviderFailure(httpStatus, errors) {
  const detail = typeof errors === 'string' ? errors : JSON.stringify(errors || '');
  if (/plan|season|subscription|upgrade/i.test(detail)) return 'unsupported_plan';
  if (httpStatus === 404) return 'fixture_not_found';
  return 'provider_error';
}

function pruneRequestTimes(requestTimes, now, windowMs) {
  if (!Array.isArray(requestTimes)) return [];
  return requestTimes.filter(timestamp => Number.isFinite(timestamp) && now - timestamp < windowMs);
}

module.exports = {
  API_FOOTBALL_LEAGUES,
  findUniqueFixture,
  parseProviderStatistics,
  classifyProviderFailure,
  pruneRequestTimes,
};
