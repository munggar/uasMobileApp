'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const {
  API_FOOTBALL_LEAGUES,
  findUniqueFixture,
  parseProviderStatistics,
  classifyProviderFailure,
  pruneRequestTimes,
} = require('../match_statistics');
const { normalizeFootballDataRequest } = require('../football_data_proxy');

const match = {
  utcDate: '2026-12-14T20:30:00Z',
  homeTeam: { name: 'Sport Lisboa e Benfica' },
  awayTeam: { name: 'Sporting Clube de Braga' },
};
const fixture = {
  fixture: { id: 778899, date: '2026-12-14T20:30:00+00:00' },
  teams: { home: { id: 101, name: 'Benfica' }, away: { id: 102, name: 'Sporting Braga' } },
};

test('competition codes map to the provider leagues for all supported competitions', () => {
  assert.deepEqual(Object.keys(API_FOOTBALL_LEAGUES), [
    'WC', 'CL', 'BL1', 'DED', 'BSA', 'PD', 'FL1', 'ELC', 'PPL', 'EC', 'SA', 'PL',
  ]);
  assert.equal(API_FOOTBALL_LEAGUES.PPL, 94);
  assert.equal(API_FOOTBALL_LEAGUES.PL, 39);
});

test('fixture matching requires both clubs, matching order, and a close kickoff', () => {
  assert.deepEqual(findUniqueFixture([fixture], match), {
    status: 'available', fixtureId: 778899, homeId: 101, awayId: 102,
  });
  assert.equal(findUniqueFixture([{ ...fixture, teams: { home: fixture.teams.away, away: fixture.teams.home } }], match).status, 'fixture_not_found');
  assert.equal(findUniqueFixture([{ ...fixture, fixture: { ...fixture.fixture, date: '2026-12-15T20:30:00Z' } }], match).status, 'fixture_not_found');
  assert.equal(findUniqueFixture([{ ...fixture, teams: { home: { id: 1, name: 'Manchester' }, away: fixture.teams.away } }], match).status, 'fixture_not_found');
});

test('ambiguous provider fixture candidates are rejected instead of guessing', () => {
  assert.equal(findUniqueFixture([fixture, { ...fixture, fixture: { ...fixture.fixture, id: 778900 } }], match).status, 'ambiguous_fixture');
});

test('statistics parser maps only provider values and omits missing numbers', () => {
  const payload = {
    response: [
      { team: { id: 101 }, statistics: [
        { type: 'Ball Possession', value: '54%' },
        { type: 'Total Shots', value: 12 },
        { type: 'Corner Kicks', value: null },
      ] },
      { team: { id: 102 }, statistics: [
        { type: 'Ball Possession', value: '46%' },
        { type: 'Total Shots', value: 8 },
      ] },
    ],
  };
  assert.deepEqual(parseProviderStatistics(payload, { homeId: 101, awayId: 102 }), {
    status: 'available', home: { ball_possession: 54, shots: 12 }, away: { ball_possession: 46, shots: 8 },
  });
});

test('empty, malformed, and incomplete stats receive distinct safe statuses', () => {
  assert.equal(parseProviderStatistics({ response: [] }, fixture).status, 'unavailable_not_provided');
  assert.equal(parseProviderStatistics({ response: {} }, fixture).status, 'invalid_response');
  assert.equal(parseProviderStatistics({ response: [{ team: { id: 101 }, statistics: [] }] }, { homeId: 101, awayId: 102 }).status, 'invalid_response');
  assert.equal(parseProviderStatistics({ response: [
    { team: { id: 101 }, statistics: [] }, { team: { id: 102 }, statistics: [] },
  ] }, { homeId: 101, awayId: 102 }).status, 'unavailable_not_provided');
});

test('provider plan errors are not mislabeled as missing fixture data', () => {
  assert.equal(classifyProviderFailure(200, { plan: 'Free plans do not include season 2026' }), 'unsupported_plan');
  assert.equal(classifyProviderFailure(404, {}), 'fixture_not_found');
  assert.equal(classifyProviderFailure(503, {}), 'provider_error');
});

test('Football-Data proxy accepts supported routes and rejects arbitrary paths or queries', () => {
  assert.deepEqual(normalizeFootballDataRequest('competitions/PL/standings', { season: '2026' }), {
    path: 'competitions/PL/standings', query: 'season=2026',
  });
  assert.equal(normalizeFootballDataRequest('matches', { competitions: 'PL,IDN' }), null);
  assert.equal(normalizeFootballDataRequest('https://attacker.example/secret', {}), null);
  assert.equal(normalizeFootballDataRequest('competitions/IDN/matches', {}), null);
  assert.equal(normalizeFootballDataRequest('teams/10', { url: 'https://attacker.example' }), null);
  assert.equal(normalizeFootballDataRequest('matches', { limit: '101' }), null);
});

test('global provider request windows prune expired entries before enforcing quotas', () => {
  assert.deepEqual(pruneRequestTimes([100, 50000, 59000, NaN, 'invalid'], 60000, 60000), [100, 50000, 59000]);
  assert.equal(pruneRequestTimes([100, 50000, 59000], 60000, 60000).length < 9, true);
  assert.equal(pruneRequestTimes(Array.from({ length: 80 }, (_, index) => 1000 + index), 1500, 86400000).length, 80);
});
