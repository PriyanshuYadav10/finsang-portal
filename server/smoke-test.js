/* Self-contained API smoke test: boots the app on a temp database and exercises the main flows and permission rules. */
const os = require('os'), path = require('path'), fs = require('fs');
/* Usage: `npm test` boots the Node app on a temp DB. `TEST_URL=http://127.0.0.1:8080 npm test` tests an already-running
   instance (e.g. the PHP edition installed with demo data and admin admin@test.dev / admin-password-1). */
const REMOTE = process.env.TEST_URL;
let app = null;
if (!REMOTE) {
  process.env.DATA_DIR = fs.mkdtempSync(path.join(os.tmpdir(), 'finsang-test-'));
  process.env.ADMIN_EMAIL = 'admin@test.dev'; process.env.ADMIN_PASSWORD = 'admin-password-1';
  app = require('./index');
  require('./seed').seedDemo();
}

let fails = 0;
const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; };
const jar = {};
let base;
const call = async (who, method, url, body) => {
  const r = await fetch(base + url, { method, headers: { 'content-type': 'application/json', cookie: jar[who] || '' }, body: body === undefined ? undefined : JSON.stringify(body) });
  const sc = r.headers.get('set-cookie'); if (sc) jar[who] = sc.split(';')[0];
  let d = {}; try { d = await r.json(); } catch {}
  return { s: r.status, d };
};

