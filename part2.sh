# Router AI Control Center - الجزء 2 من 3 (السيرفر + الاختبارات). الصق في نفس Termux بعد الجزء 1.
cd "$HOME/router-ai" || exit 1
cat > src/server.js <<'RAC_EOF_2'
'use strict';
const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const U = require('./util');
const { Router, localInfo, tcpProbe, internetProbe } = require('./router');
const { interpret, validate } = require('./agent');

let config = U.loadConfig();
const sessions = new Map();          // token -> expiry (memory only)
const state = { router: null, geminiKey: null, pending: new Map(), active: new Map(), lastDevices: null, failedLogins: [], startedAt: Date.now() };

function send(res, code, obj, extra) {
  const body = typeof obj === 'string' ? obj : JSON.stringify(obj);
  res.writeHead(code, Object.assign({ 'Content-Type': typeof obj === 'string' ? 'text/html; charset=utf-8' : 'application/json; charset=utf-8', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'Content-Security-Policy': "default-src 'self'; style-src 'unsafe-inline'; script-src 'self'" }, extra || {}));
  res.end(body);
}
function readBody(req) {
  return new Promise((resolve, reject) => {
    let n = 0; const chunks = [];
    req.on('data', (c) => { n += c.length; if (n > 100000) { reject(new Error('too_big')); req.destroy(); } else chunks.push(c); });
    req.on('end', () => { try { resolve(chunks.length ? JSON.parse(Buffer.concat(chunks).toString()) : {}); } catch { reject(new Error('bad_json')); } });
  });
}
function cookie(req, name) { const m = (req.headers.cookie || '').match(new RegExp('(?:^|; )' + name + '=([^;]+)')); return m ? m[1] : null; }
function authed(req) { const t = cookie(req, 'rac'); const e = t && sessions.get(t); if (e && e > Date.now()) { sessions.set(t, Date.now() + 3600e3); return t; } return null; }
function hostOk(req) { return /^(localhost|127\.0\.0\.1)(:\d+)?$/.test(req.headers.host || ''); }

// ---- operations -----------------------------------------------------------
function beginOp(label) {
  const id = U.newId(); const ac = new AbortController();
  state.active.set(id, { ac, label, ts: Date.now() }); return { id, signal: ac.signal, end: () => state.active.delete(id) };
}
function need() { if (!state.router) throw Object.assign(new Error('router_not_connected'), { code: 'router_not_connected' }); return state.router; }

async function runAction(action, params, signal) {
  const t0 = Date.now();
  switch (action) {
    case 'list_devices': {
      const r = await need().devices(signal); state.lastDevices = r.devices;
      const verified = Array.isArray(r.devices) && r.pagesReached > 0;
      return { summary: r.devices.length + ' devices', data: r.devices, verified, verifyNote: verified ? 'router device page was reached and parsed' : 'no router device page could be read', snapshots: r.snapshots };
    }
    case 'search_device': {
      const r = await need().devices(signal); state.lastDevices = r.devices;
      const q = params.query.toLowerCase();
      const hit = r.devices.filter((d) => [d.name, d.ip, d.mac].some((x) => (x || '').toLowerCase().includes(q)));
      return { summary: hit.length + ' match(es) for "' + params.query + '"', data: hit, verified: r.pagesReached > 0, verifyNote: 'searched ' + r.devices.length + ' devices', snapshots: r.snapshots };
    }
    case 'network_info': {
      const li = localInfo(); const gw = li.gateway || config.routerHost;
      return { summary: 'phone ' + (li.interfaces.map((i) => i.ip).join(', ') || '?') + ' / gateway ' + gw, data: { interfaces: li.interfaces, gateway: li.gateway, routerHost: config.routerHost, routerConnected: !!(state.router && state.router.loggedIn) }, verified: true, verifyNote: 'read from the phone network stack' };
    }
    case 'check_router': case 'network_status': {
      const host = config.routerHost; const [rt, net] = await Promise.all([tcpProbe(host, 80, signal), internetProbe(signal)]);
      const data = { routerReachable: rt.ok, routerMs: rt.ms, internetOk: net.ok, internetMs: net.ms, loggedIn: !!(state.router && state.router.loggedIn), deviceCount: state.lastDevices ? state.lastDevices.length : null };
      return { summary: 'router ' + (rt.ok ? 'reachable ' + rt.ms + 'ms' : 'NOT reachable') + ', internet ' + (net.ok ? 'ok ' + net.ms + 'ms' : 'down'), data, verified: true, verifyNote: 'live TCP/HTTP probes' };
    }
    case 'rename_wifi': {
      if (!config.experimentalWrites) throw Object.assign(new Error('writes_disabled'), { code: 'writes_disabled' });
      const r = need(); const before = await r.ssid(signal);
      const resp = await r.setSsid(params.ssid, signal);
      let after = null; try { r.loggedIn = false; after = await r.ssid(signal); } catch { /* connection usually drops */ }
      const verified = after === params.ssid;
      return { summary: 'request sent (HTTP ' + resp.status + '), before=' + (before || '?') + ', after=' + (after || 'could not re-read'), data: { before, after, http: resp.status }, verified, verifyNote: verified ? 'new name re-read from router' : 'UNVERIFIED: the router may have ignored it or the connection dropped. Check the Wi-Fi list on your phone.' };
    }
  }
  throw new Error('unknown_action');
}

