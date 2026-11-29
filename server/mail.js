/* Email: a small SMTP client (no dependencies), an optional Resend API transport, and the student onboarding email sequence.
   Configure with environment variables:
     SMTP_HOST, SMTP_PORT (465 = SSL, 587 = STARTTLS), SMTP_USER, SMTP_PASS, MAIL_FROM ("Finsang <info@finsang.in>")
   or RESEND_API_KEY (+ MAIL_FROM) if your host blocks SMTP. Nothing is stored in code. */
const net = require('net'), tls = require('tls'), crypto = require('crypto');
const { db, store, q } = require('./db');

db.exec(`CREATE TABLE IF NOT EXISTS mailq(
  id INTEGER PRIMARY KEY AUTOINCREMENT, to_email TEXT NOT NULL, to_name TEXT NOT NULL DEFAULT '', kind TEXT NOT NULL DEFAULT '',
  step TEXT NOT NULL DEFAULT '', subject TEXT NOT NULL, body TEXT NOT NULL, send_at INTEGER NOT NULL, sent_at INTEGER, tries INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'queued', error TEXT NOT NULL DEFAULT '');
CREATE INDEX IF NOT EXISTS mailq_due ON mailq(status, send_at);`);

const cfg = () => ({ host: process.env.SMTP_HOST || '', port: +process.env.SMTP_PORT || 465, user: process.env.SMTP_USER || '', pass: process.env.SMTP_PASS || '',
  from: process.env.MAIL_FROM || (process.env.SMTP_USER ? 'Finsang <' + process.env.SMTP_USER + '>' : ''), resend: process.env.RESEND_API_KEY || '' });
const configured = () => { const c = cfg(); return !!(c.from && (c.resend || (c.host && c.user && c.pass))); };
const clean = (s) => String(s == null ? '' : s).replace(/[\r\n]+/g, ' ').trim();
const addrOf = (s) => (String(s).match(/<([^>]+)>/) || [null, String(s)])[1].trim();
const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const b64 = (s) => Buffer.from(s, 'utf8').toString('base64');
const wrap76 = (s) => s.replace(/.{1,76}/g, '$&\r\n').trimEnd();

/* ---------- minimal SMTP client ---------- */
function smtpSend(c, from, to, data) {
  return new Promise((resolve, reject) => {
    let sock = c.port === 465 ? tls.connect({ host: c.host, port: c.port, servername: c.host }) : net.connect({ host: c.host, port: c.port });
    let buf = '', waiters = [], dead = false;
    const die = (e) => { if (dead) return; dead = true; try { sock.destroy(); } catch (x) {} waiters.splice(0).forEach((w) => w.rej(e)); reject(e); };
    const pump = () => { while (waiters.length) { const m = buf.match(/^(?:\d{3}-[^\n]*\n)*\d{3} [^\n]*\n/); if (!m) return; buf = buf.slice(m[0].length); waiters.shift().res({ code: +m[0].slice(0, 3), text: m[0] }); } };
    const attach = () => { sock.setTimeout(25000, () => die(new Error('SMTP timeout'))); sock.on('error', die); sock.on('data', (d) => { buf += d.toString('utf8').replace(/\r/g, ''); pump(); }); };
    attach();
    const reply = () => new Promise((res, rej) => { waiters.push({ res, rej }); pump(); });
    const cmd = async (line, ok) => { if (line !== null) sock.write(line + '\r\n'); const r = await reply(); if (!ok.includes(r.code)) throw new Error('SMTP ' + r.code + ': ' + r.text.trim().slice(0, 200)); return r; };
    (async () => {
      await cmd(null, [220]);
      let r = await cmd('EHLO finsang.local', [250]);
      if (c.port !== 465 && /STARTTLS/i.test(r.text)) {
        await cmd('STARTTLS', [220]);
        sock.removeAllListeners('data'); sock.removeAllListeners('error'); sock.setTimeout(0);
        sock = tls.connect({ socket: sock, servername: c.host }); buf = ''; attach();
        r = await cmd('EHLO finsang.local', [250]);
      }
      await cmd('AUTH LOGIN', [334]); await cmd(b64(c.user), [334]); await cmd(b64(c.pass), [235]);
      await cmd('MAIL FROM:<' + addrOf(from) + '>', [250]); await cmd('RCPT TO:<' + addrOf(to) + '>', [250, 251]);
      await cmd('DATA', [354]);
      sock.write(data.replace(/\r?\n/g, '\r\n').replace(/^\./gm, '..') + '\r\n.\r\n');
      await cmd(null, [250]);
      try { sock.write('QUIT\r\n'); sock.end(); } catch (x) {}
      dead = true; resolve();
    })().catch(die);
  });
}