const server = REMOTE ? { close() {} } : app.listen(0);
const start = async () => {
  base = REMOTE ? REMOTE.replace(/\/$/, '') : 'http://127.0.0.1:' + server.address().port;
  try {
    ok((await call('anon', 'GET', '/api/bootstrap')).d.state.programs.length === 6, 'public bootstrap lists programs');
    ok((await call('admin', 'POST', '/api/login', { email: 'admin@test.dev', password: 'wrong' })).s === 401, 'bad password rejected');
    ok((await call('admin', 'POST', '/api/login', { email: 'admin@test.dev', password: 'admin-password-1' })).s === 200, 'admin login');

    const apply = await call('anon', 'POST', '/api/apply', { name: 'Smoke User', email: 'smoke@test.dev', phone: '9999999999', city: 'X', college: 'Y', qualification: 'BBA / MBA', year: '2026', program: 'digital-marketing', password: 'smoke-pass-1' });
    ok(apply.s === 200 && apply.d.id, 'public application accepted');
    ok((await call('smoke', 'POST', '/api/login', { email: 'smoke@test.dev', password: 'smoke-pass-1' })).s === 403, 'unapproved applicant cannot log in');
    ok((await call('admin', 'POST', `/api/admin/applications/${apply.d.id}/approve`, {})).s === 200, 'admin approves application');
    ok((await call('smoke', 'POST', '/api/login', { email: 'smoke@test.dev', password: 'smoke-pass-1' })).s === 200, 'approved student logs in');

    const sb = (await call('smoke', 'GET', '/api/bootstrap')).d;
    ok(sb.state.students.length === 1 && sb.state.applications.length === 0 && !JSON.stringify(sb).includes('passHash'), 'student only receives own data');
    ok((await call('smoke', 'POST', '/api/sync', { changes: { programs: { del: ['digital-marketing'] } } })).s === 403, 'student cannot delete programs');
    ok((await call('smoke', 'POST', '/api/sync', { changes: { certs: { upsert: [{ id: 'FSC-F', email: 'a' }] } } })).s === 403, 'student cannot forge certificates');
    ok((await call('smoke', 'GET', '/api/admin/backup')).s === 403, 'student cannot access admin API');
    ok((await call('smoke', 'POST', '/api/sync', { changes: { results: { upsert: [{ id: 'R9', email: 'other@x.dev', pid: 'digital-marketing', title: 'Q', score: 99, total: 5, date: '2026-01-01', mode: 'Practice' }] } } })).s === 200, 'student can record a quiz result');
    const res = (await call('smoke', 'GET', '/api/bootstrap')).d.state.results[0];
    ok(res.email === 'smoke@test.dev' && res.score === 5, 'result identity and score are enforced server-side');

    ok((await call('trainer', 'POST', '/api/login', { email: 'trainer@finsang.demo', password: 'trainer123' })).s === 200, 'trainer login');
    const tb = (await call('trainer', 'GET', '/api/bootstrap')).d.state;
    ok(tb.students.every((s) => ['software-development', 'ui-ux-designing'].includes(s.program)), 'trainer sees only assigned programs');
    ok((await call('trainer', 'POST', '/api/sync', { changes: { announcements: { upsert: [{ id: 'Z1', type: 'Program Update', title: 't', body: 'b', date: '2026-01-01', prog: 'digital-marketing' }] } } })).s === 403, 'trainer cannot post to a foreign program');

    const cert = await call('admin', 'POST', '/api/admin/certs', { email: 'vikram@sample.demo', score: 88 });
    ok(cert.s === 200 && /^FSC-\d{4}-\d{4}$/.test(cert.d.cert.id), 'admin issues certificate');
    ok((await fetch(base + '/api/verify/' + cert.d.cert.id)).status === 200, 'certificate verifies publicly');
    ok((await call('admin', 'POST', '/api/admin/certs', { email: 'vikram@sample.demo' })).s === 403, 'duplicate certificate blocked');

    const users = (await call('admin', 'GET', '/api/bootstrap')).d.state.users;
    const me = users.find((u) => u.email === 'admin@test.dev');
    ok((await call('admin', 'DELETE', '/api/admin/users/' + me.id)).s === 403, 'admin cannot delete own account');
    ok((await call('admin', 'POST', '/api/admin/users', { name: 'T2', email: 't2@test.dev', role: 'trainer', password: 'trainer-pass-2', programs: ['digital-marketing'] })).s === 200, 'admin creates trainer');
    ok((await call('admin', 'POST', '/api/sync', { changes: { programs: { del: ['software-development'] } } })).s === 403, 'program with students cannot be deleted');

    // student documents
    const upDoc = async (who, name, body) => { const r = await fetch(base + '/api/upload?kind=document&name=' + encodeURIComponent(name), { method: 'POST', headers: { cookie: jar[who] || '', 'content-type': 'application/octet-stream' }, body }); return { s: r.status, d: await r.json().catch(() => ({})) }; };
    const up1 = await upDoc('smoke', 'aadhaar.pdf', Buffer.from('%PDF-1.4 id'));
    ok(up1.s === 200 && up1.d.id, 'student uploads a document');
    ok((await upDoc('smoke', 'virus.exe', Buffer.from('x'))).s === 400, 'document upload rejects disallowed file types');
    ok((await upDoc('admin', 'a.pdf', Buffer.from('x'))).s === 403, 'only students can upload documents');
    ok((await upDoc('anon', 'a.pdf', Buffer.from('x'))).s === 401, 'anonymous document upload blocked');
    const doc = { id: 'DOCT1', type: 'ID proof', title: 'My Aadhaar', fileId: up1.d.id, status: 'Verified', note: 'x' };
    ok((await call('smoke', 'POST', '/api/sync', { changes: { documents: { upsert: [doc] } } })).s === 200, 'student saves the document record');
    const mine = (await call('smoke', 'GET', '/api/bootstrap')).d.state.documents;
    ok(mine.length === 1 && mine[0].status === 'Pending review' && mine[0].note === '' && mine[0].email === 'smoke@test.dev', 'status and identity are enforced server-side');
    ok((await call('smoke', 'POST', '/api/sync', { changes: { documents: { upsert: [{ id: 'DOCT2', type: 'ID proof', fileId: 'f'.repeat(24) }] } } })).s === 403, 'a document must point to the student\'s own uploaded file');
    ok((await call('trainer', 'GET', '/api/bootstrap')).d.state.documents.length === 0, 'trainers cannot see student documents');
    ok((await fetch(base + '/api/files/' + up1.d.id, { headers: { cookie: jar.trainer } })).status === 403, 'trainers cannot open document files');
    ok((await fetch(base + '/api/files/' + up1.d.id, { headers: { cookie: jar.smoke } })).status === 200 && (await fetch(base + '/api/files/' + up1.d.id, { headers: { cookie: jar.admin } })).status === 200, 'owner and admin can open the file');
    ok((await call('admin', 'GET', '/api/bootstrap')).d.state.documents.length === 1, 'admin sees the document');
    ok((await call('smoke', 'POST', '/api/sync', { changes: { documents: { upsert: [{ id: 'DOCT1', status: 'Verified' }] } } })).s === 200 && (await call('admin', 'GET', '/api/bootstrap')).d.state.documents[0].status === 'Pending review', 'student cannot verify their own document');
    ok((await call('admin', 'POST', '/api/sync', { changes: { documents: { upsert: [{ id: 'DOCT1', status: 'Verified', note: 'ok' }] } } })).s === 200, 'admin verifies the document');
    ok((await call('smoke', 'POST', '/api/sync', { changes: { documents: { del: ['DOCT1'] } } })).s === 403, 'verified documents cannot be deleted by the student');
    ok((await call('admin', 'POST', '/api/sync', { changes: { documents: { upsert: [{ id: 'DOCT1', status: 'Rejected', note: 'blurry' }] } } })).s === 200 && (await call('smoke', 'POST', '/api/sync', { changes: { documents: { del: ['DOCT1'] } } })).s === 200, 'rejected documents can be deleted by the student');
    ok((await fetch(base + '/api/files/' + up1.d.id, { headers: { cookie: jar.smoke } })).status === 404, 'deleting a document removes its file');

    // website content (CMS)
    const cmsBody = { content: { hero: { eyebrow: 'E', title: 'Hello world', highlight: 'Go', lead: 'L'.repeat(900) }, faqs: [['Q1?', 'A1'], ['', 'dropped'], ['Q2?', 'A2']],
      partners: [{ id: 'Acme Co!', name: 'Acme', color: 'red', contrib: ['x', '', 'y'] }, { id: 'ACMECO', name: 'dup' }], about: { cards: [{ icon: '🎯', h: 'Mission', p: 'p' }, { h: '' }] }, evil: { a: 1 } } };
    ok((await call('smoke', 'POST', '/api/sync', cmsBody)).s === 403, 'student cannot change website content');
    ok((await call('admin', 'POST', '/api/sync', cmsBody)).s === 200, 'admin saves website content');
    const pub = (await call('anon', 'GET', '/api/bootstrap')).d.state.content;
    ok(pub && pub.hero.title === 'Hello world' && pub.hero.lead.length === 600, 'content is public and long text is clamped');
    ok(pub.faqs.length === 2 && pub.partners.length === 1 && pub.partners[0].id === 'acmeco' && pub.partners[0].color === '#9a7a2e' && pub.partners[0].contrib.length === 2, 'FAQs/partners sanitised (empty dropped, ids slugged, bad colour reset)');
    ok(pub.about.cards.length === 1 && pub.evil === undefined, 'unknown keys dropped');
    ok((await call('admin', 'POST', '/api/sync', { content: {} })).s === 200 && Object.keys((await call('anon', 'GET', '/api/bootstrap')).d.state.content).join() === 'id', 'resetting content removes all overrides');

    // ---- HR / Teacher roles with per-user access
    ok((await call('smoke', 'POST', '/api/admin/users', { name: 'X', email: 'x@test.dev', role: 'hr', password: 'hr-password-1' })).s === 403, 'student cannot create users');
    ok((await call('admin', 'POST', '/api/admin/users', { name: 'Hira', email: 'hr@test.dev', role: 'hr', password: 'hr-password-1', perms: ['placement', 'inbox', 'bogus'] })).s === 200, 'admin creates an HR user with chosen access');
    ok((await call('hr', 'POST', '/api/login', { email: 'hr@test.dev', password: 'hr-password-1' })).d.me.role === 'hr', 'HR logs in');
    const hb = (await call('hr', 'GET', '/api/bootstrap')).d;
    ok(JSON.stringify(hb.me.perms) === JSON.stringify(['placement', 'inbox']) && hb.state.students.length === 0 && hb.state.applications.length === 0 && hb.state.users.length === 0, 'HR sees only the sections they were given, no staff list');
    ok((await call('hr', 'POST', '/api/sync', { changes: { jobs: { upsert: [{ id: 'JHR1', title: 'HR posted job', company: 'Acme', type: 'Job' }] } } })).s === 200, 'HR can write in an allowed section (placement)');
    ok((await call('hr', 'POST', '/api/sync', { changes: { announcements: { upsert: [{ id: 'NHR1', title: 'No access', body: 'x', type: 'General', date: '2026-01-01', prog: 'all' }] } } })).s === 403, 'HR cannot write in a section without access');
    ok((await call('hr', 'POST', '/api/sync', { content: { hero: { title: 'Hacked' } } })).s === 403 && (await call('hr', 'POST', '/api/sync', { site: { fee: 1 } })).s === 403, 'HR cannot change website content or settings without access');
    ok((await call('hr', 'POST', '/api/admin/students', { name: 'N', email: 'n@test.dev', program: 'digital-marketing', password: 'abcdefgh1' })).s === 403, 'HR cannot manage students without access');
    ok((await call('hr', 'GET', '/api/admin/backup')).s === 403 && (await call('hr', 'POST', '/api/admin/users', { name: 'X', email: 'x@test.dev', role: 'admin', password: 'hr-password-1' })).s === 403, 'HR can never use backup or manage users');
    const hrU = (await call('admin', 'GET', '/api/bootstrap')).d.state.users.find((u) => u.email === 'hr@test.dev');
    ok((await call('admin', 'PUT', '/api/admin/users/' + hrU.id, { perms: ['students', 'announcements'] })).s === 200, 'admin changes the HR access');
    const hb2 = (await call('hr', 'GET', '/api/bootstrap')).d;
    ok(hb2.state.students.length >= 1 && (await call('hr', 'POST', '/api/sync', { changes: { jobs: { upsert: [{ id: 'JHR2', title: 'Now blocked', company: 'A', type: 'Job' }] } } })).s === 403 && (await call('hr', 'POST', '/api/sync', { changes: { announcements: { upsert: [{ id: 'NHR2', title: 'Allowed now', body: 'x', type: 'General', date: '2026-01-01', prog: 'all' }] } } })).s === 200, 'access changes take effect immediately');
    ok((await call('admin', 'POST', '/api/admin/users', { name: 'Tia', email: 'tia@test.dev', role: 'trainer', password: 'tia-password-1', programs: ['digital-marketing'], perms: ['students'] })).s === 200 && (await call('tia', 'POST', '/api/login', { email: 'tia@test.dev', password: 'tia-password-1' })).s === 200, 'teacher with limited access logs in');
    const tiaB = (await call('tia', 'GET', '/api/bootstrap')).d;
    ok(JSON.stringify(tiaB.me.perms) === JSON.stringify(['students']) && tiaB.state.submissions.length === 0, 'teacher without assignments access gets no submissions');
    ok((await call('admin', 'PUT', '/api/admin/users/' + hrU.id, { role: 'trainer', programs: ['digital-marketing'] })).s === 200 && (await call('admin', 'GET', '/api/bootstrap')).d.state.users.find((u) => u.id === hrU.id).role === 'trainer', 'admin can switch a user to another role');

    // ---- emails: onboarding sequence + password reset through a fake SMTP server
    const sent = [];
    if (!REMOTE) {
      const net = require('net');
      const fake = net.createServer((sock) => {
        let st = 'cmd', data = ''; sock.write('220 fake\r\n'); let buf = '';
        sock.on('data', (d) => { buf += d.toString(); let i; while ((i = buf.indexOf('\r\n')) >= 0 && st !== 'data') { const l = buf.slice(0, i); buf = buf.slice(i + 2);
            if (/^EHLO/.test(l)) sock.write('250-fake\r\n250 AUTH LOGIN\r\n'); else if (l === 'AUTH LOGIN') { sock.write('334 VXNlcm5hbWU6\r\n'); st = 'u'; } else if (st === 'u') { sock.write('334 UGFzc3dvcmQ6\r\n'); st = 'p'; } else if (st === 'p') { sock.write('235 ok\r\n'); st = 'cmd'; }
            else if (/^MAIL FROM|^RCPT TO/.test(l)) sock.write('250 ok\r\n'); else if (l === 'DATA') { sock.write('354 go\r\n'); st = 'data'; data = ''; } else if (l === 'QUIT') sock.end(); }
          if (st === 'data') { const j = buf.indexOf('\r\n.\r\n'); if (j >= 0) { sent.push(buf.slice(0, j)); buf = buf.slice(j + 5); st = 'cmd'; sock.write('250 queued\r\n'); } } });
      });
      await new Promise((r) => fake.listen(0, '127.0.0.1', r));
      Object.assign(process.env, { SMTP_HOST: '127.0.0.1', SMTP_PORT: String(fake.address().port), SMTP_USER: 'mailer', SMTP_PASS: 'secret', MAIL_FROM: 'Finsang <info@test.dev>' });
    }
    const ms = await call('admin', 'GET', '/api/admin/mail');
    ok(ms.s === 200 && ms.d.settings.steps.length === 5 && ms.d.settings.steps[0].day === 0, 'admin can open the email sequence (5 default emails)');
    ok((await call('smoke', 'GET', '/api/admin/mail')).s === 403, 'students cannot open email settings');
    ok((await call('admin', 'PUT', '/api/admin/mail', { enabled: true, steps: [] })).s === 403, 'a sequence needs at least one email');
    if (!REMOTE) {
      ok(ms.d.configured === true, 'server reports that email is configured');
      ok((await call('admin', 'POST', '/api/admin/students', { name: 'Mina Onboard', email: 'mina@test.dev', program: 'digital-marketing', password: 'mina-pass-123' })).s === 200, 'admin onboards a student');
      for (let i = 0; i < 40 && !sent.some((x) => /^To: .*mina@test\.dev/m.test(x)); i++) await new Promise((r) => setTimeout(r, 250));
      const m1 = sent.find((x) => /^To: .*mina@test\.dev/m.test(x)) || '';
      ok(m1 && /^To: .*mina@test\.dev/m.test(m1) && /^From: Finsang <info@test\.dev>/m.test(m1) && /multipart\/alternative/.test(m1), 'welcome email is sent automatically (text + HTML)');
      const body1 = Buffer.from((m1.split('Content-Transfer-Encoding: base64\r\n\r\n')[1] || '').split('\r\n--')[0].replace(/\r\n/g, ''), 'base64').toString();
      ok(/Hi Mina,/.test(body1) && /Digital Marketing/.test(body1) && /login\.html/.test(body1), 'email is personalised with name, program and login link');
      const lg = (await call('admin', 'GET', '/api/admin/mail')).d;
      ok(lg.rows.filter((r) => r.to_email === 'mina@test.dev').length === 5 && lg.rows.filter((r) => r.to_email === 'mina@test.dev' && r.status === 'queued').length === 4, 'the other four emails are scheduled for later days');
      ok((await call('admin', 'POST', '/api/admin/mail/test', { to: 'owner@test.dev' })).s === 200 && sent.some((x) => /owner@test\.dev/.test(x)), 'test email can be sent to any address');
      const before = sent.length;
      await call('anon', 'POST', '/api/forgot', { email: 'mina@test.dev' });
      for (let i = 0; i < 40 && sent.length === before; i++) await new Promise((r) => setTimeout(r, 250));
      ok(sent.length > before && /Reset your Finsang password/.test(Buffer.from((sent[sent.length - 1].match(/Subject: =\?UTF-8\?B\?([^?]+)/) || [])[1] || '', 'base64').toString()), 'password reset link is emailed');
      ok((await call('admin', 'POST', '/api/admin/mail/run', {})).s === 200, 'admin can press send / retry now');
      const e2 = await call('admin', 'PUT', '/api/admin/mail', { enabled: true, steps: [{ id: 'a', day: 0, subject: 'Hello {first_name}', body: 'Hi {first_name}' }, { id: 'a', day: 400, subject: 'Later', body: 'x', cond: 'bogus' }, { subject: '', body: '' }] });
      ok(e2.s === 200 && e2.d.settings.steps.length === 2 && e2.d.settings.steps[1].day === 120 && e2.d.settings.steps[1].cond === '' && e2.d.settings.steps[0].id !== e2.d.settings.steps[1].id, 'saving the sequence cleans ids, delays and conditions');
    }

    // ---- attendance check in / out within 100 m of the centre
    const ci = (who, action, lat, lng, accuracy = 10) => call(who, 'POST', '/api/checkin', { action, lat, lng, accuracy });
    ok((await ci('smoke', 'in', 26.9124, 75.7873)).s === 400, 'check in is refused until the admin sets the centre');
    ok((await call('admin', 'POST', '/api/sync', { site: { fee: 19999, email: 'a@b.dev', phone: '1', address: 'x', applicationsOpen: true, attLat: 26.9124, attLng: 75.7873, attRadius: 100, attName: 'Jaipur centre' } })).s === 200, 'admin sets the attendance centre and radius');
    ok((await ci('anon', 'in', 26.9124, 75.7873)).s === 401, 'visitors cannot check in');
    const far = await ci('smoke', 'in', 26.9154, 75.7873);
    ok(far.s === 403 && far.d.dist > 300, 'check in is refused outside the radius (about ' + far.d.dist + ' m away)');
    ok((await ci('smoke', 'in', 26.9124, 75.7873, 900)).s === 400, 'a very inaccurate GPS reading is refused');
    ok((await ci('smoke', 'out', 26.9124, 75.7873)).s === 403, 'cannot check out before checking in');
    const near = await ci('smoke', 'in', 26.91285, 75.7873);
    ok(near.s === 200 && near.d.dist < 100 && near.d.rec.pid, 'check in works inside the radius (about ' + near.d.dist + ' m)');
    ok((await ci('smoke', 'in', 26.9124, 75.7873)).s === 403, 'cannot check in twice in a day');
    ok((await ci('smoke', 'out', 26.9124, 75.7873)).s === 200 && (await ci('smoke', 'out', 26.9124, 75.7873)).s === 403, 'check out works once');
    ok((await call('smoke', 'GET', '/api/bootstrap')).d.state.checkins.length === 1 && (await call('smoke', 'POST', '/api/sync', { changes: { checkins: { upsert: [{ id: 'x|2026-01-01', email: 'x', name: 'x' }] } } })).s === 403, 'a student sees only their own records and cannot write them directly');
    ok((await call('admin', 'GET', '/api/bootstrap')).d.state.checkins.length === 1, 'admin sees the check-ins');
    ok((await ci('admin', 'in', 26.9124, 75.7873)).s === 403 && (await ci('tia', 'in', 26.9124, 75.7873)).s === 403, 'admins, HR and teachers cannot check in (students only)');

    // ---- welcome sound
    const upAud = async (who, name) => { const r = await fetch(base + '/api/upload?kind=audio&name=' + encodeURIComponent(name), { method: 'POST', headers: { cookie: jar[who] || '', 'content-type': 'application/octet-stream' }, body: Buffer.alloc(5000, 3) }); return { s: r.status, d: await r.json().catch(() => ({})) }; };
    ok((await upAud('smoke', 'w.mp3')).s === 403 && (await upAud('anon', 'w.mp3')).s === 403, 'students and visitors cannot upload the welcome sound');
    ok((await upAud('admin', 'w.exe')).s === 400, 'only audio extensions accepted');
    const au = await upAud('admin', 'welcome.mp3');
    ok(au.s === 200 && /^[a-f0-9]{24}$/.test(au.d.id), 'admin uploads an mp3');
    const ar = await fetch(base + '/api/audio/' + au.d.id, { headers: { range: 'bytes=0-99' } });
    ok(ar.status === 206 && /audio\/mpeg/.test(ar.headers.get('content-type')), 'visitors can stream the welcome sound without logging in');
    ok((await fetch(base + '/api/audio/' + 'a'.repeat(24))).status === 404, 'the public sound route returns 404 for unknown ids');

    // ---- video file upload
    const upVid = async (who, name, body) => { const r = await fetch(base + '/api/upload?kind=video&name=' + encodeURIComponent(name), { method: 'POST', headers: { cookie: jar[who] || '', 'content-type': 'application/octet-stream' }, body }); return { s: r.status, d: await r.json().catch(() => ({})) }; };
    const vbuf = Buffer.alloc(300000, 7);
    ok((await upVid('smoke', 'a.mp4', vbuf)).s === 403 && (await upVid('anon', 'a.mp4', vbuf)).s === 401, 'students and visitors cannot upload videos');
    ok((await upVid('admin', 'a.exe', vbuf)).s === 400, 'non-video extensions rejected');
    const v1 = await upVid('admin', 'Lesson 1.mp4', vbuf);
    ok(v1.s === 200 && /^[a-f0-9]{24}$/.test(v1.d.id) && v1.d.size === 300000, 'admin uploads a video file');
    const vr = await fetch(base + '/api/files/' + v1.d.id, { headers: { cookie: jar.smoke, range: 'bytes=0-99' } });
    ok(vr.status === 206 && (await vr.arrayBuffer()).byteLength === 100 && /video\/mp4/.test(vr.headers.get('content-type')), 'a logged-in student can stream it (range request)');
    ok((await fetch(base + '/api/files/' + v1.d.id)).status === 401, 'logged-out visitors cannot watch it');
    const pg = (await call('admin', 'GET', '/api/bootstrap')).d.state.programs[0];
    const np = JSON.parse(JSON.stringify(pg)); np.modules[0].videos = (np.modules[0].videos || []).concat([{ id: 'VTEST1', title: 'Uploaded lesson', url: '', fileId: v1.d.id, fileName: 'Lesson 1.mp4', dur: 5, desc: '' }, { id: 'VTEST2', title: 'Bad ref', url: '', fileId: 'f'.repeat(24), dur: 5, desc: '' }]);
    ok((await call('admin', 'POST', '/api/sync', { changes: { programs: { upsert: [np] } } })).s === 200, 'lesson saved with the uploaded file');
    const vs = (await call('smoke', 'GET', '/api/bootstrap')).d.state.programs.flatMap(x => x.modules.flatMap(m => m.videos));
    ok(vs.some(v => v.id === 'VTEST1' && v.fileId === v1.d.id) && vs.find(v => v.id === 'VTEST2').fileId === '', 'file id kept for real uploads, fake ids dropped');
    np.modules[0].videos = np.modules[0].videos.filter(v => v.id !== 'VTEST1' && v.id !== 'VTEST2');
    await call('admin', 'POST', '/api/sync', { changes: { programs: { upsert: [np] } } });
    ok((await fetch(base + '/api/files/' + v1.d.id, { headers: { cookie: jar.admin } })).status === 404, 'removing the lesson deletes the orphaned video file');

    const png = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
    ok((await call('admin', 'POST', '/api/sync', { content: { partners: [{ id: 'finsang', name: 'Finsang', logo: 'img/logo.png' }, { id: 'newco', name: 'NewCo Ltd', web: 'newco.in', logo: png, wide: true, role: 'Hiring partner' }, { id: 'evil', name: 'Evil', logo: 'javascript:alert(1)' }] } })).s === 200, 'admin saves partner companies with a logo');
    const pc = (await call('anon', 'GET', '/api/bootstrap')).d.state.content.partners;
    ok(pc.length === 3 && pc[1].logo === png && pc[1].wide === true && pc[1].web === 'https://newco.in' && pc[2].logo === '' && pc[0].logo === 'img/logo.png', 'partner logos are kept only when they are real images (script URLs are dropped)');
    await call('admin', 'POST', '/api/sync', { content: {} });

    ok((await call('admin', 'POST', '/api/sync', { content: { stories: [{ name: 'Asha', city: 'Jaipur', track: 'Digital Marketing', role: 'Executive', quote: 'Great program' }, { name: '', quote: 'no name' }, { name: 'NoQuote', quote: '' }] } })).s === 200, 'admin saves student stories');
    const stz = (await call('anon', 'GET', '/api/bootstrap')).d.state.content.stories;
    ok(stz.length === 1 && stz[0].name === 'Asha' && stz[0].quote === 'Great program', 'stories without a name or quote are dropped');
    await call('admin', 'POST', '/api/sync', { content: {} });

    const formPost = await fetch(base + '/api/sync', { method: 'POST', headers: { 'content-type': 'text/plain', cookie: jar.admin }, body: '{}' });
    ok(formPost.status === 415, 'non-JSON state-changing request rejected');
    const nf = async (u) => (await fetch(base + u)).headers.get('content-type') !== 'application/javascript' && !(await (await fetch(base + u)).text()).includes('require(');
    ok((await nf('/server/index.js')) && (await nf('/data/finsang.db')) && (await nf('/_app/config.php')) && (await fetch(base + '/_app/config.php')).status !== 200, 'server code, config and database are not publicly served');

    /* SEO */
    const seoRb = await fetch(base + '/robots.txt'), seoRbt = await seoRb.text();
    ok(seoRb.status === 200 && /Sitemap: .*\/sitemap\.xml/.test(seoRbt) && /Disallow: \/api\//.test(seoRbt), 'robots.txt lists the sitemap and blocks /api/');
    const seoSm = await (await fetch(base + '/sitemap.xml')).text();
    ok(seoSm.includes('<urlset') && seoSm.includes('/programs/software-development') && seoSm.includes('/programs</loc>') && !seoSm.includes('admin'), 'sitemap.xml lists public pages and programs');
    const seoPg = await fetch(base + '/programs/software-development'), seoPgH = await seoPg.text();
    ok(seoPg.status === 200 && /<title>Software Development Course/.test(seoPgH) && seoPgH.includes('rel="canonical" href="') && seoPgH.includes('/programs/software-development"') && seoPgH.includes('"@type":"Course"') && seoPgH.includes('"priceCurrency":"INR"') && seoPgH.includes('<h1>Software Development Program</h1>') && /<base href="\/">/.test(seoPgH), 'program page is server-rendered with title, canonical, Course JSON-LD and crawler body');
    const seoHm = await (await fetch(base + '/')).text();
    ok(/<link rel="canonical" href="[^"]*\/">/.test(seoHm) && seoHm.includes('og:image') && seoHm.includes('EducationalOrganization') && !/3 months/.test(seoHm), 'home page has canonical, Open Graph and Organization schema');
    ok(/name="robots" content="noindex/.test(await (await fetch(base + '/admin-overview.html')).text()) && /name="robots" content="noindex/.test(await (await fetch(base + '/login.html')).text()), 'portal and login pages are noindex');
    const seoOld = await fetch(base + '/program.html?id=software-development', { redirect: 'manual' });
    ok(seoOld.status === 301 && seoOld.headers.get('location') === '/programs/software-development', 'old program.html?id= links redirect to the clean URL');
    const nf404 = await fetch(base + '/programs/does-not-exist'), nfh = await nf404.text();
    ok(nf404.status === 404 && /noindex/.test(nfh), 'unknown URLs return 404 with noindex');
    /* agent readiness */
    ok(/Content-Signal: search=yes/.test(seoRbt), 'robots.txt declares a Content-Signal');
    const llm = await fetch(base + '/llms.txt'), llmT = await llm.text();
    ok(llm.status === 200 && llmT.startsWith('# Finsang') && llmT.includes('/programs/software-development') && llmT.includes('sitemap.xml'), 'llms.txt summarises the site and links the programs');
    const mdr = await fetch(base + '/', { headers: { accept: 'text/markdown' } }), mdT = await mdr.text();
    ok(/text\/markdown/.test(mdr.headers.get('content-type')) && mdT.startsWith('# ') && mdT.includes('## Career tracks') && mdT.includes('](http'), 'Accept: text/markdown returns a Markdown page');
    const mdp = await fetch(base + '/programs/software-development', { headers: { accept: 'text/markdown' } });
    ok(/text\/markdown/.test(mdp.headers.get('content-type')) && (await mdp.text()).includes('## Skills you will learn'), 'program pages are available as Markdown');
    ok(/llms\.txt/.test((await fetch(base + '/')).headers.get('link') || ''), 'home page sends a Link header pointing at llms.txt');
    ok(/<h1>[^<]+<\/h1>/.test(seoHm) && seoHm.includes('data-seo') && seoHm.includes('href="/privacy"') && seoHm.includes('href="/terms"') && seoHm.includes('href="/contact"') && seoHm.includes('"sameAs"') && seoHm.includes('"ItemList"'), 'home raw HTML has one h1, readable text, legal/contact links, sameAs and ItemList schema');
  } catch (e) { console.error(e); fails++; }
  console.log(fails ? `\n${fails} FAILED` : '\nALL PASSED');
  server.close(); process.exit(fails ? 1 : 0);
};
if (REMOTE) start(); else server.on('listening', start);
