/* Email: a small SMTP client (no dependencies), an optional Resend API transport, and the student onboarding email sequence.
   Configure with environment variables:
     SMTP_HOST, SMTP_PORT (465 = SSL, 587 = STARTTLS), SMTP_USER, SMTP_PASS, MAIL_FROM ("Finsang <info@finsang.in>")
   or RESEND_API_KEY (+ MAIL_FROM) if your host blocks SMTP. Nothing is stored in code. */
const net = require('net'), tls = require('tls'), crypto = require('crypto'), fs = require('fs'), path = require('path'), vm = require('vm');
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
/* partner companies: the website's saved list, else the built-in defaults (read from public/js/data.js so there is one source) */
let DEFP = null;
const defaultPartners = () => { if (!DEFP) { try { const ctx = {}; ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, '..', 'public', 'js', 'data.js'), 'utf8'), ctx);
  const O = (ctx.FS || {}).ORGS || {}; DEFP = Object.keys(O).map((k) => ({ id: k, ...O[k] })); } catch (e) { DEFP = []; } } return DEFP; };
const partners = () => { const ct = store.get('settings', 'content'), d = defaultPartners(), list = ct && Array.isArray(ct.partners) && ct.partners.length ? ct.partners : d;
  return list.map((p) => { const x = d.find((y) => y.id === p.id); return x && (!p.logo || !p.web) ? { ...p, logo: p.logo || x.logo, web: p.web || x.web || '' } : p; }).filter((p) => p.id !== 'finsang'); };
