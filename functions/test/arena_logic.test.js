'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { matchPredictionPoints, quizPoints, levelForXp, rewardPurchasesEnabled } = require('../arena_logic');

test('score prediction awards exact, outcome, and miss results', () => {
  assert.deepEqual(matchPredictionPoints(2, 1, 2, 1), {
    points: 100, xp: 50, outcome: 'EXACT',
  });
  assert.deepEqual(matchPredictionPoints(3, 1, 2, 0), {
    points: 30, xp: 20, outcome: 'OUTCOME',
  });
  assert.deepEqual(matchPredictionPoints(0, 2, 2, 0), {
    points: 0, xp: 5, outcome: 'MISS',
  });
});

test('draw predictions are evaluated as a distinct outcome', () => {
  assert.equal(matchPredictionPoints(1, 1, 0, 0).outcome, 'OUTCOME');
  assert.equal(matchPredictionPoints(2, 2, 0, 0).outcome, 'OUTCOME');
});

test('quiz awards only correct answers and rank derives from XP', () => {
  assert.deepEqual(quizPoints(true), { points: 20, xp: 30 });
  assert.deepEqual(quizPoints(false), { points: 0, xp: 5 });
  assert.deepEqual(levelForXp(0), { level: 1, rank: 'Rookie', nextLevelXp: 100 });
  assert.equal(levelForXp(2500).rank, 'Semi-pro');
});

test('reward exchanges stay disabled until the Arena backend is verified', () => {
  assert.equal(rewardPurchasesEnabled(), false);
});