function rawMessage(from, to, subject, text, html) {
  const bnd = 'fs' + crypto.randomBytes(12).toString('hex'), dom = (addrOf(from).split('@')[1] || 'finsang.local');
  return ['From: ' + clean(from), 'To: ' + clean(to), 'Subject: =?UTF-8?B?' + b64(clean(subject)) + '?=', 'Date: ' + new Date().toUTCString(), 'Message-ID: <' + crypto.randomBytes(12).toString('hex') + '@' + dom + '>',
    'MIME-Version: 1.0', 'Content-Type: multipart/alternative; boundary="' + bnd + '"', '',
    '--' + bnd, 'Content-Type: text/plain; charset=UTF-8', 'Content-Transfer-Encoding: base64', '', wrap76(b64(text)),
    '--' + bnd, 'Content-Type: text/html; charset=UTF-8', 'Content-Transfer-Encoding: base64', '', wrap76(b64(html)), '--' + bnd + '--', ''].join('\r\n');
}

async function sendNow({ to, name, subject, text, html }) {
  const c = cfg();
  if (!configured()) throw new Error('Email is not configured on the server.');
  const dest = name ? '"' + clean(name).replace(/"/g, '') + '" <' + clean(to) + '>' : clean(to);
  if (c.resend) {
    const r = await fetch('https://api.resend.com/emails', { method: 'POST', headers: { Authorization: 'Bearer ' + c.resend, 'Content-Type': 'application/json' },
      body: JSON.stringify({ from: c.from, to: [dest], subject: clean(subject), text, html }) });
    if (!r.ok) throw new Error('Resend ' + r.status + ': ' + (await r.text()).slice(0, 160));
    return;
  }
  await smtpSend(c, c.from, to, rawMessage(c.from, dest, subject, text, html));
}

/* ---------- templates ---------- */
const DEFAULT_STEPS = [
  { id: 'welcome', day: 0, cond: '', on: true, subject: 'Welcome to Finsang 360°, {first_name}!',
    body: 'Hi {first_name},\n\nWelcome to the Finsang 360° Career Program. Your student account is ready and you are enrolled in {program}.\n\nLog in here: {login_url}\nYour login email: {email}\n\nUse the password you chose when you applied. If you were added by the admissions team, use the password they shared, or choose a new one with "Forgot password" on the login page.\n\nWhat to do first:\n• Log in and open your dashboard\n• Complete your profile and upload your documents\n• Start your first lesson\n\nIf you need help, write to {support_email} or call {support_phone}.\n\nWarm regards,\nTeam Finsang' },
  { id: 'profile', day: 1, cond: 'profile', on: true, subject: 'Complete your Finsang profile, {first_name}',
    body: 'Hi {first_name},\n\nA quick reminder to complete your profile. It takes about two minutes. Please upload:\n• ID proof\n• A recent photograph\n• Your marksheets\n• Your resume\n\nOpen My Profile: {login_url}\n\nA complete profile helps us support you with your certificate and placement assistance.\n\nTeam Finsang' },
  { id: 'learn', day: 3, cond: 'learning', on: true, subject: 'Start your first lesson, {first_name}',
    body: 'Hi {first_name},\n\nYour {program} track is waiting. Small steps every day add up: open your first video lesson, finish one module and take the practice quiz.\n\nContinue learning: {login_url}\n\nStuck on something? Reply to this email and we will help.\n\nTeam Finsang' },
  { id: 'week1', day: 7, cond: '', on: true, subject: 'Your first week at Finsang: assignments and attendance',
    body: 'Hi {first_name},\n\nYou have been with us for a week. A few things to keep in mind:\n• Submit your assignments before the due dates\n• Check in and check out when you attend at the centre\n• Take the practice assessments to track your progress\n\nOpen your dashboard: {login_url}\n\nTeam Finsang' },
  { id: 'week2', day: 14, cond: '', on: true, subject: 'Keep going: your certificate and career support',
    body: 'Hi {first_name},\n\nTwo weeks in. Keep your learning progress and assessment scores on track to become eligible for your Finsang certificate, and watch the Placement section for career opportunities from our partners.\n\nPlacement assistance is offered to help you, but it is not a guarantee of employment.\n\nDashboard: {login_url}\n\nTeam Finsang' }
];
const getSettings = () => { const s = store.get('settings', 'mail'); return { enabled: s ? s.enabled !== false : true, steps: (s && Array.isArray(s.steps) && s.steps.length ? s.steps : DEFAULT_STEPS) }; };

const baseUrl = () => process.env.BASE_URL || ('http://localhost:' + (process.env.PORT || 3000));
function vars(email, name, program) {
  const site = store.get('settings', 'site') || {}, p = program && store.get('programs', program);
  return { name: name || '', first_name: String(name || 'there').split(' ')[0], email, program: p ? p.name : (program || 'your track'), login_url: baseUrl() + '/login.html',
    support_email: site.email || 'info@finsang.in', support_phone: site.phone || '' };
}
const fill = (t, v) => String(t).replace(/\{(\w+)\}/g, (m, k) => (k in v ? v[k] : m));
function htmlOf(text) {
  const paras = String(text).split(/\n{2,}/).map((p) => {
    const lines = p.split('\n');
    if (lines.every((l) => l.startsWith('• '))) return '<ul style="margin:0 0 16px;padding-left:20px">' + lines.map((l) => '<li style="margin:4px 0">' + linkify(esc(l.slice(2))) + '</li>').join('') + '</ul>';
    return '<p style="margin:0 0 16px">' + lines.map((l) => linkify(esc(l))).join('<br>') + '</p>';
  }).join('');
  return '<!doctype html><html><body style="margin:0;background:#f5f4ef;font-family:Arial,Helvetica,sans-serif;color:#11110f"><div style="max-width:600px;margin:0 auto;padding:24px 12px"><div style="background:#11110f;padding:18px 24px;border-bottom:3px solid #d4b36a"><span style="color:#d4b36a;font-size:20px;font-weight:bold;letter-spacing:.5px">Finsang 360°</span></div><div style="background:#fff;padding:28px 24px;font-size:15px;line-height:1.6">' + paras + '</div><div style="padding:14px 24px;font-size:12px;color:#6f6d66">You are receiving this because you joined the Finsang 360° Career Program.</div></div></body></html>';
}
const linkify = (s) => s.replace(/(https?:\/\/[^\s<]+)/g, '<a href="$1" style="color:#9a7a2e">$1</a>');

/* ---------- queue ---------- */
function enqueue(to, name, kind, step, subject, body, whenMs) {
  q('INSERT INTO mailq(to_email,to_name,kind,step,subject,body,send_at) VALUES(?,?,?,?,?,?,?)').run(clean(to).toLowerCase(), clean(name), kind, step, subject, body, whenMs);
}
/* queue the whole onboarding sequence for a new student (the first email goes out within a minute) */
function onboard(student) {
  const s = getSettings(); if (!s.enabled || !student || !student.email) return 0;
  const v = vars(student.email, student.name, student.program), now = Date.now();
  q("DELETE FROM mailq WHERE to_email=? AND kind='onboard' AND status='queued'").run(student.email.toLowerCase());
  let n = 0;
  for (const st of s.steps.filter((x) => x.on !== false)) { enqueue(student.email, student.name, 'onboard', st.id, fill(st.subject, v), fill(st.body, v), now + Math.max(0, +st.day || 0) * 86400000); n++; }
  setTimeout(() => tick().catch(() => {}), 1500);
  return n;
}
const profileDone = (email) => { const need = ['ID proof', 'Photograph', 'Resume / CV']; const d = store.all('documents').filter((x) => x.email === email && x.status !== 'Rejected'); return need.every((t) => d.some((x) => x.type === t)); };
const learning = (email) => { const w = store.get('watched', email); return !!(w && w.map && Object.keys(w.map).length); };
let busy = false;
async function tick() {
  if (busy || !configured()) return; busy = true;
  try {
    const rows = q("SELECT * FROM mailq WHERE status='queued' AND send_at<=? AND tries<3 ORDER BY send_at LIMIT 10").all(Date.now());
    for (const r of rows) {
      const st = getSettings().steps.find((x) => x.id === r.step);
      if (r.kind === 'onboard' && st && ((st.cond === 'profile' && profileDone(r.to_email)) || (st.cond === 'learning' && learning(r.to_email)))) { q("UPDATE mailq SET status='skipped', error='Already done' WHERE id=?").run(r.id); continue; }
      try { await sendNow({ to: r.to_email, name: r.to_name, subject: r.subject, text: r.body, html: htmlOf(r.body) }); q("UPDATE mailq SET status='sent', sent_at=?, tries=tries+1, error='' WHERE id=?").run(Date.now(), r.id); }
      catch (e) { const t = r.tries + 1; q('UPDATE mailq SET tries=?, status=?, error=?, send_at=? WHERE id=?').run(t, t >= 3 ? 'failed' : 'queued', String(e.message).slice(0, 300), Date.now() + t * 300000, r.id); }
    }
  } finally { busy = false; }
}
const start = () => { setInterval(() => tick().catch(() => {}), 60000).unref(); setTimeout(() => tick().catch(() => {}), 5000).unref(); };
const log = () => ({ pending: q("SELECT COUNT(*) n FROM mailq WHERE status='queued'").get().n,
  rows: q('SELECT id,to_email,to_name,step,subject,status,send_at,sent_at,error FROM mailq ORDER BY id DESC LIMIT 40').all() });

module.exports = { configured, cfg, sendNow, onboard, tick, start, getSettings, DEFAULT_STEPS, htmlOf, vars, fill, log, enqueue };
