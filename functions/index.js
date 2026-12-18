'use strict';

const { randomInt, randomUUID } = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { FieldValue, Timestamp, getFirestore } = require('firebase-admin/firestore');
const { defineSecret } = require('firebase-functions/params');
const { HttpsError, onCall: firebaseOnCall } = require('firebase-functions/v2/https');
const { setGlobalOptions } = require('firebase-functions/v2');
const logger = require('firebase-functions/logger');
const { matchPredictionPoints, quizPoints, levelForXp, tierForCheckInStreak, rewardPurchasesEnabled } = require('./arena_logic');
const {
  pruneRequestTimes,
} = require('./match_statistics');
const { normalizeFootballDataRequest } = require('./football_data_proxy');

initializeApp();
// Keep Arena compute bounded until real traffic and monthly costs are known.
setGlobalOptions({ region: 'asia-southeast2', maxInstances: 2 });

const footballDataToken = defineSecret('FOOTBALL_DATA_API_KEY');
const db = getFirestore();

function onCall(optionsOrHandler, maybeHandler) {
  const options = typeof optionsOrHandler === 'function' ? {} : optionsOrHandler;
  const handler = typeof optionsOrHandler === 'function' ? optionsOrHandler : maybeHandler;
  return firebaseOnCall(options, async request => {
    try {
      return await handler(request);
    } catch (error) {
      const url = request.rawRequest?.url || '';
      const functionName = url.split('/').filter(Boolean).pop() || 'callable';
      logger.error('Firebase callable failed', {
        functionName,
        operation: 'request',
        category: error instanceof HttpsError ? error.code : 'internal',
        correlationId: request.rawRequest?.get?.('x-cloud-trace-context') || 'unavailable',
        errorName: error?.name || 'Error',
      });
      throw error;
    }
  });
}

const frames = [
  { id: 'frame:touchline', type: 'frame', name: 'Touchline Classic', cost: 100, color: '#48CFA0' },
  { id: 'frame:midnight', type: 'frame', name: 'Midnight Edge', cost: 180, color: '#79A8FF' },
  { id: 'frame:champion', type: 'frame', name: 'Champion Gold', cost: 300, color: '#E4B94F' },
];

const supportedCompetitions = new Set([
  'WC', 'CL', 'BL1', 'DED', 'BSA', 'PD', 'FL1', 'ELC', 'PPL', 'EC', 'SA', 'PL',
]);

function requireUid(request) {
  if (!request.auth?.uid) throw new HttpsError('unauthenticated', 'Masuk atau lanjut sebagai tamu untuk memakai TOUCHLINE Arena.');
  return request.auth.uid;
}

function profileRef(uid) { return db.collection('arenaProfiles').doc(uid); }
function leaderboardRef(uid) { return db.collection('arenaLeaderboard').doc(uid); }
function predictionRef(uid, matchId) { return profileRef(uid).collection('predictions').doc(String(matchId)); }
function historyRef(uid, eventId) { return profileRef(uid).collection('history').doc(eventId); }
function jakartaDayKey(date = new Date()) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Jakarta', year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(date);
  const values = Object.fromEntries(parts.map(part => [part.type, part.value]));
  return `${values.year}-${values.month}-${values.day}`;
}
function userError(error, fallback) {
  if (error instanceof HttpsError) throw error;
  throw new HttpsError('unavailable', fallback);
}

async function fetchFootballData(path) {
  const token = footballDataToken.value();
  if (!token) throw new HttpsError('failed-precondition', 'Football-Data.org belum dikonfigurasi pada backend Arena.');
  const response = await fetch(`https://api.football-data.org/v4/${path}`, {
    headers: { 'X-Auth-Token': token, Accept: 'application/json' },
    signal: AbortSignal.timeout(12000),
  });
  if (!response.ok) {
    const code = response.status;
    throw new HttpsError(
      code === 429 ? 'resource-exhausted' : code === 401 || code === 403 ? 'permission-denied' : 'unavailable',
      code === 403 ? 'Paket Football-Data.org tidak mengizinkan data ini.' : `Football-Data.org merespons HTTP ${code}.`,
    );
  }
  return response.json();
}

async function acquireGlobalProviderSlot(documentId, maxRequests, windowMs, message) {
  const now = Date.now();
  const ref = db.collection('providerProxyRateLimits').doc(documentId);
  return db.runTransaction(async transaction => {
    const snapshot = await transaction.get(ref);
    const active = pruneRequestTimes(snapshot.data()?.requestTimes, now, windowMs);
    if (active.length >= maxRequests) throw new HttpsError('resource-exhausted', message);
    active.push(now);
    transaction.set(ref, { requestTimes: active, updatedAt: Timestamp.now() });
  });
}

