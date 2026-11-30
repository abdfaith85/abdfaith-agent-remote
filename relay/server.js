/**
 * Abdfaith Agent Remote — Relay (v0.1)
 *
 * A tiny, dependency-free Node.js relay (only built-in modules).
 * It sits on your dev machine, on your LAN, and exposes:
 *
 *   - HTTP JSON API on :8787 (default):
 *       GET  /api/health
 *       GET  /api/agents
 *       GET  /api/diffs            GET  /api/diffs/:id
 *       POST /api/diffs/:id/approve
 *       POST /api/diffs/:id/reject   { "reason": "..." }
 *       GET  /api/logs?agent=<id>&limit=200
 *       POST /api/agents/:id/stop
 *       GET  /api/events           (Server-Sent Events)
 *   - UDP discovery on :41234:
 *       probe  "ABDF-AGENT-DISCOVER"
 *       reply  {"type":"ABDF-AGENT-RELAY","name":...,"httpPort":...,"host":...}
 *
 * No telemetry. No analytics. No outbound requests. State lives in
 * memory in v0.1 (demo data below); real OpenCode/Codex integration
 * replaces the demo store — see ARCHITECTURE.md §4.
 *
 * Usage:
 *   cp config.example.json config.json   # edit port / token / paths
 *   node server.js
 */

'use strict';

const http = require('http');
const dgram = require('dgram');
const fs = require('fs');
const os = require('os');
const path = require('path');

// First non-internal IPv4 address (e.g. 192.168.1.10) so the phone
// knows which host to reach us on. Falls back to 127.0.0.1.
function lanAddress() {
  for (const addrs of Object.values(os.networkInterfaces())) {
    for (const a of addrs || []) {
      if (a.family === 'IPv4' && !a.internal) return a.address;
    }
  }
  return '127.0.0.1';
}

// ─── Config ────────────────────────────────────────────────────────────────

const DEFAULT_CONFIG = {
  relay: { name: 'my-dev-machine', host: '0.0.0.0', httpPort: 8787, discoveryPort: 41234, version: '0.1.0' },
  auth: { token: '', requireTokenForReads: false },
  agents: { watchedPaths: [], logFile: '', pollIntervalMs: 5000 },
  limits: { maxLogLines: 500, maxDiffs: 100 },
};

function loadConfig() {
  const file = path.join(__dirname, 'config.json');
  try {
    const raw = JSON.parse(fs.readFileSync(file, 'utf8'));
    return {
      relay: { ...DEFAULT_CONFIG.relay, ...(raw.relay || {}) },
      auth: { ...DEFAULT_CONFIG.auth, ...(raw.auth || {}) },
      agents: { ...DEFAULT_CONFIG.agents, ...(raw.agents || {}) },
      limits: { ...DEFAULT_CONFIG.limits, ...(raw.limits || {}) },
    };
  } catch {
    console.log('[relay] no config.json found — using defaults (copy config.example.json to config.json)');
    return DEFAULT_CONFIG;
  }
}

const config = loadConfig();
const { httpPort, discoveryPort, host, name, version } = config.relay;

// ─── Demo data (in-memory store; replaced by real agent integration) ───────

const now = () => new Date().toISOString();

const agents = [
  {
    id: 'agent-1',
    name: 'opencode — my-app',
    kind: 'opencode',
    project: 'my-app',
    status: 'running',
    currentTask: 'إضافة صفحة الإعدادات',
    startedAt: now(),
  },
  {
    id: 'agent-2',
    name: 'codex — api-server',
    kind: 'codex',
    project: 'api-server',
    status: 'idle',
    currentTask: null,
    startedAt: now(),
  },
];

const diffs = [
  {
    id: 'diff-001',
    agentId: 'agent-1',
    title: 'إضافة شاشة الإعدادات',
    summary: 'شاشة جديدة لحفظ إعدادات التطبيق محلياً، مع ربطها بالقائمة الرئيسية.',
    status: 'pending',
    createdAt: now(),
    rejectReason: null,
    files: [
      { path: 'lib/screens/settings_screen.dart', additions: 120, deletions: 4 },
      { path: 'lib/main.dart', additions: 8, deletions: 2 },
    ],
  },
  {
    id: 'diff-002',
    agentId: 'agent-2',
    title: 'إصلاح معالجة الأخطاء في /login',
    summary: 'إرجاع رسالة خطأ واضحة بدلاً من 500 عند غياب البريد الإلكتروني.',
    status: 'pending',
    createdAt: now(),
    rejectReason: null,
    files: [
      { path: 'src/routes/login.js', additions: 14, deletions: 6 },
    ],
  },
];

