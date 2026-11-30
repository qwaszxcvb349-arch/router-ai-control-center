# Router AI Control Center - الجزء 3 من 3 (الواجهة). الصق بعد الجزء 2.
cd "$HOME/router-ai" || exit 1
cat > public/index.html <<'RAC_EOF_3'
<!doctype html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Router AI Control Center</title>
<style>
:root{--bg:#0b1020;--card:#141b2f;--card2:#1b2440;--tx:#e8ecf8;--mu:#8b97b8;--ac:#4f8cff;--ok:#2ecc8f;--wa:#f5b942;--er:#ff5d6c;--bd:#26304f}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--tx);font-family:system-ui,-apple-system,"Segoe UI",Tahoma,sans-serif;padding-bottom:76px}
header{position:sticky;top:0;z-index:5;background:#0b1020ee;backdrop-filter:blur(8px);display:flex;align-items:center;gap:8px;padding:10px 12px;border-bottom:1px solid var(--bd)}
header h1{font-size:15px;margin:0;flex:1}.pill{font-size:12px;padding:4px 9px;border-radius:99px;background:var(--card2);color:var(--mu)}.pill.ok{color:var(--ok)}.pill.er{color:var(--er)}
main{padding:12px;max-width:760px;margin:auto}.card{background:var(--card);border:1px solid var(--bd);border-radius:14px;padding:14px;margin-bottom:12px}
.card h2{font-size:14px;margin:0 0 10px;color:var(--mu);font-weight:600}.grid{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.stat b{display:block;font-size:22px}.stat span{font-size:12px;color:var(--mu)}
button{background:var(--ac);color:#fff;border:0;border-radius:10px;padding:10px 14px;font-size:14px;cursor:pointer}button.s{background:var(--card2);border:1px solid var(--bd)}button.d{background:var(--er)}
input,select{width:100%;background:var(--card2);border:1px solid var(--bd);color:var(--tx);border-radius:10px;padding:10px;font-size:15px;margin:4px 0 10px}
label{font-size:12px;color:var(--mu)}nav{position:fixed;bottom:0;inset-inline:0;background:#0e1427;border-top:1px solid var(--bd);display:flex;overflow-x:auto;z-index:6}
nav button{flex:1;min-width:64px;background:none;color:var(--mu);border-radius:0;padding:10px 4px;font-size:11px}nav button.on{color:var(--ac);border-top:2px solid var(--ac)}
table{width:100%;border-collapse:collapse;font-size:13px}td,th{padding:7px 4px;border-bottom:1px solid var(--bd);text-align:start;word-break:break-all}th{color:var(--mu);font-weight:500}
.msg{padding:9px 12px;border-radius:12px;margin:6px 0;max-width:90%;white-space:pre-wrap;word-break:break-word}.u{background:var(--ac);margin-inline-start:auto}.a{background:var(--card2)}
.warn{border:1px solid var(--wa);color:var(--wa);border-radius:10px;padding:8px 10px;font-size:13px;margin:8px 0}.row{display:flex;gap:8px;flex-wrap:wrap}.row>*{flex:1}
pre{direction:ltr;text-align:left;white-space:pre-wrap;word-break:break-all;background:var(--card2);padding:10px;border-radius:10px;font-size:12px;max-height:50vh;overflow:auto}
.hide{display:none!important}#stop{background:var(--er);position:fixed;bottom:64px;inset-inline-start:12px;z-index:7;border-radius:99px;box-shadow:0 4px 14px #0008}
small{color:var(--mu)}
</style></head><body>
<header><h1>Router AI Control Center</h1><span id="pRouter" class="pill"></span><button class="s" id="langBtn">EN</button></header>
<main id="main">
<section id="vAuth" class="card hide"><h2 id="authTitle"></h2><label data-i="dashPw"></label><input id="authPw" type="password" autocomplete="off"><button id="authGo" data-i="go"></button><p id="authErr" style="color:var(--er)"></p></section>
<div id="app" class="hide">
<section id="t-dash"><div class="card"><h2 data-i="status"></h2><div class="grid">
<div class="stat"><b id="sRouter">-</b><span data-i="router"></span></div><div class="stat"><b id="sNet">-</b><span data-i="internet"></span></div>
<div class="stat"><b id="sDev">-</b><span data-i="devices"></span></div><div class="stat"><b id="sMs">-</b><span data-i="latency"></span></div></div>
<div class="row" style="margin-top:12px"><button id="bRefresh" data-i="refresh"></button><button class="s" id="bDevs" data-i="loadDevs"></button></div></div>
<div class="card"><h2 data-i="netinfo"></h2><pre id="netinfo">-</pre></div>
<div class="card"><h2 data-i="activity"></h2><div id="actList"></div></div></section>
<section id="t-devs" class="hide"><div class="card"><input id="devQ" data-ph="search"><div class="row"><select id="devT"><option value="" data-i="all"></option><option>Wi-Fi</option><option>LAN</option></select><button id="devGo" data-i="loadDevs"></button></div></div><div class="card" style="overflow:auto"><table><thead><tr><th data-i="name"></th><th>IP</th><th data-i="conn"></th><th>MAC</th></tr></thead><tbody id="devBody"></tbody></table><small id="devNote"></small></div></section>
<section id="t-router" class="hide"><div class="card"><h2 data-i="connect"></h2><label data-i="rhost"></label><input id="rHost" inputmode="decimal"><label data-i="ruser"></label><input id="rUser"><label data-i="rpw"></label><input id="rPw" type="password" autocomplete="off"><small data-i="pwNote"></small><div class="row" style="margin-top:10px"><button id="rGo" data-i="connect"></button><button class="s" id="rOff" data-i="disconnect"></button></div><p id="rMsg"></p></div>
<div class="card"><h2 data-i="wifiTitle"></h2><div class="warn" data-i="untested"></div><label data-i="newSsid"></label><input id="ssid" maxlength="32"><button class="d" id="ssidGo" data-i="changeSsid"></button><p id="ssidMsg"></p></div></section>
<section id="t-chat" class="hide"><div class="card"><div id="chatLog"><div class="msg a" data-i="chatHello"></div></div><div class="row"><input id="chatIn" data-ph="chatPh" style="flex:4;margin:0"><button id="chatGo" style="flex:1" data-i="send"></button></div><div class="row" style="margin-top:8px" id="chips"></div></div></section>
<section id="t-hist" class="hide"><div class="card"><h2 data-i="history"></h2><div id="histList"></div></div><div class="card"><h2 data-i="logs"></h2><pre id="logView">-</pre></div></section>
<section id="t-shots" class="hide"><div class="card"><h2 data-i="shots"></h2><small data-i="shotsNote"></small><div id="shotList"></div></div><div class="card hide" id="shotCard"><pre id="shotView"></pre></div></section>
<section id="t-set" class="hide"><div class="card"><h2 data-i="settings"></h2><label data-i="gkey"></label><input id="gKey" type="password" autocomplete="off"><small data-i="gNote"></small><div class="row" style="margin:8px 0"><button id="gGo" data-i="save"></button><button class="s" id="gClr" data-i="clear"></button></div><label data-i="gmodel"></label><input id="gModel">
<label><input type="checkbox" id="expW" style="width:auto;margin:0 6px"> <span data-i="expW"></span></label><div class="row" style="margin-top:10px"><button id="setSave" data-i="save"></button></div><p id="setMsg"></p></div>
<div class="card"><div class="row"><button class="s" id="bLogout" data-i="logout"></button><button class="d" id="bShut" data-i="shutdown"></button></div></div></section>
</div></main>
<button id="stop" class="hide" data-i="stop"></button>
<nav id="nav" class="hide"></nav>
<div id="modal" class="hide" style="position:fixed;inset:0;background:#000a;z-index:20;display:flex;align-items:center;justify-content:center;padding:20px"><div class="card" style="max-width:420px"><h2 data-i="confirmT"></h2><div class="warn" data-i="untested"></div><p id="modalTxt"></p><div class="row"><button class="d" id="mYes" data-i="yes"></button><button class="s" id="mNo" data-i="no"></button></div></div></div>
<script src="app.js"></script></body></html>
RAC_EOF_3
cat > public/app.js <<'RAC_EOF_3'
'use strict';
const $ = (s) => document.querySelector(s);
const T = {
ar: { dashPw: 'باسورد لوحة التحكم', go: 'دخول', setupT: 'أول مرة: اعمل باسورد للوحة (6 حروف أو أكتر)', loginT: 'تسجيل الدخول', status: 'حالة الشبكة', router: 'الراوتر', internet: 'الإنترنت', devices: 'الأجهزة', latency: 'زمن الاستجابة', refresh: 'تحديث الحالة', loadDevs: 'تحميل الأجهزة', netinfo: 'معلومات الشبكة', activity: 'آخر النشاط', search: 'ابحث بالاسم أو IP أو MAC', all: 'الكل', name: 'الاسم', conn: 'الاتصال', connect: 'اتصال بالراوتر', disconnect: 'قطع الاتصال', rhost: 'عنوان الراوتر', ruser: 'اسم المستخدم', rpw: 'باسورد الراوتر', pwNote: 'الباسورد بيتحفظ في الذاكرة بس ومش بيتكتب في أي ملف أو لوج، وبيتمسح لما توقف البرنامج.', wifiTitle: 'تغيير اسم الواي فاي', untested: 'تحذير: الأمر ده تجريبي ومش متجرب على راوتر حقيقي. ممكن يفصل النت عن الجهاز.', newSsid: 'الاسم الجديد', changeSsid: 'غيّر الاسم', chatHello: 'اكتب أمر بالعربي، مثلاً: اعرض الأجهزة المتصلة', chatPh: 'اكتب أمرك...', send: 'إرسال', history: 'سجل التنفيذ', logs: 'سجل العمليات', shots: 'لقطات التنفيذ', shotsNote: 'لقطات نصية لصفحات الراوتر اللي اتقرت (مش صور، لأن متصفح تلقائي مش متاح على أندرويد).', settings: 'الإعدادات', gkey: 'مفتاح Gemini (اختياري)', gNote: 'بيتحفظ في الذاكرة بس. من غيره الأوامر الشائعة بتشتغل بقواعد جاهزة.', gmodel: 'موديل Gemini', expW: 'تفعيل أوامر التعديل التجريبية (تغيير الاسم)', save: 'حفظ', clear: 'مسح', logout: 'خروج', shutdown: 'إيقاف البرنامج', stop: 'إيقاف', confirmT: 'تأكيد عملية حساسة', yes: 'أكّد ونفّذ', no: 'إلغاء', home: 'الرئيسية', ctrl: 'الراوتر', chat: 'الأوامر', hist: 'السجل', shotsN: 'اللقطات', set: 'إعدادات', devsN: 'الأجهزة', on: 'متصل', off: 'غير متصل', ok: 'تمام', down: 'مفصول', none: 'مفيش', wrongPw: 'باسورد غلط', needRouter: 'اتصل بالراوتر الأول من تبويب الراوتر', stopped: 'اتوقف', unverified: 'غير متأكد من النتيجة', verified: 'متأكد منه', err: 'خطأ', writesOff: 'فعّل أوامر التعديل من الإعدادات الأول', notUnderstood: 'مفهمتش الأمر. جرب: اعرض الأجهزة المتصلة', needSsid: 'اكتب الاسم الجديد بين علامتين تنصيص، مثلاً: غيّر اسم الشبكة إلى "Home"', rejected: 'الراوتر رفض الباسورد (انتبه: بيقفل الدخول بعد محاولات غلط)', unreach: 'الراوتر مش بيرد على العنوان ده', saved: 'اتحفظ', confirmQ: 'هتغير اسم الواي فاي إلى:', shut: 'البرنامج وقف. شغّله من Termux تاني.', c1: 'اعرض الأجهزة المتصلة', c2: 'اعرض حالة الشبكة', c3: 'افحص اتصال الراوتر', c4: 'اعرض معلومات الشبكة' },
en: { dashPw: 'Dashboard password', go: 'Enter', setupT: 'First run: create a dashboard password (6+ chars)', loginT: 'Sign in', status: 'Network status', router: 'Router', internet: 'Internet', devices: 'Devices', latency: 'Latency', refresh: 'Refresh status', loadDevs: 'Load devices', netinfo: 'Network info', activity: 'Recent activity', search: 'Search name, IP or MAC', all: 'All', name: 'Name', conn: 'Connection', connect: 'Connect to router', disconnect: 'Disconnect', rhost: 'Router address', ruser: 'Username', rpw: 'Router password', pwNote: 'Kept in memory only. Never written to files or logs. Cleared when the app stops.', wifiTitle: 'Change Wi-Fi name', untested: 'Warning: EXPERIMENTAL and untested on a real router. It may disconnect your devices.', newSsid: 'New name', changeSsid: 'Change name', chatHello: 'Type a command, e.g. list connected devices', chatPh: 'Type a command...', send: 'Send', history: 'Execution history', logs: 'Operation log', shots: 'Execution captures', shotsNote: 'Text captures of the router pages that were read (not images: no headless browser on Android).', settings: 'Settings', gkey: 'Gemini API key (optional)', gNote: 'Memory only. Without it, common commands still work through built-in rules.', gmodel: 'Gemini model', expW: 'Enable experimental write actions (rename Wi-Fi)', save: 'Save', clear: 'Clear', logout: 'Sign out', shutdown: 'Stop app', stop: 'STOP', confirmT: 'Confirm sensitive operation', yes: 'Confirm and run', no: 'Cancel', home: 'Home', ctrl: 'Router', chat: 'Agent', hist: 'History', shotsN: 'Captures', set: 'Settings', devsN: 'Devices', on: 'connected', off: 'not connected', ok: 'OK', down: 'down', none: 'none', wrongPw: 'Wrong password', needRouter: 'Connect to the router first (Router tab)', stopped: 'stopped', unverified: 'result not verified', verified: 'verified', err: 'Error', writesOff: 'Enable experimental write actions in Settings first', notUnderstood: 'Did not understand. Try: list connected devices', needSsid: 'Put the new name in quotes, e.g. change wifi name to "Home"', rejected: 'Router rejected the password (careful: it locks logins after failed attempts)', unreach: 'Router did not answer at this address', saved: 'saved', confirmQ: 'Change the Wi-Fi name to:', shut: 'App stopped. Start it again from Termux.', c1: 'list connected devices', c2: 'show network status', c3: 'check router connection', c4: 'show network info' } };
let lang = 'ar', ST = {}, devs = [];
const t = (k) => (T[lang][k] || k);
async function api(path, body) {
  const r = await fetch(path, body === undefined ? {} : { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-RAC': '1' }, body: JSON.stringify(body) });
  let j = {}; try { j = await r.json(); } catch {} if (r.status === 401 && j.error === 'auth_required') showAuth(); return j;
}
function applyLang() {
  document.documentElement.lang = lang; document.documentElement.dir = lang === 'ar' ? 'rtl' : 'ltr';
  document.querySelectorAll('[data-i]').forEach((e) => { e.textContent = t(e.dataset.i); });
  document.querySelectorAll('[data-ph]').forEach((e) => { e.placeholder = t(e.dataset.ph); });
  $('#langBtn').textContent = lang === 'ar' ? 'EN' : 'ع';
  const tabs = [['dash', 'home'], ['devs', 'devsN'], ['router', 'ctrl'], ['chat', 'chat'], ['hist', 'hist'], ['shots', 'shotsN'], ['set', 'set']];
  const cur = document.querySelector('nav .on'); const c = cur ? cur.dataset.tab : 'dash';
  $('#nav').innerHTML = ''; tabs.forEach(([id, k]) => { const b = document.createElement('button'); b.dataset.tab = id; b.textContent = t(k); if (id === c) b.className = 'on'; b.onclick = () => tab(id); $('#nav').append(b); });
  $('#chips').innerHTML = ''; ['c1', 'c2', 'c3', 'c4'].forEach((k) => { const b = document.createElement('button'); b.className = 's'; b.textContent = t(k); b.onclick = () => { $('#chatIn').value = t(k); chat(); }; $('#chips').append(b); });
  setPill();
}
function setPill() { const p = $('#pRouter'); const on = ST.routerConnected; p.textContent = 'Router: ' + (on ? t('on') : t('off')); p.className = 'pill ' + (on ? 'ok' : 'er'); }
function tab(id) {
  document.querySelectorAll('main section[id^=t-]').forEach((s) => s.classList.toggle('hide', s.id !== 't-' + id));
  document.querySelectorAll('nav button').forEach((b) => b.classList.toggle('on', b.dataset.tab === id));
  if (id === 'hist') loadHist(); if (id === 'shots') loadShots(); if (id === 'dash') refresh();
}
function showAuth() { $('#app').classList.add('hide'); $('#nav').classList.add('hide'); $('#vAuth').classList.remove('hide'); $('#authTitle').textContent = ST.setup ? t('loginT') : t('setupT'); }
async function boot() {
  ST = await api('/api/state'); lang = (ST.config && ST.config.lang) || 'ar'; applyLang();
  if (!ST.authed) return showAuth();
  $('#vAuth').classList.add('hide'); $('#app').classList.remove('hide'); $('#nav').classList.remove('hide');
  $('#rHost').value = ST.config.routerHost; $('#rUser').value = ST.config.routerUser; $('#gModel').value = ST.config.geminiModel; $('#expW').checked = !!ST.config.experimentalWrites;
  setPill(); refresh();
}
$('#authGo').onclick = async () => {
  const r = await api(ST.setup ? '/api/login' : '/api/setup', { password: $('#authPw').value }); $('#authPw').value = '';
  if (r.ok) boot(); else $('#authErr').textContent = r.error || t('err');
};
$('#langBtn').onclick = async () => { lang = lang === 'ar' ? 'en' : 'ar'; applyLang(); if (ST.authed) api('/api/config', { lang }); };
const busy = new Set();
setInterval(async () => { if (!ST.authed) return; const s = await api('/api/state'); if (s.authed) { ST = s; $('#stop').classList.toggle('hide', !(s.active && s.active.length)); setPill(); } }, 1500);
$('#stop').onclick = async () => { await api('/api/stop', {}); };
function fmtAct(h) { return '<tr><td>' + new Date(h.ts).toLocaleTimeString() + '</td><td>' + esc(h.action) + '</td><td>' + esc(t(h.status) || h.status) + '</td></tr>'; }
function esc(s) { const d = document.createElement('div'); d.textContent = s == null ? '' : String(s); return d.innerHTML; }
async function refresh() {
  const r = await api('/api/action', { action: 'network_status' });
  if (r.data) { $('#sRouter').textContent = r.data.routerReachable ? t('ok') : t('down'); $('#sNet').textContent = r.data.internetOk ? t('ok') : t('down'); $('#sMs').textContent = r.data.routerMs != null ? r.data.routerMs + ' ms' : '-'; $('#sDev').textContent = r.data.deviceCount != null ? r.data.deviceCount : '-'; }
  const n = await api('/api/action', { action: 'network_info' }); if (n.data) $('#netinfo').textContent = JSON.stringify(n.data, null, 2);
  const h = await api('/api/history'); $('#actList').innerHTML = '<table>' + (h.history || []).slice(0, 5).map(fmtAct).join('') + '</table>';
}
$('#bRefresh').onclick = refresh; $('#bDevs').onclick = () => { tab('devs'); loadDevs(); };
async function loadDevs() {
  const r = await api('/api/action', { action: 'list_devices' });
  if (!r.ok) { $('#devNote').textContent = errText(r); return; }
  devs = r.data; $('#sDev').textContent = devs.length; $('#devNote').textContent = r.verifyNote + ' (' + (r.verified ? t('verified') : t('unverified')) + ')'; drawDevs();
}
function drawDevs() {
  const q = $('#devQ').value.toLowerCase(), ty = $('#devT').value;
  $('#devBody').innerHTML = devs.filter((d) => (!ty || d.type === ty) && [d.name, d.ip, d.mac].some((x) => (x || '').toLowerCase().includes(q))).map((d) => '<tr><td>' + esc(d.name || '-') + '</td><td>' + esc(d.ip) + '</td><td>' + esc(d.type || '-') + '</td><td>' + esc(d.mac) + '</td></tr>').join('');
}
$('#devGo').onclick = loadDevs; $('#devQ').oninput = drawDevs; $('#devT').onchange = drawDevs;
function errText(r) { const e = r.error || ''; if (e === 'router_not_connected') return t('needRouter'); if (e === 'writes_disabled') return t('writesOff'); if (e === 'not_understood') return t('notUnderstood'); if (e === 'missing_ssid') return t('needSsid'); if (/stopped/.test(e) || r.status === 'stopped') return t('stopped'); return t('err') + ': ' + e; }
$('#rGo').onclick = async () => {
  await api('/api/config', { routerHost: $('#rHost').value.trim(), routerUser: $('#rUser').value.trim() });
  $('#rMsg').textContent = '...'; const r = await api('/api/router/connect', { password: $('#rPw').value }); $('#rPw').value = '';
  $('#rMsg').textContent = r.ok ? t('on') : (r.error === 'router_rejected_login' ? t('rejected') : r.error === 'router_unreachable' ? t('unreach') : errText(r)); ST.routerConnected = !!r.ok; setPill();
};
$('#rOff').onclick = async () => { await api('/api/router/disconnect', {}); ST.routerConnected = false; setPill(); $('#rMsg').textContent = ''; };
let pend = null;
function askConfirm(r) { pend = r; $('#modalTxt').textContent = t('confirmQ') + ' ' + r.params.ssid; $('#modal').classList.remove('hide'); }
$('#mNo').onclick = async () => { $('#modal').classList.add('hide'); if (pend) await api('/api/confirm', { id: pend.confirmId, approve: false }); pend = null; };
$('#mYes').onclick = async () => { $('#modal').classList.add('hide'); const id = pend.confirmId; pend = null; const r = await api('/api/confirm', { id, approve: true }); const txt = r.ok ? (r.verified ? t('verified') : t('unverified')) + ': ' + r.summary + ' | ' + r.verifyNote : errText(r); $('#ssidMsg').textContent = txt; addMsg('a', txt); };
$('#ssidGo').onclick = async () => { const r = await api('/api/action', { action: 'rename_wifi', params: { ssid: $('#ssid').value } }); if (r.needsConfirm) askConfirm(r); else $('#ssidMsg').textContent = errText(r); };
function addMsg(c, tx) { const d = document.createElement('div'); d.className = 'msg ' + c; d.textContent = tx; $('#chatLog').append(d); d.scrollIntoView(); }
async function chat() {
  const tx = $('#chatIn').value.trim(); if (!tx) return; $('#chatIn').value = ''; addMsg('u', tx);
  const r = await api('/api/agent', { text: tx });
  if (r.needsConfirm) return askConfirm(r);
  if (!r.ok) return addMsg('a', errText(r));
  let out = (r.verified ? '✔ ' : '⚠ ') + r.summary + '\n' + r.verifyNote;
  if (Array.isArray(r.data) && r.data.length) out += '\n\n' + r.data.map((d) => '• ' + (d.name || '-') + '  ' + d.ip + '  ' + (d.type || '') + '  ' + d.mac).join('\n');
  else if (r.data && !Array.isArray(r.data)) out += '\n\n' + JSON.stringify(r.data, null, 1);
  addMsg('a', out + '\n(' + r.via + ')');
}
$('#chatGo').onclick = chat; $('#chatIn').onkeydown = (e) => { if (e.key === 'Enter') chat(); };
async function loadHist() {
  const h = await api('/api/history'); $('#histList').innerHTML = '<table>' + (h.history || []).map((x) => '<tr><td>' + new Date(x.ts).toLocaleString() + '</td><td>' + esc(x.action) + '<br><small>' + esc(x.source) + '</small></td><td>' + esc(x.status) + '<br><small>' + esc(x.summary) + '</small></td></tr>').join('') + '</table>';
  const l = await api('/api/logs'); $('#logView').textContent = (l.logs || []).map((x) => x.ts.slice(11, 19) + ' ' + x.level + ' ' + x.msg).join('\n') || '-';
}
async function loadShots() {
  const s = await api('/api/snaps'); $('#shotList').innerHTML = '';
  (s.snaps || []).forEach((x) => { const b = document.createElement('button'); b.className = 's'; b.style.cssText = 'display:block;width:100%;margin:6px 0;text-align:start'; b.textContent = new Date(x.ts).toLocaleTimeString() + ' ' + x.label + ' (' + x.bytes + 'B)'; b.onclick = async () => { const r = await api('/api/snap/' + x.id); $('#shotView').textContent = r.text || ''; $('#shotCard').classList.remove('hide'); }; $('#shotList').append(b); });
}
$('#gGo').onclick = async () => { await api('/api/gemini', { key: $('#gKey').value }); $('#gKey').value = ''; $('#setMsg').textContent = t('saved'); };
$('#gClr').onclick = async () => { await api('/api/gemini', { key: '' }); $('#setMsg').textContent = t('saved'); };
$('#setSave').onclick = async () => { await api('/api/config', { geminiModel: $('#gModel').value, experimentalWrites: $('#expW').checked }); $('#setMsg').textContent = t('saved'); };
$('#bLogout').onclick = async () => { await api('/api/logout', {}); ST.authed = false; boot(); };
$('#bShut').onclick = async () => { await api('/api/shutdown', {}); document.body.innerHTML = '<p style="padding:20px">' + t('shut') + '</p>'; };
$('#modal').classList.add('hide'); boot();
RAC_EOF_3
chmod +x start.sh stop.sh
echo "[3/3] اختبار ذاتي على راوتر وهمي..."
node test/run-tests.js | tail -3
echo "جاهز. للتشغيل: bash ~/router-ai/start.sh ثم افتح http://localhost:8765 في كروم"