exports.footballDataProxy = onCall({ secrets: [footballDataToken] }, async request => {
  requireUid(request);
  const normalized = normalizeFootballDataRequest(request.data?.path, request.data?.query);
  if (!normalized) throw new HttpsError('invalid-argument', 'Endpoint atau parameter data tidak diizinkan.');
  await acquireGlobalProviderSlot(
    'football_data_global', 9, 60000,
    'Batas permintaan Football-Data.org tercapai. Coba lagi sebentar.',
  );
  const token = footballDataToken.value();
  if (!token) throw new HttpsError('failed-precondition', 'Secret provider belum dikonfigurasi di backend.');
  const url = `https://api.football-data.org/v4/${normalized.path}${normalized.query ? `?${normalized.query}` : ''}`;
  try {
    const response = await fetch(url, {
      method: 'GET',
      headers: { 'X-Auth-Token': token, Accept: 'application/json' },
      signal: AbortSignal.timeout(12000),
    });
    const body = await response.text();
    if (Buffer.byteLength(body, 'utf8') > 900000) {
      throw new HttpsError('resource-exhausted', 'Respons provider terlalu besar untuk callable.');
    }
    return {
      statusCode: response.status,
      body,
      headers: {
        'X-Requests-Available-Minute': response.headers.get('X-Requests-Available-Minute') || '',
        'X-RequestCounter-Reset': response.headers.get('X-RequestCounter-Reset') || '',
      },
    };
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    logger.error('footballDataProxy request failed', {
      functionName: 'footballDataProxy', operation: 'provider-get',
      category: error?.name === 'TimeoutError' ? 'timeout' : 'network',
      uid: request.auth.uid, path: normalized.path,
    });
    throw new HttpsError('unavailable', 'Football-Data.org tidak dapat dijangkau oleh backend.');
  }
});

async function getMatch(matchId) {
  const ref = db.collection('arenaProviderCache').doc(`match_${matchId}`);
  const cached = await ref.get();
  const value = cached.data();
  if (value?.data && Date.now() - value.cachedAt.toMillis() < 60000) return value.data;
  const response = await fetchFootballData(`matches/${matchId}`);
  const match = response.match || response;
  await ref.set({ data: match, cachedAt: Timestamp.now() });
  return match;
}

function safeProfile(data, uid) {
  const xp = Number(data.xp || 0);
  const rank = levelForXp(xp);
  return {
    nickname: data.nickname || `Pemain ${uid.slice(0, 5)}`,
    xp,
    points: Number(data.points || 0),
    gamesPlayed: Number(data.gamesPlayed || 0),
    level: rank.level,
    rank: rank.rank,
    nextLevelXp: rank.nextLevelXp,
    checkInStreak: Number(data.checkInStreak || 0),
    checkInCount: Number(data.checkInCount || 0),
    tier: data.tier || tierForCheckInStreak(Number(data.checkInStreak || 0)),
    lastCheckInDate: data.lastCheckInDate || null,
    achievements: Array.isArray(data.achievements) ? data.achievements : [],
    inventory: Array.isArray(data.inventory) ? data.inventory : [],
    equippedFrameId: data.equippedFrameId || null,
    showcaseItemIds: Array.isArray(data.showcaseItemIds) ? data.showcaseItemIds : [],
  };
}

