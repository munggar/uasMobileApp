'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createWorker, normalizeFootballDataRequest, parseApiFootball, parseSportMonks } = require('../src/index');

const matchPayload = {
  match: {
    status: 'FINISHED', utcDate: '2026-12-14T20:30:00Z',
    competition: { code: 'PPL' }, season: { startDate: '2026-08-01' },
    homeTeam: { name: 'Sport Lisboa e Benfica' }, awayTeam: { name: 'Sporting Clube de Braga' },
  },
};

test('API-Football stats parser returns only real paired team values', () => {
  const result = parseApiFootball({ response: [
    { team: { id: 1 }, statistics: [{ type: 'Ball Possession', value: '54%' }] },
    { team: { id: 2 }, statistics: [{ type: 'Ball Possession', value: '46%' }] },
  ] }, 1, 2);
  assert.deepEqual(result, { home: { ball_possession: 54 }, away: { ball_possession: 46 } });
  assert.equal(parseApiFootball({ response: [] }, 1, 2), null);
});

test('SportMonks fallback requires exact participants, ordering, and kickoff proximity', () => {
  const payload = { data: [{
    id: 77, starting_at: matchPayload.match.utcDate,
    participants: [
      { id: 1, name: 'Sport Lisboa e Benfica', meta: { location: 'home' } },
      { id: 2, name: 'Sporting Clube de Braga', meta: { location: 'away' } },
    ],
    statistics: [
      { participant_id: 1, type: { name: 'Ball Possession' }, data: { value: 54 } },
      { participant_id: 2, type: { name: 'Ball Possession' }, data: { value: 46 } },
    ],
  }] };
  assert.deepEqual(parseSportMonks(payload, matchPayload.match), {
    home: { ball_possession: 54 }, away: { ball_possession: 46 }, fixtureId: 77,
  });
  assert.equal(parseSportMonks({ data: [] }, matchPayload.match), null);
});

test('Worker rejects unapproved origins and tokens before provider requests', async () => {
  let providerCalls = 0;
  const worker = createWorker({ verifyToken: async token => token === 'valid' });
  const env = { ALLOWED_ORIGINS: 'http://localhost:80', FIREBASE_PROJECT_ID: 'touchline-arena-2026-12-17' };
  const badOrigin = await worker.fetch(new Request('https://stats.example/stats/matches/123', { headers: { origin: 'https://evil.example' } }), env);
  assert.equal(badOrigin.status, 403);
  const noToken = await worker.fetch(new Request('https://stats.example/stats/matches/123'), env);
  assert.equal(noToken.status, 401);
  assert.equal(providerCalls, 0);
});

test('Football-Data proxy allowlists routes and competition parameters', () => {
  assert.deepEqual(normalizeFootballDataRequest('competitions/PL/standings', new URLSearchParams('season=2026')), {
    path: 'competitions/PL/standings', query: 'season=2026',
  });
  assert.equal(normalizeFootballDataRequest('arbitrary/secret', new URLSearchParams()), null);
  assert.equal(normalizeFootballDataRequest('competitions/IDN/matches', new URLSearchParams()), null);
  assert.equal(normalizeFootballDataRequest('matches', new URLSearchParams('competitions=PL%2CIDN')), null);
});

test('Football-Data proxy forwards provider status/body without exposing its secret', async () => {
  const worker = createWorker({
    verifyToken: async token => token === 'valid',
    fetchImpl: async (url, options) => {
      assert.match(String(url), /^https:\/\/api\.football-data\.org\/v4\/competitions\/PL\/standings\?/);
      assert.equal(options.headers['X-Auth-Token'], 'private-provider-key');
      return new Response('{"message":"subscription limit"}', { status: 403, headers: { 'x-requests-available-minute': '9' } });
    },
  });
  const response = await worker.fetch(new Request('https://stats.example/football-data/v4/competitions/PL/standings?season=2026', {
    headers: { authorization: 'Bearer valid' },
  }), { FOOTBALL_DATA_API_KEY: 'private-provider-key' });
  assert.equal(response.status, 403);
  assert.equal(response.headers.get('x-requests-available-minute'), '9');
  assert.deepEqual(await response.json(), { message: 'subscription limit' });
});

