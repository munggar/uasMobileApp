'use strict';

const COMPETITION_LEAGUES = Object.freeze({
  WC: 1, CL: 2, BL1: 78, DED: 88, BSA: 71, PD: 140,
  FL1: 61, ELC: 40, PPL: 94, EC: 4, SA: 135, PL: 39,
});

const STAT_KEYS = Object.freeze({
  'Ball Possession': 'ball_possession', 'Total Shots': 'shots',
  'Shots on Goal': 'shots_on_goal', 'Shots off Goal': 'shots_off_goal',
  'Corner Kicks': 'corner_kicks', Fouls: 'fouls', Offsides: 'offsides',
  'Goalkeeper Saves': 'saves', 'Yellow Cards': 'yellow_cards',
  'Yellow Red Cards': 'yellow_red_cards', 'Red Cards': 'red_cards',
  'Free Kicks': 'free_kicks', 'Goal Kicks': 'goal_kicks', Throwins: 'throw_ins',
});
const ALLOWED_COMPETITIONS = new Set(['WC', 'CL', 'BL1', 'DED', 'BSA', 'PD', 'FL1', 'ELC', 'PPL', 'EC', 'SA', 'PL']);
const ALLOWED_QUERY_KEYS = new Set(['dateFrom', 'dateTo', 'season', 'competitions', 'status', 'limit', 'date']);
let cachedFirebaseKeys;
let cachedFirebaseKeysAt = 0;
let firebaseKeysRequest;

function normalizeFootballDataRequest(path, query) {
  if (!path || path.length > 120 || path.includes('..') || path.includes('://')) return null;
  const normalizedPath = path.replace(/^\/+|\/+$/g, '');
  const allowed = normalizedPath === 'competitions' || normalizedPath === 'matches' ||
    /^matches\/\d+(?:\/head2head)?$/.test(normalizedPath) ||
    /^teams\/\d+(?:\/matches)?$/.test(normalizedPath) ||
    /^persons\/\d+$/.test(normalizedPath) ||
    /^competitions\/[A-Z0-9]{2,5}(?:\/(?:matches|standings|teams|scorers))?$/.test(normalizedPath);
  if (!allowed) return null;
  const competition = normalizedPath.match(/^competitions\/([A-Z0-9]{2,5})/);
  if (competition && !ALLOWED_COMPETITIONS.has(competition[1])) return null;
  const params = new URLSearchParams();
  for (const [key, value] of query) {
    if (!ALLOWED_QUERY_KEYS.has(key) || value.length > 120 || /[\r\n]/.test(value)) return null;
    if (key === 'competitions' && value.split(',').some(code => !ALLOWED_COMPETITIONS.has(code))) return null;
    if (key === 'season' && !/^\d{4}$/.test(value)) return null;
    if (key === 'limit' && (!/^\d{1,3}$/.test(value) || Number(value) > 100)) return null;
    params.append(key, value);
  }
  return { path: normalizedPath, query: params.toString() };
}

function json(data, status = 200, headers = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', ...headers },
  });
}

function safeProviderError(error) {
  const text = typeof error === 'string' ? error : JSON.stringify(error || '');
  if (/plan|season|subscription|upgrade/i.test(text)) return 'unsupported_plan';
  return 'provider_error';
}

function parseApiFootball(payload, homeId, awayId) {
  const teams = new Map((payload?.response || []).map(row => [Number(row?.team?.id), row]));
  const homeRow = teams.get(Number(homeId));
  const awayRow = teams.get(Number(awayId));
  if (!homeRow || !awayRow || !Array.isArray(homeRow.statistics) || !Array.isArray(awayRow.statistics)) {
    return null;
  }
  const values = entries => Object.fromEntries(entries.flatMap(entry => {
    const key = STAT_KEYS[entry?.type];
    const value = entry?.value == null ? NaN : Number(String(entry.value).replace('%', '').trim());
    return key && Number.isFinite(value) ? [[key, value]] : [];
  }));
  const home = values(homeRow.statistics);
  const away = values(awayRow.statistics);
  return Object.keys(home).length && Object.keys(away).length ? { home, away } : null;
}