const logs = [
  { time: now(), agentId: 'agent-1', level: 'info', message: 'opencode: starting task "إضافة صفحة الإعدادات"' },
  { time: now(), agentId: 'agent-1', level: 'info', message: 'opencode: wrote lib/screens/settings_screen.dart (+120 lines)' },
  { time: now(), agentId: 'agent-2', level: 'warn', message: 'codex: /login returned 500 once, retrying with validation' },
];

// SSE subscribers.
const sseClients = new Set();

function broadcast(event, data) {
  const payload = `event: ${event}\ndata: ${JSON.stringify(data)}\n\n`;
  for (const res of [...sseClients]) {
    try {
      res.write(payload);
    } catch {
      sseClients.delete(res);
    }
  }
}

function pushLog(agentId, level, message) {
  const line = { time: now(), agentId, level, message };
  logs.push(line);
  if (logs.length > config.limits.maxLogLines) {
    logs.splice(0, logs.length - config.limits.maxLogLines);
  }
  broadcast('log_line', line);
  return line;
}

// ─── Auth ──────────────────────────────────────────────────────────────────

function isAuthorized(req, { forWrite }) {
  const token = config.auth.token;
  if (!token) return true; // Auth disabled — LAN only, not recommended.
  if (forWrite) {
    return req.headers.authorization === `Bearer ${token}`;
  }
  if (config.auth.requireTokenForReads) {
    return req.headers.authorization === `Bearer ${token}`;
  }
  return true;
}

// ─── HTTP helpers ──────────────────────────────────────────────────────────

function sendJson(res, status, obj) {
  const body = JSON.stringify(obj);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
  });
  res.end(body);
}

function readBody(req) {
  return new Promise((resolve) => {
    let data = '';
    req.on('data', (chunk) => {
      data += chunk;
      if (data.length > 64 * 1024) req.destroy(); // sanity cap
    });
    req.on('end', () => {
      if (!data) return resolve({});
      try {
        resolve(JSON.parse(data));
      } catch {
        resolve({});
      }
    });
  });
}