async function execute(action, params, source, text) {
  const op = beginOp(action); const t0 = Date.now();
  const h = { id: op.id, ts: new Date().toISOString(), source, text: text || '', action, params, status: 'running' };
  try {
    const r = await runAction(action, params, op.signal);
    Object.assign(h, { status: r.verified ? 'verified' : 'unverified', summary: r.summary, verifyNote: r.verifyNote, snapshots: r.snapshots || [] });
    U.log('info', 'action ' + action + ' ' + h.status, { summary: r.summary });
    return Object.assign({ ok: true, id: op.id }, r, { status: h.status });
  } catch (e) {
    const stopped = op.signal.aborted;
    Object.assign(h, { status: stopped ? 'stopped' : 'error', summary: stopped ? 'stopped by user' : U.redact(String(e.code || e.message || e)) });
    U.log(stopped ? 'warn' : 'error', 'action ' + action + ' ' + h.status, { err: h.summary });
    return { ok: false, id: op.id, status: h.status, error: h.summary };
  } finally { h.ms = Date.now() - t0; U.appendJsonl('history.jsonl', h); op.end(); }
}

function request(action, params, source, text) {
  const v = validate({ action, params });
  if (!v.ok) return Promise.resolve({ ok: false, error: v.error });
  if (v.action.sensitive) {
    const id = U.newId(); state.pending.set(id, { action, params: v.action.params, source, text, exp: Date.now() + 120e3 });
    U.log('info', 'confirmation requested for ' + action);
    return Promise.resolve({ ok: true, needsConfirm: true, confirmId: id, action, params: v.action.params, experimental: true, writesEnabled: !!config.experimentalWrites });
  }
  return execute(action, v.action.params, source, text);
}