function normalizeName(value) {
  return String(value || '').normalize('NFKD').replace(/[\u0300-\u036f]/g, '')
    .toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim()
    .split(/\s+/).filter(part => part && ![
      'fc', 'cf', 'afc', 'sc', 'ac', 'rc', 'de', 'the', 'sport', 'sporting', 'clube', 'e', 'lisboa',
    ].includes(part)).join(' ');
}

function parseSportMonks(payload, match) {
  if (!Array.isArray(payload?.data)) return null;
  const targetTime = Date.parse(match.utcDate || '');
  const targetHome = normalizeName(match.homeTeam?.name);
  const targetAway = normalizeName(match.awayTeam?.name);
  const candidates = payload.data.filter(fixture => {
    const participants = fixture.participants || [];
    const home = participants.find(row => row.meta?.location === 'home');
    const away = participants.find(row => row.meta?.location === 'away');
    return Math.abs(Date.parse(fixture.starting_at || '') - targetTime) <= 12 * 60 * 60 * 1000 &&
      normalizeName(home?.name) === targetHome && normalizeName(away?.name) === targetAway;
  });
  if (candidates.length !== 1) return null;
  const fixture = candidates[0];
  const participants = fixture.participants || [];
  const home = participants.find(row => row.meta?.location === 'home');
  const away = participants.find(row => row.meta?.location === 'away');
  if (!home || !away || !Array.isArray(fixture.statistics)) return null;
  const map = entries => Object.fromEntries(entries.flatMap(row => {
    const key = STAT_KEYS[row.type?.name] || STAT_KEYS[row.type_name];
    const raw = row.data?.value ?? row.value;
    const value = raw == null ? NaN : Number(String(raw).replace('%', '').trim());
    return Number(row.participant_id) === Number(home.id) && key && Number.isFinite(value)
      ? [[key, value]] : [];
  }));
  const homeStats = map(fixture.statistics);
  const awayStats = Object.fromEntries(fixture.statistics.flatMap(row => {
    const key = STAT_KEYS[row.type?.name] || STAT_KEYS[row.type_name];
    const raw = row.data?.value ?? row.value;
    const value = raw == null ? NaN : Number(String(raw).replace('%', '').trim());
    return Number(row.participant_id) === Number(away.id) && key && Number.isFinite(value)
      ? [[key, value]] : [];
  }));
  return Object.keys(homeStats).length && Object.keys(awayStats).length
    ? { home: homeStats, away: awayStats, fixtureId: fixture.id } : null;
}