async function award(uid, eventId, { points, xp, type, outcome, detail }) {
  const user = profileRef(uid);
  const board = leaderboardRef(uid);
  const history = historyRef(uid, eventId);
  return db.runTransaction(async transaction => {
    const [profileSnapshot, historySnapshot] = await Promise.all([
      transaction.get(user), transaction.get(history),
    ]);
    const current = safeProfile(profileSnapshot.data() || {}, uid);
    if (historySnapshot.exists) return { profile: current, duplicate: true };
    const nextXp = current.xp + xp;
    const next = {
      ...current,
      xp: nextXp,
      points: Math.max(0, current.points + points),
      gamesPlayed: current.gamesPlayed + 1,
      ...levelForXp(nextXp),
      achievements: [...new Set([
        ...current.achievements,
        'first_game',
        ...(current.gamesPlayed + 1 >= 10 ? ['ten_games'] : []),
        ...(outcome === 'EXACT' ? ['exact_prediction'] : []),
      ])],
    };
    const publicProfile = {
      uid,
      nickname: next.nickname,
      xp: next.xp,
      points: next.points,
      level: next.level,
      rank: next.rank,
      updatedAt: FieldValue.serverTimestamp(),
    };
    transaction.set(user, { ...next, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(board, publicProfile, { merge: true });
    transaction.set(history, {
      type, points, xp, outcome: outcome || null, detail: detail || {},
      createdAt: FieldValue.serverTimestamp(),
    });
    return { profile: next, duplicate: false };
  });
}

exports.ensureArenaProfile = onCall(async request => {
  const uid = requireUid(request);
  const ref = profileRef(uid);
  const snapshot = await ref.get();
  if (!snapshot.exists) {
    const initial = safeProfile({}, uid);
    await ref.set({ ...initial, createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp() });
    await leaderboardRef(uid).set({ uid, nickname: initial.nickname, xp: 0, points: 0, level: 1, rank: 'Rookie', updatedAt: FieldValue.serverTimestamp() });
  }
  return safeProfile((await ref.get()).data() || {}, uid);
});

exports.checkInArena = onCall(async request => {
  const uid = requireUid(request);
  const today = jakartaDayKey();
  const previousDay = jakartaDayKey(new Date(Date.now() - 24 * 60 * 60 * 1000));
  const profile = profileRef(uid);
  const board = leaderboardRef(uid);
  const historyId = `checkin_${today}`;
  const history = historyRef(uid, historyId);
  const result = await db.runTransaction(async transaction => {
    const [profileSnapshot, historySnapshot] = await Promise.all([
      transaction.get(profile), transaction.get(history),
    ]);
    const current = safeProfile(profileSnapshot.data() || {}, uid);
    if (current.lastCheckInDate === today || historySnapshot.exists) {
      return { duplicate: true, streak: current.checkInStreak, tier: current.tier, points: current.points };
    }
    const streak = current.lastCheckInDate === previousDay
      ? current.checkInStreak + 1
      : 1;
    const points = 10 + (streak % 7 === 0 ? 25 : 0);
    const xp = 10;
    const nextXp = current.xp + xp;
    const tier = tierForCheckInStreak(streak);
    const next = {
      ...current,
      xp: nextXp,
      points: current.points + points,
      checkInStreak: streak,
      checkInCount: current.checkInCount + 1,
      lastCheckInDate: today,
      tier,
      ...levelForXp(nextXp),
    };
    transaction.set(profile, { ...next, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(board, {
      uid, nickname: next.nickname, xp: next.xp, points: next.points,
      level: next.level, rank: next.rank, tier, updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    transaction.create(history, {
      type: 'CHECK_IN', points, xp, outcome: streak % 7 === 0 ? 'WEEK_STREAK' : 'DAILY',
      detail: { day: today, streak, tier }, createdAt: FieldValue.serverTimestamp(),
    });
    return { duplicate: false, streak, tier, points, xp, bonus: streak % 7 === 0 };
  });
  return result;
});

exports.syncFavoriteTeams = onCall(async request => {
  const uid = requireUid(request);
  const teamIds = request.data?.teamIds;
  if (!Array.isArray(teamIds) || teamIds.length > 20 ||
      teamIds.some(id => !Number.isInteger(id) || id <= 0)) {
    throw new HttpsError('invalid-argument', 'Daftar klub favorit tidak valid.');
  }
  const normalized = [...new Set(teamIds)];
  await profileRef(uid).set({ favoriteTeamIds: normalized, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  return { synced: normalized.length };
});

exports.submitPrediction = onCall({ secrets: [footballDataToken] }, async request => {
  const uid = requireUid(request);
  const matchId = Number(request.data?.matchId);
  const homeGuess = Number(request.data?.homeGoals);
  const awayGuess = Number(request.data?.awayGoals);
  if (!Number.isInteger(matchId) || matchId <= 0 || ![homeGuess, awayGuess].every(v => Number.isInteger(v) && v >= 0 && v <= 20)) {
    throw new HttpsError('invalid-argument', 'Pilihan skor tidak valid.');
  }
  let match;
  try { match = await getMatch(matchId); } catch (error) { userError(error, 'Hasil pertandingan belum dapat diverifikasi.'); }
  const ref = predictionRef(uid, matchId);
  const existing = await ref.get();
  if (!existing.exists) {
    const kickoff = Date.parse(match.utcDate || '');
    if (!['SCHEDULED', 'TIMED'].includes(match.status) || !Number.isFinite(kickoff) || kickoff <= Date.now()) {
      throw new HttpsError('failed-precondition', 'Prediksi hanya dapat disimpan sebelum kick-off.');
    }
    await ref.create({
      matchId, homeGoals: homeGuess, awayGoals: awayGuess,
      home: match.homeTeam?.name || 'Tuan rumah',
      away: match.awayTeam?.name || 'Tim tamu',
      competition: match.competition?.name || '',
      kickoff: Timestamp.fromMillis(kickoff), status: 'PENDING',
      createdAt: FieldValue.serverTimestamp(),
    });
    return { status: 'PENDING', message: 'Prediksi tersimpan. Hasil akan divalidasi setelah pertandingan selesai.' };
  }
  const prediction = existing.data();
  if (prediction.homeGoals !== homeGuess || prediction.awayGoals !== awayGuess) {
    throw new HttpsError('already-exists', 'Prediksi untuk pertandingan ini sudah dikunci.');
  }
  if (prediction.status === 'SETTLED') return { status: 'SETTLED', duplicate: true };
  if (match.status !== 'FINISHED' || !Number.isInteger(match.score?.fullTime?.home) || !Number.isInteger(match.score?.fullTime?.away)) {
    throw new HttpsError('failed-precondition', 'Pertandingan belum selesai menurut data API.');
  }
  const actualHome = match.score.fullTime.home;
  const actualAway = match.score.fullTime.away;
  const result = matchPredictionPoints(homeGuess, awayGuess, actualHome, actualAway);
  const settled = await award(uid, `prediction_${matchId}`, {
    ...result,
    type: 'PREDICTION',
    detail: {
      matchId,
      fixture: `${match.homeTeam?.name || 'Tuan rumah'} ${actualHome}–${actualAway} ${match.awayTeam?.name || 'Tim tamu'}`,
      prediction: `${homeGuess}–${awayGuess}`,
    },
  });
  await ref.update({ status: 'SETTLED', actualHome, actualAway, outcome: result.outcome, settledAt: FieldValue.serverTimestamp() });
  return { status: 'SETTLED', ...result, duplicate: settled.duplicate };
});

exports.getArenaQuiz = onCall({ secrets: [footballDataToken] }, async request => {
  const uid = requireUid(request);
  const teamId = Number(request.data?.teamId || 0);
  if (!Number.isInteger(teamId) || teamId <= 0) {
    throw new HttpsError('invalid-argument', 'Pilih klub favorit sebelum memulai kuis.');
  }
  const profile = profileRef(uid);
  const profileSnapshot = await profile.get();
  const favoriteTeamIds = profileSnapshot.data()?.favoriteTeamIds || [];
  if (!favoriteTeamIds.includes(teamId)) {
    throw new HttpsError('permission-denied', 'Klub ini belum tersimpan sebagai klub favorit akun Anda.');
  }
  const data = await fetchFootballData(`teams/${teamId}/matches?status=FINISHED&limit=20`);
  const matches = (data.matches || []).filter(match =>
    match.status === 'FINISHED' && Number.isInteger(match.score?.fullTime?.home) && Number.isInteger(match.score?.fullTime?.away));
  if (!matches.length) {
    throw new HttpsError('failed-precondition', 'Belum ada hasil pertandingan klub ini yang tersedia untuk membuat kuis.');
  }
  const match = matches[0];
  const isHome = match.homeTeam?.id === teamId;
  const teamName = isHome ? match.homeTeam.name : match.awayTeam.name;
  const opponent = isHome ? match.awayTeam.name : match.homeTeam.name;
  const answer = isHome ? match.score.fullTime.home : match.score.fullTime.away;
  const choices = [...new Set([answer, 0, 1, 2, 3, 4, 5])].slice(0, 4);
  while (choices.length < 4) choices.push(choices.length + 6);
  choices.sort(() => randomInt(0, 2) ? 1 : -1);
  const question = {
    id: `club_${teamId}_${match.id}_${randomUUID()}`,
    question: `Berapa gol ${teamName} saat melawan ${opponent}?`,
    options: choices.map(String),
    answer: choices.indexOf(answer),
    correctValue: String(answer),
    detail: { matchId: match.id, team: teamName, opponent, score: `${match.score.fullTime.home}–${match.score.fullTime.away}` },
  };

  const sessionId = randomUUID();
  const session = db.collection('arenaQuizSessions').doc(`${uid}_${sessionId}`);
  const today = jakartaDayKey();
  await db.runTransaction(async transaction => {
    const profileSnapshot = await transaction.get(profile);
    const value = profileSnapshot.data() || {};
    const count = value.quizDay === today ? Number(value.quizCount || 0) : 0;
    if (count >= 20) throw new HttpsError('resource-exhausted', 'Batas 20 kuis per hari tercapai.');
    transaction.set(profile, { quizDay: today, quizCount: count + 1, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.create(session, {
      uid, questionId: question.id, answer: question.answer,
      correctValue: question.correctValue || null,
      detail: question.detail,
      expiresAt: Timestamp.fromMillis(Date.now() + 60 * 60 * 1000),
      submitted: false,
    });
  });
  return { sessionId, question: question.question, options: question.options, category: 'Klub favorit' };
});

exports.submitArenaQuiz = onCall(async request => {
  const uid = requireUid(request);
  const sessionId = String(request.data?.sessionId || '');
  const answer = Number(request.data?.answer);
  if (!/^[a-f0-9-]{36}$/.test(sessionId) || !Number.isInteger(answer)) throw new HttpsError('invalid-argument', 'Jawaban kuis tidak valid.');
  const ref = db.collection('arenaQuizSessions').doc(`${uid}_${sessionId}`);
  const eventId = `quiz_${sessionId}`;
  const profile = profileRef(uid);
  const history = historyRef(uid, eventId);
  const board = leaderboardRef(uid);
  const result = await db.runTransaction(async transaction => {
    const [snapshot, profileSnapshot, historySnapshot] = await Promise.all([
      transaction.get(ref), transaction.get(profile), transaction.get(history),
    ]);
    if (!snapshot.exists) throw new HttpsError('not-found', 'Sesi kuis tidak ditemukan.');
    const data = snapshot.data();
    if (data.submitted) {
      if (historySnapshot.exists) return { duplicate: true, correct: data.correct };
      throw new HttpsError('failed-precondition', 'Sesi kuis sudah dipakai.');
    }
    if (data.expiresAt.toMillis() < Date.now()) throw new HttpsError('failed-precondition', 'Sesi kuis sudah kedaluwarsa.');
    const correct = answer === data.answer;
    const score = quizPoints(correct);
    const current = safeProfile(profileSnapshot.data() || {}, uid);
    const nextXp = current.xp + score.xp;
    const next = {
      ...current,
      ...score,
      xp: nextXp,
      points: current.points + score.points,
      gamesPlayed: current.gamesPlayed + 1,
      ...levelForXp(nextXp),
      achievements: [...new Set([
        ...current.achievements,
        'first_game',
        ...(current.gamesPlayed + 1 >= 10 ? ['ten_games'] : []),
      ])],
    };
    transaction.update(ref, { submitted: true, correct, answeredAt: FieldValue.serverTimestamp() });
    transaction.set(profile, { ...next, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(board, {
      uid,
      nickname: next.nickname,
      xp: next.xp,
      points: next.points,
      level: next.level,
      rank: next.rank,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    transaction.create(history, {
      type: 'QUIZ',
      points: score.points,
      xp: score.xp,
      outcome: correct ? 'CORRECT' : 'INCORRECT',
      detail: data.detail || {},
      createdAt: FieldValue.serverTimestamp(),
    });
    return { ...score, duplicate: false, correct, detail: data.detail || {} };
  });
  return result;
});

async function getScorerCatalog(code) {
  if (!supportedCompetitions.has(code)) throw new HttpsError('invalid-argument', 'Kompetisi tidak didukung.');
  const cacheRef = db.collection('arenaProviderCache').doc(`scorers_${code}`);
  const cache = await cacheRef.get();
  if (cache.exists && Date.now() - cache.get('cachedAt').toMillis() < 24 * 60 * 60 * 1000) return cache.get('items');
  const data = await fetchFootballData(`competitions/${code}/scorers`);
  const items = (data.scorers || []).filter(row => row.player?.id && row.player?.name).slice(0, 12).map(row => ({
    id: `card:${code}:${row.player.id}`,
    type: 'card',
    name: row.player.name,
    team: row.team?.name || 'Klub',
    crest: row.team?.crest || null,
    goals: Number(row.goals || 0),
    assists: Number(row.assists || 0),
    cost: 250,
    competition: data.competition?.name || code,
  }));
  await cacheRef.set({ items, cachedAt: Timestamp.now() });
  return items;
}

exports.getRewardCatalog = onCall({ secrets: [footballDataToken] }, async request => {
  requireUid(request);
  const code = String(request.data?.competitionCode || 'PL');
  try {
    return {
      frames, cards: await getScorerCatalog(code), competitionCode: code,
      backendAvailable: true, purchasesEnabled: rewardPurchasesEnabled(),
      warning: rewardPurchasesEnabled() ? null : 'Penukaran item belum dibuka sampai backend Arena lolos verifikasi produksi.',
    };
  } catch (error) {
    return {
      frames, cards: [], competitionCode: code, backendAvailable: false,
      purchasesEnabled: rewardPurchasesEnabled(),
      warning: error instanceof HttpsError ? error.message : 'Kartu pemain tidak dapat dimuat dari API.',
    };
  }
});

exports.redeemReward = onCall(async request => {
  requireUid(request);
  if (!rewardPurchasesEnabled()) {
    throw new HttpsError(
      'failed-precondition',
      'Penukaran item dinonaktifkan sampai backend Arena berhasil diverifikasi.',
    );
  }
  const uid = request.auth.uid;
  const itemId = String(request.data?.itemId || '');
  let item = frames.find(candidate => candidate.id === itemId);
  if (!item && itemId.startsWith('card:')) {
    const [, code, playerId] = itemId.split(':');
    if (!supportedCompetitions.has(code) || !/^\d+$/.test(playerId || '')) throw new HttpsError('invalid-argument', 'Kartu pemain tidak valid.');
    item = (await getScorerCatalog(code)).find(candidate => candidate.id === itemId);
  }
  if (!item) throw new HttpsError('not-found', 'Item tidak tersedia dari katalog API saat ini.');
  const profile = profileRef(uid);
  const inventory = profile.collection('inventory').doc(item.id.replaceAll('/', '_'));
  const result = await db.runTransaction(async transaction => {
    const [profileSnapshot, inventorySnapshot] = await Promise.all([transaction.get(profile), transaction.get(inventory)]);
    const current = safeProfile(profileSnapshot.data() || {}, uid);
    if (inventorySnapshot.exists) return { points: current.points, duplicate: true };
    if (current.points < item.cost) throw new HttpsError('failed-precondition', 'Poin belum cukup untuk menukar item ini.');
    const next = { ...current, points: current.points - item.cost, inventory: [...current.inventory, item.id] };
    transaction.set(profile, { ...next, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(inventory, { ...item, acquiredAt: FieldValue.serverTimestamp() });
    transaction.set(leaderboardRef(uid), { uid, nickname: current.nickname, xp: current.xp, points: next.points, level: current.level, rank: current.rank, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(historyRef(uid, `redeem_${item.id}`), { type: 'REDEEM', points: -item.cost, xp: 0, detail: { itemId: item.id, name: item.name }, createdAt: FieldValue.serverTimestamp() }, { merge: true });
    return { points: next.points, duplicate: false };
  });
  return { item, points: result.points, duplicate: result.duplicate };
});

exports.updateArenaShowcase = onCall(async request => {
  const uid = requireUid(request);
  const frameId = request.data?.frameId == null ? null : String(request.data.frameId);
  const cards = request.data?.cardIds;
  if (!Array.isArray(cards) || cards.length > 3 || cards.some(id => typeof id !== 'string')) throw new HttpsError('invalid-argument', 'Etalase maksimal memuat tiga kartu.');
  const ref = profileRef(uid);
  const inventoryRefs = [...new Set([...(frameId ? [frameId] : []), ...cards])]
    .map(id => ref.collection('inventory').doc(id.replaceAll('/', '_')));
  await db.runTransaction(async transaction => {
    const owned = inventoryRefs.length ? await transaction.getAll(...inventoryRefs) : [];
    if (owned.some(snapshot => !snapshot.exists)) throw new HttpsError('permission-denied', 'Etalase hanya dapat menggunakan item yang sudah dimiliki.');
    const ownedById = new Map(owned.map(snapshot => [snapshot.id, snapshot.data()]));
    if (frameId && ownedById.get(frameId.replaceAll('/', '_'))?.type !== 'frame') {
      throw new HttpsError('invalid-argument', 'Item yang dipilih bukan frame avatar.');
    }
    for (const id of new Set(cards)) {
      if (ownedById.get(id.replaceAll('/', '_'))?.type !== 'card') {
        throw new HttpsError('invalid-argument', 'Etalase hanya menerima kartu pemain.');
      }
    }
    transaction.set(ref, { equippedFrameId: frameId, showcaseItemIds: [...new Set(cards)], updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });
  return { frameId, cardIds: [...new Set(cards)] };
});