// ---- routes ---------------------------------------------------------------
const routes = {
  'GET /api/state': async () => ({ setup: !!config.authHash, config: pub(), routerConnected: !!(state.router && state.router.loggedIn), geminiSet: !!state.geminiKey, active: [...state.active.values()].map((a) => a.label), uptimeS: Math.round((Date.now() - state.startedAt) / 1000) }),
  'POST /api/config': async (b) => {
    const nc = Object.assign({}, config);
    if (b.routerHost !== undefined) { if (!U.isPrivateHost(b.routerHost)) return { error: 'router address must be a private IP' }; nc.routerHost = String(b.routerHost); }
    if (b.routerUser !== undefined) nc.routerUser = String(b.routerUser).slice(0, 40);
    if (b.lang === 'ar' || b.lang === 'en') nc.lang = b.lang;
    if (b.geminiModel) nc.geminiModel = String(b.geminiModel).replace(/[^\w.\-]/g, '').slice(0, 60);
    if (typeof b.experimentalWrites === 'boolean') nc.experimentalWrites = b.experimentalWrites;
    config = nc; U.saveConfig(config); return { ok: true, config: pub() };
  },
  'POST /api/router/connect': async (b) => {
    if (!b.password) return { error: 'password_required' };
    if (state.router) state.router.forget();
    const op = beginOp('connect');
    try {
      const r = new Router(config.routerHost, config.routerUser, String(b.password)); state.router = r;
      await r.login(op.signal); U.log('info', 'router login ok'); return { ok: true };
    } catch (e) {
      if (state.router) state.router.forget(); state.router = null; U.log('warn', 'router login failed', { err: String(e.message) });
      return { ok: false, error: op.signal.aborted ? 'stopped' : (e.message === 'router_rejected_login' ? 'router_rejected_login' : 'router_unreachable') };
    } finally { op.end(); }
  },
  'POST /api/router/disconnect': async () => { if (state.router) state.router.forget(); state.router = null; return { ok: true }; },
  'POST /api/gemini': async (b) => {
    if (state.geminiKey) U.dropSecret(state.geminiKey);
    state.geminiKey = b.key ? String(b.key).trim() : null; if (state.geminiKey) U.addSecret(state.geminiKey); return { ok: true, set: !!state.geminiKey };
  },
  'POST /api/action': async (b) => request(b.action, b.params || {}, 'ui', ''),
  'POST /api/agent': async (b) => {
    const text = String(b.text || '').slice(0, 500); if (!text) return { error: 'empty' };
    const op = beginOp('interpret'); let it;
    try { it = await interpret(text, { geminiKey: state.geminiKey, model: config.geminiModel, signal: op.signal }); } finally { op.end(); }
    U.log('info', 'agent interpreted', { via: it.via, ok: it.ok, action: it.action && it.action.action });
    if (!it.ok) return { ok: false, error: it.error, via: it.via, hint: it.error === 'missing_ssid' ? 'need_ssid' : undefined };
    const r = await request(it.action.action, it.action.params, 'agent', text); r.via = it.via; r.action = it.action.action; r.params = it.action.params; return r;
  },
  'POST /api/confirm': async (b) => {
    const p = state.pending.get(b.id); state.pending.delete(b.id);
    if (!p || p.exp < Date.now()) return { ok: false, error: 'expired' };
    if (!b.approve) { U.log('info', 'confirmation declined ' + p.action); return { ok: true, declined: true }; }
    U.log('info', 'confirmation approved ' + p.action);
    return execute(p.action, p.params, p.source, p.text);
  },
  'POST /api/stop': async () => { const n = state.active.size; for (const a of state.active.values()) a.ac.abort(new Error('stopped')); state.pending.clear(); U.log('warn', 'stop pressed', { aborted: n }); return { ok: true, aborted: n }; },
  'GET /api/logs': async () => ({ logs: U.readJsonl('operations.log.jsonl', 200).reverse() }),
  'GET /api/history': async () => ({ history: U.readJsonl('history.jsonl', 100).reverse() }),
  'GET /api/snaps': async () => ({ snaps: U.readJsonl('snaps/index.jsonl', 60).reverse() }),
  'POST /api/shutdown': async () => { setTimeout(() => process.exit(0), 300); return { ok: true }; },
};
function pub() { const { authHash, salt, ...rest } = config; return rest; }