// ─── HTTP server ───────────────────────────────────────────────────────────

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  const pathname = url.pathname;
  const method = req.method;

  // CORS for local dev only (the phone app on the same LAN).
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  if (method === 'OPTIONS') {
    res.writeHead(204);
    return res.end();
  }

  // SSE event stream.
  if (method === 'GET' && pathname === '/api/events') {
    if (!isAuthorized(req, { forWrite: false })) {
      return sendJson(res, 401, { ok: false, error: 'unauthorized' });
    }
    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
    });
    res.write(': connected\n\n');
    sseClients.add(res);
    req.on('close', () => sseClients.delete(res));
    return;
  }

  if (method === 'GET' && pathname === '/api/health') {
    return sendJson(res, 200, {
      ok: true,
      name,
      version,
      time: now(),
      agents: agents.length,
      pendingDiffs: diffs.filter((d) => d.status === 'pending').length,
    });
  }

  if (method === 'GET' && pathname === '/api/agents') {
    return sendJson(res, 200, { ok: true, agents });
  }

  if (method === 'GET' && pathname === '/api/diffs') {
    const sorted = [...diffs].sort((a, b) => {
      const rank = (d) => (d.status === 'pending' ? 0 : 1);
      return rank(a) - rank(b) || b.createdAt.localeCompare(a.createdAt);
    });
    return sendJson(res, 200, { ok: true, diffs: sorted });
  }

  const diffMatch = pathname.match(/^\/api\/diffs\/([^/]+)$/);
  if (method === 'GET' && diffMatch) {
    const diff = diffs.find((d) => d.id === diffMatch[1]);
    if (!diff) return sendJson(res, 404, { ok: false, error: 'diff not found' });
    return sendJson(res, 200, { ok: true, diff });
  }

  const approveMatch = pathname.match(/^\/api\/diffs\/([^/]+)\/approve$/);
  if (method === 'POST' && approveMatch) {
    if (!isAuthorized(req, { forWrite: true })) {
      return sendJson(res, 401, { ok: false, error: 'unauthorized' });
    }
    const diff = diffs.find((d) => d.id === approveMatch[1]);
    if (!diff) return sendJson(res, 404, { ok: false, error: 'diff not found' });
    if (diff.status !== 'pending') {
      return sendJson(res, 409, { ok: false, error: `diff already ${diff.status}` });
    }
    // v0.1: mark approved/applied in memory.
    // Real integration: write the files / signal the agent here, and only
    // then mark it applied. Never apply without this explicit endpoint.
    diff.status = 'applied';
    pushLog(diff.agentId, 'info', `diff ${diff.id} approved and applied from phone`);
    broadcast('diff_applied', { id: diff.id, agentId: diff.agentId });
    return sendJson(res, 200, { ok: true, diff });
  }

  const rejectMatch = pathname.match(/^\/api\/diffs\/([^/]+)\/reject$/);
  if (method === 'POST' && rejectMatch) {
    if (!isAuthorized(req, { forWrite: true })) {
      return sendJson(res, 401, { ok: false, error: 'unauthorized' });
    }
    const diff = diffs.find((d) => d.id === rejectMatch[1]);
    if (!diff) return sendJson(res, 404, { ok: false, error: 'diff not found' });
    if (diff.status !== 'pending') {
      return sendJson(res, 409, { ok: false, error: `diff already ${diff.status}` });
    }
    const body = await readBody(req);
    diff.status = 'rejected';
    diff.rejectReason = typeof body.reason === 'string' ? body.reason : null;
    pushLog(diff.agentId, 'info', `diff ${diff.id} rejected from phone`);
    broadcast('diff_rejected', { id: diff.id, agentId: diff.agentId });
    return sendJson(res, 200, { ok: true, diff });
  }

  if (method === 'GET' && pathname === '/api/logs') {
    const agentFilter = url.searchParams.get('agent');
    const limit = Math.min(
      parseInt(url.searchParams.get('limit') || '200', 10) || 200,
      config.limits.maxLogLines,
    );
    let lines = logs;
    if (agentFilter) lines = lines.filter((l) => l.agentId === agentFilter);
    return sendJson(res, 200, { ok: true, logs: lines.slice(-limit) });
  }

  const stopMatch = pathname.match(/^\/api\/agents\/([^/]+)\/stop$/);
  if (method === 'POST' && stopMatch) {
    if (!isAuthorized(req, { forWrite: true })) {
      return sendJson(res, 401, { ok: false, error: 'unauthorized' });
    }
    const agent = agents.find((a) => a.id === stopMatch[1]);
    if (!agent) return sendJson(res, 404, { ok: false, error: 'agent not found' });
    agent.status = 'stopped';
    agent.currentTask = null;
    pushLog(agent.id, 'info', `agent ${agent.id} stopped from phone`);
    broadcast('agent_finished', { id: agent.id, name: agent.name });
    return sendJson(res, 200, { ok: true, agent });
  }

  return sendJson(res, 404, { ok: false, error: 'not found' });
});

// ─── UDP discovery ─────────────────────────────────────────────────────────

const udp = dgram.createSocket('udp4');

udp.on('message', (msg, rinfo) => {
  const text = msg.toString('utf8').trim();
  if (text !== 'ABDF-AGENT-DISCOVER') return;
  const payload = JSON.stringify({
    type: 'ABDF-AGENT-RELAY',
    name,
    version,
    httpPort,
    host: lanAddress(),
  });
  udp.send(payload, rinfo.port, rinfo.address, (err) => {
    if (err) console.error('[relay] discovery reply failed:', err.message);
  });
});

udp.on('error', (err) => {
  console.error('[relay] discovery socket error:', err.message);
});

// ─── Start ─────────────────────────────────────────────────────────────────

server.listen(httpPort, host, () => {
  console.log(`[relay] ${name} v${version} listening on http://${host}:${httpPort}`);
  console.log(`[relay] API: GET /api/health, /api/agents, /api/diffs, /api/logs, /api/events (SSE)`);
  if (config.agents.watchedPaths.length > 0) {
    for (const p of config.agents.watchedPaths) {
      console.log(`[relay] watching: ${p}`);
    }
  }
  if (config.auth.token) {
    console.log('[relay] auth: Bearer token required for POST requests');
  } else {
    console.log('[relay] auth: DISABLED — set auth.token in config.json (LAN only)');
  }
});

udp.bind(discoveryPort, () => {
  udp.setBroadcast(true);
  console.log(`[relay] discovery broadcast listening on UDP ${discoveryPort}`);
});
