'use strict';

const SUPPORTED_COMPETITIONS = new Set([
  'WC', 'CL', 'BL1', 'DED', 'BSA', 'PD', 'FL1', 'ELC', 'PPL', 'EC', 'SA', 'PL',
]);
const ALLOWED_QUERY_KEYS = new Set([
  'dateFrom', 'dateTo', 'season', 'competitions', 'status', 'limit', 'date',
]);

function normalizeFootballDataRequest(path, query) {
  if (typeof path !== 'string' || path.length > 120 || path.includes('..') || path.includes('://')) {
    return null;
  }
  const normalizedPath = path.replace(/^\/+|\/+$/g, '');
  const knownPath = normalizedPath === 'competitions' || normalizedPath === 'matches' ||
    /^matches\/\d+(?:\/head2head)?$/.test(normalizedPath) ||
    /^teams\/\d+(?:\/matches)?$/.test(normalizedPath) ||
    /^persons\/\d+$/.test(normalizedPath) ||
    /^competitions\/[A-Z0-9]{2,5}(?:\/(?:matches|standings|teams|scorers))?$/.test(normalizedPath);
  if (!knownPath) return null;
  const competitionPath = normalizedPath.match(/^competitions\/([A-Z0-9]{2,5})/);
  if (competitionPath && !SUPPORTED_COMPETITIONS.has(competitionPath[1])) return null;
  if (query == null) query = {};
  if (typeof query !== 'object' || Array.isArray(query)) return null;
  const params = new URLSearchParams();
  for (const [key, value] of Object.entries(query)) {
    if (!ALLOWED_QUERY_KEYS.has(key) || typeof value !== 'string' || value.length > 120 || /[\r\n]/.test(value)) return null;
    if (key === 'competitions' && value.split(',').some(code => !SUPPORTED_COMPETITIONS.has(code))) return null;
    if (key === 'season' && !/^\d{4}$/.test(value)) return null;
    if (key === 'limit' && (!/^\d{1,3}$/.test(value) || Number(value) > 100)) return null;
    params.set(key, value);
  }
  return { path: normalizedPath, query: params.toString() };
}

module.exports = { normalizeFootballDataRequest };