const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'application/javascript', '.css': 'text/css' };
const server = http.createServer(async (req, res) => {
  try {
    if (!hostOk(req)) return send(res, 403, { error: 'bad_host' });
    const url = new URL(req.url, 'http://localhost'); const key = req.method + ' ' + url.pathname;
    if (!url.pathname.startsWith('/api/')) {
      const f = url.pathname === '/' ? 'index.html' : url.pathname.slice(1);
      if (!/^[\w.\-]+$/.test(f) || !fs.existsSync(path.join(__dirname, '..', 'public', f))) return send(res, 404, { error: 'not_found' });
      res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'text/plain', 'Cache-Control': 'no-store', 'Content-Security-Policy': "default-src 'self'; style-src 'unsafe-inline'; script-src 'self'" });
      return res.end(fs.readFileSync(path.join(__dirname, '..', 'public', f)));
    }
    if (key === 'POST /api/setup') {
      if (config.authHash) return send(res, 409, { error: 'already_setup' });
      const b = await readBody(req); if (!b.password || String(b.password).length < 6) return send(res, 400, { error: 'password_min_6' });
      config.salt = crypto.randomBytes(16).toString('hex'); config.authHash = U.hashPw(String(b.password), config.salt); U.saveConfig(config);
      const t = crypto.randomBytes(24).toString('hex'); sessions.set(t, Date.now() + 3600e3);
      return send(res, 200, { ok: true }, { 'Set-Cookie': 'rac=' + t + '; HttpOnly; SameSite=Strict; Path=/' });
    }
    if (key === 'POST /api/login') {
      const b = await readBody(req); const now = Date.now();
      state.failedLogins = state.failedLogins.filter((x) => now - x < 300e3);
      if (state.failedLogins.length >= 5) return send(res, 429, { error: 'too_many_attempts' });
      const ok = config.authHash && b.password && crypto.timingSafeEqual(Buffer.from(U.hashPw(String(b.password), config.salt), 'hex'), Buffer.from(config.authHash, 'hex'));
      if (!ok) { state.failedLogins.push(now); U.log('warn', 'dashboard login failed'); return send(res, 401, { error: 'bad_password' }); }
      const t = crypto.randomBytes(24).toString('hex'); sessions.set(t, now + 3600e3);
      return send(res, 200, { ok: true }, { 'Set-Cookie': 'rac=' + t + '; HttpOnly; SameSite=Strict; Path=/' });
    }
    if (key === 'GET /api/state' && !authed(req)) return send(res, 200, { setup: !!config.authHash, authed: false, config: { lang: config.lang } });
    const tok = authed(req); if (!tok) return send(res, 401, { error: 'auth_required' });
    if (req.method === 'POST' && req.headers['x-rac'] !== '1') return send(res, 403, { error: 'csrf' });
    if (key === 'POST /api/logout') { sessions.delete(tok); return send(res, 200, { ok: true }, { 'Set-Cookie': 'rac=; Max-Age=0; Path=/' }); }
    let m;
    if ((m = url.pathname.match(/^\/api\/snap\/(\w+)$/))) {
      const f = path.join(U.DATA, 'snaps', m[1] + '.txt'); return fs.existsSync(f) ? send(res, 200, { text: fs.readFileSync(f, 'utf8') }) : send(res, 404, { error: 'not_found' });
    }
    const h = routes[key]; if (!h) return send(res, 404, { error: 'not_found' });
    const body = req.method === 'POST' ? await readBody(req) : {};
    const out = await h(body); out.authed = true; return send(res, out.error && !out.ok && out.ok !== false ? 400 : 200, out);
  } catch (e) { U.log('error', 'server error', { err: String(e.message) }); send(res, 500, { error: 'server_error' }); }
});
process.on('SIGTERM', () => process.exit(0));
if (require.main === module) {
  const port = +process.env.RAC_PORT || config.port;
  server.listen(port, '127.0.0.1', () => { U.log('info', 'server started', { port }); console.log('Router AI Control Center: http://localhost:' + port); });
}
module.exports = { server };
RAC_EOF_2
cat > test/mock-router.js <<'RAC_EOF_2'
'use strict';
// MOCK of a Huawei-style router. It is my imitation of the login/device pages, NOT a real DG8045.
const http = require('http');
function start(port, pw = 'secret123') {
  let ssid = 'HomeWiFi'; const TOKEN = 'a1b2c3d4e5f60718293a4b5c6d7e8f90';
  const loginPage = '<html><form action="login.cgi"><input name="password" type="password"></form></html>';
  const srv = http.createServer((req, res) => {
    let body = ''; req.on('data', (c) => (body += c));
    req.on('end', () => {
      const authed = /sid=abc/.test(req.headers.cookie || '');
      const send = (s, t, h) => { res.writeHead(s, Object.assign({ 'Content-Type': 'text/html' }, h)); res.end(t); };
      if (req.url === '/asp/GetRandCount.asp') return send(200, TOKEN);
      if (req.url === '/login.cgi') {
        const p = new URLSearchParams(body); const got = Buffer.from(p.get('PassWord') || '', 'base64').toString();
        if (p.get('UserName') === 'admin' && got === pw && p.get('x.X_HW_Token') === TOKEN) return send(200, '<a href="logout.cgi">Logout</a>', { 'Set-Cookie': 'Cookie=sid=abc:Language:english:id=1;path=/' });
        return send(200, loginPage);
      }
      if (!authed) return send(200, loginPage);
      if (req.url === '/html/bbsp/common/GetLanUserDevInfo.asp') return send(200, 'var UserDevices = new Array(\n new USERDevice("InternetGatewayDevice.LANDevice.1.Hosts.Host.1","192.168.1.10","AA:BB:CC:00:11:22","SSID1","DHCP","Online","WIFI","Samsung-Galaxy-S23"),\n new USERDevice("InternetGatewayDevice.LANDevice.1.Hosts.Host.2","192.168.1.11","aa-bb-cc-00-11-33","LAN1","DHCP","Online","LAN","DESKTOP-PC"),\nnull);');
      if (req.url.startsWith('/html/amp/wlanbasic/') && req.method === 'GET') return send(200, 'var SSID = "' + ssid + '"; <input id="onttoken" value="' + TOKEN + '">  var PreSharedKey = "SuperSecretWifiKey";');
      if (req.url.startsWith('/html/amp/wlanbasic/set.cgi')) { const p = new URLSearchParams(body); if (p.get('x.X_HW_Token') === TOKEN) { ssid = p.get('x.SSID'); return send(200, 'ok'); } return send(403, 'bad token'); }
      send(404, 'nf');
    });
  });
  return new Promise((r) => srv.listen(port, '127.0.0.1', () => r(srv)));
}
module.exports = { start };
if (require.main === module) start(+process.argv[2] || 8081).then(() => console.log('mock router up'));
RAC_EOF_2
cat > test/run-tests.js <<'RAC_EOF_2'
'use strict';
// Integration tests against a MOCK router (not real hardware). Run: node test/run-tests.js
const os = require('os'); const fs = require('fs'); const path = require('path');
process.env.RAC_DATA = fs.mkdtempSync(path.join(os.tmpdir(), 'rac-'));
const { start } = require('./mock-router');
const { server } = require('../src/server');
const { ruleParse, validate } = require('../src/agent');
let pass = 0, fail = 0, cookie = '';
const ok = (c, n) => { c ? pass++ : fail++; console.log((c ? 'PASS ' : 'FAIL ') + n); };
const B = 'http://127.0.0.1:18765';
async function call(p, body, hdr) {
  const r = await fetch(B + p, { method: body === undefined ? 'GET' : 'POST', headers: Object.assign({ 'Content-Type': 'application/json', Cookie: cookie, 'X-RAC': '1' }, hdr), body: body === undefined ? undefined : JSON.stringify(body) });
  const sc = r.headers.get('set-cookie'); if (sc) cookie = sc.split(';')[0];
  return { s: r.status, j: await r.json() };
}
(async () => {
  const mock = await start(18081); await new Promise((r) => server.listen(18765, '127.0.0.1', r));
  // agent rules
  const cases = [['عرض الأجهزة المتصلة', 'list_devices'], ['اعرض حالة الشبكة', 'network_status'], ['ابحث عن جهاز باسم Samsung', 'search_device'], ['اعرض معلومات الشبكة', 'network_info'], ['افحص اتصال الراوتر', 'check_router'], ['غيّر اسم الشبكة إلى "Home5"', 'rename_wifi'], ['list connected devices', 'list_devices']];
  for (const [t, a] of cases) { const r = ruleParse(t); ok(r && r.action === a, 'rule: ' + t + ' -> ' + a + (r ? '' : ' (null)')); }
  ok(ruleParse('ابحث عن جهاز باسم Samsung').params.query === 'Samsung', 'search query extracted');
  ok(!validate({ action: 'rm_rf', params: {} }).ok, 'unknown action rejected');
  ok(!validate({ action: 'rename_wifi', params: { ssid: 'a\nb' } }).ok, 'bad ssid rejected');
  // auth
  ok((await call('/api/action', { action: 'network_info' })).s === 401, 'API refuses without login');
  ok((await call('/api/setup', { password: '123' })).s === 400, 'short dashboard pw refused');
  ok((await call('/api/setup', { password: 'dash-pass-1' })).j.ok, 'setup ok');
  ok((await new Promise((r) => require('http').get({ host: '127.0.0.1', port: 18765, path: '/api/state', headers: { Host: 'evil.example' } }, (x) => r(x.statusCode))))=== 403, 'bad Host refused');
  ok((await call('/api/action', { action: 'network_info' }, { 'X-RAC': '0' })).s === 403, 'CSRF header required');
  await call('/api/config', { routerHost: '127.0.0.1:18081' });
  ok((await call('/api/config', { routerHost: '8.8.8.8' })).j.error, 'public router IP refused');
  ok((await call('/api/agent', { text: 'اعرض الأجهزة المتصلة' })).j.error === 'router_not_connected', 'devices before connect -> clear error');
  ok((await call('/api/router/connect', { password: 'wrong' })).j.error === 'router_rejected_login', 'wrong router pw rejected');
  ok((await call('/api/router/connect', { password: 'secret123' })).j.ok, 'router login ok (mock)');
  const d = (await call('/api/agent', { text: 'اعرض الأجهزة المتصلة' })).j;
  ok(d.ok && d.data.length === 2 && d.verified, 'devices parsed (mock): ' + (d.data || []).map((x) => x.name + '/' + x.ip + '/' + x.type).join(', '));
  const s = (await call('/api/agent', { text: 'ابحث عن جهاز باسم Samsung' })).j; ok(s.ok && s.data.length === 1, 'search finds 1');
  const n = (await call('/api/agent', { text: 'افحص اتصال الراوتر' })).j; ok(n.ok && n.data.routerReachable, 'check router (mock reachable)');
  // write action: confirm + disabled by default
  const w = (await call('/api/agent', { text: 'غيّر اسم الشبكة إلى "NewName"' })).j; ok(w.needsConfirm, 'rename needs confirmation');
  ok((await call('/api/confirm', { id: w.confirmId, approve: true })).j.error === 'writes_disabled', 'write blocked while experimental off');
  await call('/api/config', { experimentalWrites: true });
  const w2 = (await call('/api/agent', { text: 'غيّر اسم الشبكة إلى "NewName"' })).j;
  const w3 = (await call('/api/confirm', { id: w2.confirmId, approve: true })).j; ok(w3.ok && w3.verified, 'rename executed and re-read (mock): ' + w3.summary);
  const w4 = (await call('/api/agent', { text: 'غيّر اسم الشبكة' })).j; ok(w4.error === 'missing_ssid', 'rename without name asks for it');
  ok((await call('/api/stop', {})).j.ok, 'stop endpoint');
  // secrets never in files
  const all = fs.readdirSync(process.env.RAC_DATA).concat(fs.readdirSync(path.join(process.env.RAC_DATA, 'snaps')).map((f) => 'snaps/' + f));
  let leak = false; for (const f of all) { const p = path.join(process.env.RAC_DATA, f); if (fs.statSync(p).isFile()) { const c = fs.readFileSync(p, 'utf8'); if (/secret123|SuperSecretWifiKey|dash-pass-1/.test(c)) { leak = true; console.log('LEAK in', f); } } }
  ok(!leak, 'router pw / wifi key / dashboard pw absent from all files in data dir (' + all.length + ' files)');
  ok(!/pass/i.test(fs.readFileSync(path.join(process.env.RAC_DATA, 'config.json'), 'utf8').replace(/authHash/g, '')), 'config has only a hash, no password');
  console.log('\n' + pass + ' passed, ' + fail + ' failed'); process.exit(fail ? 1 : 0);
})();
RAC_EOF_2
echo "[2/3] تم. الصق الجزء 3."