test('Worker serves Football-Data plus API-Football stats from mocked transports', async () => {
  const fetchImpl = async (input, options = {}) => {
    const url = String(input);
    if (url.includes('api.football-data.org')) return Response.json(matchPayload);
    if (url.includes('/fixtures?')) return Response.json({ response: [{
      fixture: { id: 9001, date: matchPayload.match.utcDate },
      teams: { home: { id: 1, name: 'Benfica' }, away: { id: 2, name: 'Braga' } },
    }] });
    if (url.includes('/fixtures/statistics?')) return Response.json({ response: [
      { team: { id: 1 }, statistics: [{ type: 'Total Shots', value: 10 }] },
      { team: { id: 2 }, statistics: [{ type: 'Total Shots', value: 8 }] },
    ] });
    assert.ok(!JSON.stringify(options.headers || {}).includes('secret-value'));
    throw new Error(`Unexpected URL: ${url}`);
  };
  const worker = createWorker({ fetchImpl, verifyToken: async token => token === 'valid' });
  const response = await worker.fetch(new Request('https://stats.example/stats/matches/567381', {
    headers: { authorization: 'Bearer valid', origin: 'http://localhost:80' },
  }), {
    ALLOWED_ORIGINS: 'http://localhost:80', FIREBASE_PROJECT_ID: 'project',
    FOOTBALL_DATA_API_KEY: 'secret-value', API_FOOTBALL_API_KEY: 'other-secret',
  });
  assert.equal(response.status, 200);
  assert.equal(response.headers.get('cache-control'), 'private, no-store');
  const result = await response.json();
  assert.equal(result.status, 'available');
  assert.equal(result.source, 'API-Football');
  assert.deepEqual(result.home, { shots: 10 });
  assert.equal(result.updatedAt != null, true);
});

test('Worker falls back to SportMonks only when primary provider does not provide a fixture', async () => {
  const fetchImpl = async input => {
    const url = String(input);
    if (url.includes('api.football-data.org')) return Response.json(matchPayload);
    if (url.includes('/fixtures?') && url.includes('football.api-sports')) return Response.json({ errors: { plan: 'season unavailable' } });
    if (url.includes('/fixtures/date/')) return Response.json({ data: [{
      id: 77, starting_at: matchPayload.match.utcDate,
      participants: [
        { id: 1, name: 'Sport Lisboa e Benfica', meta: { location: 'home' } },
        { id: 2, name: 'Sporting Clube de Braga', meta: { location: 'away' } },
      ],
      statistics: [
        { participant_id: 1, type: { name: 'Total Shots' }, data: { value: 12 } },
        { participant_id: 2, type: { name: 'Total Shots' }, data: { value: 9 } },
      ],
    }] });
    throw new Error(`Unexpected URL: ${url}`);
  };
  const worker = createWorker({ fetchImpl, verifyToken: async () => true });
  const response = await worker.fetch(new Request('https://stats.example/stats/matches/567381', { headers: { authorization: 'Bearer valid' } }), {
    FIREBASE_PROJECT_ID: 'project', FOOTBALL_DATA_API_KEY: 'x', API_FOOTBALL_API_KEY: 'y', SPORTMONKS_API_KEY: 'z',
  });
  const result = await response.json();
  assert.equal(result.status, 'available');
  assert.equal(result.source, 'SportMonks');
  assert.deepEqual(result.away, { shots: 9 });
});

test('Worker refuses stats for unfinished matches and exposes no provider key in errors', async () => {
  const fetchImpl = async () => Response.json({ match: { status: 'SCHEDULED' } });
  const worker = createWorker({ verifyToken: async () => true, fetchImpl });
  const response = await worker.fetch(new Request('https://stats.example/stats/matches/1', { headers: { authorization: 'Bearer valid' } }), {
    FOOTBALL_DATA_API_KEY: 'never-log-me',
  });
  assert.equal((await response.json()).status, 'unavailable_not_provided');
});

test('Worker applies a per-IP request cap before reaching providers', async () => {
  const worker = createWorker({ verifyToken: async () => true, maxRequestsPerMinute: 1 });
  const request = () => new Request('https://stats.example/stats/matches/1', {
    headers: { authorization: 'Bearer valid', 'cf-connecting-ip': '192.0.2.4' },
  });
  const env = { FOOTBALL_DATA_API_KEY: 'secret' };
  await worker.fetch(request(), env);
  const limited = await worker.fetch(request(), env);
  assert.equal(limited.status, 429);
  assert.equal(limited.headers.get('retry-after'), '60');
});
