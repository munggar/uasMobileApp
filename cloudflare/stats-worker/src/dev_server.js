'use strict';

const http = require('node:http');
const path = require('node:path');
const fs = require('node:fs');
const worker = require('./index').default;

const configPath = path.resolve(__dirname, '../../../api_keys.local.json');
const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
const env = {
  FIREBASE_PROJECT_ID: config.TOUCHLINE_FIREBASE_PROJECT_ID || '',
  ALLOWED_ORIGINS: 'http://localhost,http://localhost:80',
  FOOTBALL_DATA_API_KEY: config.FOOTBALL_DATA_API_KEY || '',
  API_FOOTBALL_API_KEY: config.API_FOOTBALL_API_KEY || '',
  SPORTMONKS_API_KEY: config.SPORTMONKS_API_KEY || '',
};

const server = http.createServer(async (incoming, outgoing) => {
  try {
    const headers = new Headers();
    for (const [name, value] of Object.entries(incoming.headers)) {
      if (value != null) headers.set(name, Array.isArray(value) ? value.join(', ') : value);
    }
    if (!headers.has('cf-connecting-ip')) {
      headers.set('cf-connecting-ip', incoming.socket.remoteAddress || 'local-client');
    }
    const request = new Request(`http://127.0.0.1:8787${incoming.url}`, {
      method: incoming.method,
      headers,
    });
    const response = await worker.fetch(request, env);
    outgoing.writeHead(response.status, Object.fromEntries(response.headers));
    outgoing.end(Buffer.from(await response.arrayBuffer()));
  } catch (_) {
    outgoing.writeHead(500, { 'content-type': 'application/json; charset=utf-8' });
    outgoing.end('{"status":"internal_error","message":"Local Worker gagal memproses request."}');
  }
});

server.listen(8787, '127.0.0.1');

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.on(signal, () => server.close(() => process.exit(0)));
}