const EYEBROW = { welcome: 'Welcome aboard', profile: 'Your profile', learn: 'Start learning', week1: 'Week one', week2: 'Keep going', reset: 'Account security', test: 'Test email' };
/* Branded, email-safe HTML (tables and inline styles only): black and gold like the portal. A line "Label: https://link" becomes a gold button. */
function htmlOf(text, o = {}) {
  const site = store.get('settings', 'site') || {}, base = baseUrl(), F = 'Arial,Helvetica,sans-serif', S = 'Georgia,\'Times New Roman\',serif';
  const lines = String(text).split('\n');
  const blocks = String(text).split(/\n{2,}/);
  const btn = (label, url) => '<table role="presentation" cellpadding="0" cellspacing="0" style="margin:6px 0 22px"><tr><td style="background:#d4b36a;border-radius:3px"><a href="' + esc(url) + '" style="display:inline-block;padding:14px 30px;font:bold 14px ' + F + ';letter-spacing:1px;text-transform:uppercase;color:#11110f;text-decoration:none">' + esc(label) + ' &rarr;</a></td></tr></table>';
  const out = blocks.map((p) => {
    const ls = p.split('\n');
    if (ls.length === 2 && ls[1].trim() === 'Team Finsang' && /^(Warm regards|Regards|Thanks),?$/.test(ls[0])) return '<p style="margin:26px 0 0;font:15px/1.6 ' + F + ';color:#2a2924">' + esc(ls[0]) + '<br><b style="font:bold 17px ' + S + ';color:#9a7a2e">' + esc(ls[1]) + '</b></p>';
    let h = '', buf = [], items = [];
    const flushList = () => { if (items.length) h += '<table role="presentation" cellpadding="0" cellspacing="0" style="margin:0 0 20px;width:100%">' + items.map((l) => '<tr><td width="30" valign="top" style="padding:5px 0"><div style="width:20px;height:20px;border-radius:10px;background:#11110f;color:#d4b36a;font:bold 12px/20px ' + F + ';text-align:center">&#10003;</div></td><td style="padding:5px 0;font:15px/1.55 ' + F + ';color:#2a2924">' + linkify(esc(l)) + '</td></tr>').join('') + '</table>'; items = []; };
    const flush = () => { flushList(); if (buf.length) h += '<p style="margin:0 0 16px;font:15px/1.65 ' + F + ';color:#2a2924">' + buf.map((l) => linkify(esc(l))).join('<br>') + '</p>'; buf = []; };
    for (const l of ls) {
      if (l.startsWith('• ')) { if (buf.length) { const keep = items; items = []; flush(); items = keep; } items.push(l.slice(2)); continue; }
      if (items.length) flushList();
      const m = l.match(/^(.{2,40}?):\s*(https?:\/\/\S+)$/);
      if (m) { flush(); h += btn(m[1], m[2]); }
      else if (l.trim() === 'Team Finsang') { flush(); h += '<p style="margin:4px 0 0;font:bold 17px ' + S + ';color:#9a7a2e">Team Finsang</p>'; }
      else if (/^Your login email: /.test(l)) { flush(); h += '<table role="presentation" cellpadding="0" cellspacing="0" style="margin:0 0 18px;width:100%"><tr><td style="background:#faf6ea;border-left:4px solid #d4b36a;padding:12px 16px;font:14px ' + F + ';color:#2a2924"><span style="color:#6f6d66;font-size:12px;text-transform:uppercase;letter-spacing:1px">Your login email</span><br><b style="font-size:16px">' + esc(l.replace('Your login email: ', '')) + '</b></td></tr></table>'; }
      else buf.push(l);
    }
    flush();
    return h;
  }).join('');
  const F2 = F, base2 = base, ps = o.step === 'reset' ? [] : partners();
  const pcell = (p) => { const lg = p.logo && /^img\//.test(p.logo) ? '<img src="' + esc(base2) + '/' + esc(p.logo) + '" width="' + (p.wide ? 96 : 52) + '" height="52" alt="' + esc(p.short || p.name) + '" style="display:block;margin:0 auto 8px;border:0;object-fit:contain;background:#fff;border-radius:8px">'
      : '<div style="width:52px;height:52px;border-radius:26px;background:' + esc(/^#[0-9a-f]{6}$/i.test(p.color || '') ? p.color : '#9a7a2e') + ';color:#fff;font:bold 18px/52px ' + F2 + ';text-align:center;margin:0 auto 8px">' + esc(p.mono || (p.short || p.name || '?')[0]) + '</div>';
    return '<td width="33%" valign="top" align="center" style="padding:10px 6px">' + lg + '<div style="font:bold 13px ' + F2 + ';color:#11110f">' + esc(p.short || p.name) + '</div><div style="font:11px/1.4 ' + F2 + ';color:#6f6d66">' + esc(p.role || '') + '</div></td>'; };
  let prow = ''; for (let i = 0; i < ps.length; i += 3) prow += '<tr>' + ps.slice(i, i + 3).map(pcell).join('') + (ps.slice(i, i + 3).length < 3 ? '<td></td>'.repeat(3 - ps.slice(i, i + 3).length) : '') + '</tr>';
  const partnersHtml = ps.length ? '<tr><td style="background:#faf6ea;border-top:1px solid #eadfbf;padding:22px 28px 14px"><div style="font:bold 11px ' + F + ';letter-spacing:3px;text-transform:uppercase;color:#9a7a2e;text-align:center;margin-bottom:6px">Learn with our program partners</div><table role="presentation" width="100%" cellpadding="0" cellspacing="0">' + prow + '</table></td></tr>' : '';
  const title = o.title || '', eye = EYEBROW[o.step] || 'Finsang 360° Career Program', pre = esc(lines.find((l) => l.trim() && !/^Hi /.test(l)) || '');
  const contact = [site.email ? '<a href="mailto:' + esc(site.email) + '" style="color:#d4b36a;text-decoration:none">' + esc(site.email) + '</a>' : '', site.phone ? '<a href="tel:' + esc(String(site.phone).replace(/[^\d+]/g, '')) + '" style="color:#d4b36a;text-decoration:none">' + esc(site.phone) + '</a>' : ''].filter(Boolean).join(' &nbsp;&bull;&nbsp; ');
  return '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="color-scheme" content="light"></head>'
    + '<body style="margin:0;padding:0;background:#ece8da"><div style="display:none;max-height:0;overflow:hidden;opacity:0;color:#ece8da">' + pre + '</div>'
    + '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#ece8da"><tr><td align="center" style="padding:26px 12px">'
    + '<table role="presentation" width="600" cellpadding="0" cellspacing="0" style="width:100%;max-width:600px;background:#ffffff;border-radius:6px;overflow:hidden">'
    + '<tr><td style="background:#11110f;padding:20px 28px"><table role="presentation" cellpadding="0" cellspacing="0"><tr><td valign="middle"><img src="' + esc(base) + '/img/logo.png" width="46" height="46" alt="Finsang" style="display:block;border-radius:23px;border:0"></td><td valign="middle" style="padding-left:14px"><span style="font:bold 20px ' + S + ';color:#d4b36a;letter-spacing:.5px">Finsang 360°</span><br><span style="font:11px ' + F + ';color:#a9a79d;letter-spacing:2px;text-transform:uppercase">Together Grow</span></td></tr></table></td></tr>'
    + '<tr><td style="background:#1b1b18;border-top:3px solid #d4b36a;padding:34px 28px 32px"><div style="font:bold 11px ' + F + ';letter-spacing:3px;text-transform:uppercase;color:#d4b36a;margin-bottom:12px">&#9670; ' + esc(eye) + '</div>'
    + (title ? '<div style="font:bold 27px/1.25 ' + S + ';color:#ffffff">' + esc(title) + '</div>' : '') + '</td></tr>'
    + '<tr><td style="padding:30px 28px 10px">' + out + '</td></tr>'
    + '<tr><td style="padding:0 28px 26px"><table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr><td style="border-top:1px solid #e7e1cf;padding-top:16px;font:12px/1.6 ' + F + ';color:#6f6d66">Placement assistance is offered to help you but is not a guarantee of employment.</td></tr></table></td></tr>'
    + partnersHtml
    + '<tr><td style="background:#11110f;padding:22px 28px;font:12px/1.7 ' + F + ';color:#a9a79d"><b style="color:#d4b36a;font:bold 14px ' + S + '">Finsang India Digital Solution Pvt. Ltd.</b><br>' + (site.address ? esc(String(site.address).replace(/^Finsang India Digital Solution Pvt\. Ltd\.,?\s*/, '')) + '<br>' : '') + contact + '<br><span style="color:#77756c">You are receiving this because you joined the Finsang 360° Career Program.</span></td></tr>'
    + '</table></td></tr></table></body></html>';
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
      try { await sendNow({ to: r.to_email, name: r.to_name, subject: r.subject, text: r.body, html: htmlOf(r.body, { title: r.subject, step: r.step }) }); q("UPDATE mailq SET status='sent', sent_at=?, tries=tries+1, error='' WHERE id=?").run(Date.now(), r.id); }
      catch (e) { const t = r.tries + 1; q('UPDATE mailq SET tries=?, status=?, error=?, send_at=? WHERE id=?').run(t, t >= 3 ? 'failed' : 'queued', String(e.message).slice(0, 300), Date.now() + t * 300000, r.id); }
    }
  } finally { busy = false; }
}
/* admin button: bring failed/waiting-with-error emails forward and try again right now */
async function retryNow() { q("UPDATE mailq SET status='queued', tries=0, send_at=? WHERE status IN ('queued','failed') AND error<>''").run(Date.now()); await tick(); }
const start = () => { setInterval(() => tick().catch(() => {}), 60000).unref(); setTimeout(() => tick().catch(() => {}), 5000).unref(); };
const log = () => ({ pending: q("SELECT COUNT(*) n FROM mailq WHERE status='queued'").get().n,
  rows: q('SELECT id,to_email,to_name,step,subject,status,send_at,sent_at,error FROM mailq ORDER BY id DESC LIMIT 40').all() });

module.exports = { retryNow, defaultPartners, partners, configured, cfg, sendNow, onboard, tick, start, getSettings, DEFAULT_STEPS, htmlOf, vars, fill, log, enqueue };