async function verifyFirebaseIdToken(token, projectId, fetchImpl = fetch) {
  const parts = String(token || '').split('.');
  if (parts.length !== 3 || !projectId) return false;
  try {
    const decode = part => JSON.parse(atob(part.replace(/-/g, '+').replace(/_/g, '/')));
    const header = decode(parts[0]);
    const claims = decode(parts[1]);
    const now = Math.floor(Date.now() / 1000);
    if (header.alg !== 'RS256' || !header.kid || claims.aud !== projectId ||
        claims.iss !== `https://securetoken.google.com/${projectId}` ||
        typeof claims.sub !== 'string' || !claims.sub || !Number.isFinite(claims.exp) ||
        !Number.isFinite(claims.iat) || claims.exp <= now || claims.iat > now) return false;
    let jwks = cachedFirebaseKeys;
    if (!jwks || Date.now() - cachedFirebaseKeysAt > 60 * 60 * 1000) {
      firebaseKeysRequest ??= fetchImpl('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com')
        .then(async response => {
          if (!response.ok) throw new Error('Unable to load Firebase signing keys');
          const value = await response.json();
          cachedFirebaseKeys = value;
          cachedFirebaseKeysAt = Date.now();
          return value;
        }).finally(() => { firebaseKeysRequest = undefined; });
      jwks = await firebaseKeysRequest;
    }
    const key = jwks.keys?.find(row => row.kid === header.kid && row.alg === 'RS256');
    if (!key) return false;
    const cryptoKey = await crypto.subtle.importKey('jwk', key, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
    const signature = Uint8Array.from(atob(parts[2].replace(/-/g, '+').replace(/_/g, '/')), char => char.charCodeAt(0));
    return crypto.subtle.verify('RSASSA-PKCS1-v1_5', cryptoKey, signature, new TextEncoder().encode(`${parts[0]}.${parts[1]}`));
  } catch (_) {
    return false;
  }
}

async function readJson(response) {
  try { return await response.json(); } catch (_) { return null; }
}

async function fetchApiFootballStats(match, env, fetchImpl) {
  if (!env.API_FOOTBALL_API_KEY) return null;
  const competition = match.competition?.code;
  const league = COMPETITION_LEAGUES[competition];
  const season = Number(String(match.season?.startDate || '').slice(0, 4));
  const kickoff = Date.parse(match.utcDate || '');
  if (!league || !Number.isInteger(season) || !Number.isFinite(kickoff)) return null;
  const dayBefore = new Date(kickoff - 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const dayAfter = new Date(kickoff + 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const params = new URLSearchParams({ league: String(league), season: String(season), from: dayBefore, to: dayAfter, timezone: 'UTC' });
  const headers = { 'x-apisports-key': env.API_FOOTBALL_API_KEY, accept: 'application/json' };
  const fixtureResponse = await fetchImpl(`https://v3.football.api-sports.io/fixtures?${params}`, { headers, signal: AbortSignal.timeout(10000) });
  const fixtures = await readJson(fixtureResponse);
  if (!fixtureResponse.ok || fixtures?.errors && Object.keys(fixtures.errors).length) return { failure: safeProviderError(fixtures?.errors || fixtureResponse.status) };
  const normalize = name => normalizeName(name);
  const matches = (fixtures?.response || []).filter(row => {
    const time = Date.parse(row.fixture?.date || '');
    return Math.abs(time - kickoff) <= 12 * 60 * 60 * 1000 &&
      normalize(row.teams?.home?.name) === normalize(match.homeTeam?.name) &&
      normalize(row.teams?.away?.name) === normalize(match.awayTeam?.name);
  });
  if (matches.length !== 1) return { failure: 'fixture_not_found' };
  const fixtureId = matches[0].fixture?.id;
  const statsResponse = await fetchImpl(`https://v3.football.api-sports.io/fixtures/statistics?fixture=${encodeURIComponent(fixtureId)}`, { headers, signal: AbortSignal.timeout(10000) });
  const statsPayload = await readJson(statsResponse);
  if (!statsResponse.ok || statsPayload?.errors && Object.keys(statsPayload.errors).length) return { failure: safeProviderError(statsPayload?.errors || statsResponse.status) };
  const stats = parseApiFootball(statsPayload, matches[0].teams.home.id, matches[0].teams.away.id);
  return stats ? { ...stats, source: 'API-Football', fixtureId } : { failure: 'unavailable_not_provided' };
}

async function fetchSportMonksStats(match, env, fetchImpl) {
  if (!env.SPORTMONKS_API_KEY) return null;
  const kickoff = Date.parse(match.utcDate || '');
  if (!Number.isFinite(kickoff)) return null;
  const day = new Date(kickoff).toISOString().slice(0, 10);
  const url = new URL(`https://api.sportmonks.com/v3/football/fixtures/date/${day}`);
  url.searchParams.set('api_token', env.SPORTMONKS_API_KEY);
  url.searchParams.set('include', 'participants;statistics.type');
  const response = await fetchImpl(url, { headers: { accept: 'application/json' }, signal: AbortSignal.timeout(10000) });
  const payload = await readJson(response);
  if (!response.ok) return { failure: safeProviderError(payload?.message || response.status) };
  const stats = parseSportMonks(payload, match);
  return stats ? { ...stats, source: 'SportMonks' } : { failure: 'fixture_not_found' };
}

async function getStatistics(matchId, env, fetchImpl = fetch) {
  if (!env.FOOTBALL_DATA_API_KEY) return { status: 'provider_error', message: 'Football-Data.org belum dikonfigurasi pada Worker.' };
  const matchResponse = await fetchImpl(`https://api.football-data.org/v4/matches/${matchId}`, {
    headers: { 'X-Auth-Token': env.FOOTBALL_DATA_API_KEY, accept: 'application/json' },
    signal: AbortSignal.timeout(10000),
  });
  const matchPayload = await readJson(matchResponse);
  if (!matchResponse.ok) return { status: matchResponse.status === 403 ? 'unsupported_plan' : 'provider_error', message: `Data pertandingan tidak tersedia (HTTP ${matchResponse.status}).` };
  const match = matchPayload?.match || matchPayload;
  if (match.status !== 'FINISHED') return { status: 'unavailable_not_provided', message: 'Statistik hanya tersedia untuk pertandingan yang sudah selesai.' };
  if (!env.API_FOOTBALL_API_KEY && !env.SPORTMONKS_API_KEY) {
    return { status: 'provider_error', message: 'Provider statistik belum dikonfigurasi pada Worker.' };
  }

  let primary;
  try { primary = await fetchApiFootballStats(match, env, fetchImpl); } catch (_) { primary = { failure: 'provider_error' }; }
  if (primary && !primary.failure) return { status: 'available', message: 'Statistik pertandingan berhasil dimuat.', ...primary };

  let secondary;
  try { secondary = await fetchSportMonksStats(match, env, fetchImpl); } catch (_) { secondary = { failure: 'provider_error' }; }
  if (secondary && !secondary.failure) return { status: 'available', message: 'Statistik pertandingan berhasil dimuat.', ...secondary };
  const failures = [primary?.failure, secondary?.failure].filter(Boolean);
  const status = failures.includes('unsupported_plan') ? 'unsupported_plan'
    : failures.includes('fixture_not_found') ? 'fixture_not_found'
      : failures.length ? failures[failures.length - 1] : 'unavailable_not_provided';
  const messages = {
    unsupported_plan: 'Paket provider statistik tidak mencakup musim atau kompetisi pertandingan ini.',
    fixture_not_found: 'Kedua provider statistik tidak menemukan fixture yang cocok.',
    provider_error: 'Provider statistik sementara tidak dapat dijangkau.',
    unavailable_not_provided: 'Provider belum menyediakan statistik untuk pertandingan ini.',
  };
  return { status, message: messages[status] || messages.provider_error };
}

function allowedOrigin(request, env) {
  const origin = request.headers.get('origin');
  const allowed = String(env.ALLOWED_ORIGINS || '').split(',').map(value => value.trim()).filter(Boolean);
  return origin && allowed.includes(origin) ? origin : null;
}

function createWorker({ fetchImpl = fetch, verifyToken = verifyFirebaseIdToken, maxRequestsPerMinute = 30, now = Date.now } = {}) {
  const requestBuckets = new Map();
  return {
    async fetch(request, env, ctx) {
      const origin = allowedOrigin(request, env);
      if (request.headers.has('origin') && !origin) return json({ status: 'forbidden', message: 'Origin tidak diizinkan.' }, 403);
      const cors = origin ? {
        'access-control-allow-origin': origin,
        'access-control-allow-methods': 'GET, OPTIONS',
        'access-control-allow-headers': 'Authorization, Content-Type',
        'vary': 'Origin',
      } : {};
      if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
      if (request.method !== 'GET') return json({ status: 'method_not_allowed', message: 'Metode tidak didukung.' }, 405, cors);
      const url = new URL(request.url);
      const match = url.pathname.match(/^\/stats\/matches\/(\d+)$/);
      const footballDataPath = url.pathname.match(/^\/football-data\/v4\/(.+)$/);
      const proxyRequest = footballDataPath && normalizeFootballDataRequest(footballDataPath[1], url.searchParams);
      if (!match && !proxyRequest) return json({ status: 'not_found', message: 'Endpoint tidak ditemukan atau parameter tidak diizinkan.' }, 404, cors);
      const auth = request.headers.get('authorization') || '';
      const token = auth.startsWith('Bearer ') ? auth.slice(7) : '';
      if (!await verifyToken(token, env.FIREBASE_PROJECT_ID, fetchImpl)) return json({ status: 'unauthenticated', message: 'Sesi TOUCHLINE tidak valid. Silakan masuk kembali.' }, 401, cors);
      const ip = request.headers.get('cf-connecting-ip') || 'unknown-client-ip';
      const current = now();
      const recent = (requestBuckets.get(ip) || []).filter(timestamp => current - timestamp < 60000);
      if (recent.length >= maxRequestsPerMinute) return json({ status: 'rate_limited', message: 'Batas permintaan statistik tercapai. Coba lagi sebentar.' }, 429, { ...cors, 'retry-after': '60' });
      recent.push(current);
      requestBuckets.set(ip, recent);
      if (requestBuckets.size > 10000) {
        for (const [key, times] of requestBuckets) if (!times.some(timestamp => current - timestamp < 60000)) requestBuckets.delete(key);
      }
      try {
        if (proxyRequest) {
          if (!env.FOOTBALL_DATA_API_KEY) return json({ message: 'Football-Data.org belum dikonfigurasi pada Worker.' }, 503, cors);
          const target = `https://api.football-data.org/v4/${proxyRequest.path}${proxyRequest.query ? `?${proxyRequest.query}` : ''}`;
          const upstream = await fetchImpl(target, {
            headers: { 'X-Auth-Token': env.FOOTBALL_DATA_API_KEY, accept: 'application/json' },
            signal: AbortSignal.timeout(10000),
          });
          const body = await upstream.text();
          return new Response(body, {
            status: upstream.status,
            headers: {
              ...cors, 'content-type': upstream.headers.get('content-type') || 'application/json; charset=utf-8',
              'cache-control': upstream.headers.get('cache-control') || 'private, max-age=120',
              'x-requests-available-minute': upstream.headers.get('x-requests-available-minute') || '',
              'x-requestcounter-reset': upstream.headers.get('x-requestcounter-reset') || '',
              'x-content-type-options': 'nosniff',
            },
          });
        }
        const cacheKey = new Request(`${url.origin}/__stats_cache/${match[1]}`);
        if (globalThis.caches?.default) {
          const cached = await globalThis.caches.default.match(cacheKey);
          if (cached) return new Response(cached.body, {
            status: cached.status,
            headers: { ...Object.fromEntries(cached.headers), ...cors, 'cache-control': 'private, no-store' },
          });
        }
        const result = await getStatistics(match[1], env, fetchImpl);
        const cacheSeconds = result.status === 'available' ? 21600 : 900;
        const responseData = { ...result, updatedAt: result.status === 'available' ? new Date().toISOString() : null };
        const cacheResponse = json(responseData, 200, {
          ...cors, 'cache-control': `public, max-age=${cacheSeconds}`, 'x-content-type-options': 'nosniff',
        });
        if (!['provider_error', 'invalid_response'].includes(result.status) && globalThis.caches?.default) {
          const cacheWrite = globalThis.caches.default.put(cacheKey, cacheResponse.clone());
          if (ctx?.waitUntil) ctx.waitUntil(cacheWrite);
          else await cacheWrite;
        }
        return json(responseData, 200, {
          ...cors, 'cache-control': 'private, no-store', 'x-content-type-options': 'nosniff',
        });
      } catch (_) {
        return json({ status: 'provider_error', message: 'Statistik pertandingan gagal dimuat dari layanan backend.' }, 200, cors);
      }
    },
  };
}

module.exports = {
  COMPETITION_LEAGUES, normalizeFootballDataRequest, parseApiFootball, parseSportMonks, verifyFirebaseIdToken,
  getStatistics, createWorker,
};

module.exports.default = createWorker();
