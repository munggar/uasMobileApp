'use strict';

// Keep exchanges disabled until production callable behavior has been verified.
const REWARD_PURCHASES_ENABLED = false;

function matchPredictionPoints(homeGuess, awayGuess, homeScore, awayScore) {
  if (homeGuess === homeScore && awayGuess === awayScore) {
    return { points: 100, xp: 50, outcome: 'EXACT' };
  }
  const guess = Math.sign(homeGuess - awayGuess);
  const result = Math.sign(homeScore - awayScore);
  if (guess === result) return { points: 30, xp: 20, outcome: 'OUTCOME' };
  return { points: 0, xp: 5, outcome: 'MISS' };
}

function quizPoints(correct) {
  return correct ? { points: 20, xp: 30 } : { points: 0, xp: 5 };
}

function levelForXp(xp) {
  const level = Math.floor(Math.sqrt(Math.max(0, xp) / 100)) + 1;
  const rank = level >= 20
    ? 'Legenda'
    : level >= 10
      ? 'Profesional'
      : level >= 5
        ? 'Semi-pro'
        : 'Rookie';
  return { level, rank, nextLevelXp: level * level * 100 };
}

function tierForCheckInStreak(streak) {
  if (streak >= 30) return 'Legenda';
  if (streak >= 14) return 'Emas';
  if (streak >= 7) return 'Perak';
  if (streak >= 3) return 'Perunggu';
  return 'Rookie';
}

function rewardPurchasesEnabled() {
  return REWARD_PURCHASES_ENABLED;
}

module.exports = {
  matchPredictionPoints,
  quizPoints,
  levelForXp,
  tierForCheckInStreak,
  REWARD_PURCHASES_ENABLED,
  rewardPurchasesEnabled,
};
