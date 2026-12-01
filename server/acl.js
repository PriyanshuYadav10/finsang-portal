/* Role-based access rules for the document collections.
   The browser keeps a local copy of the data it is allowed to see and syncs changes back through /api/sync;
   every change is re-validated here, so the client is never trusted. */
const { store, q } = require('./db');
const DOC_TYPES = ['ID proof', 'Photograph', '10th marksheet', '12th marksheet', 'Graduation / diploma marksheet', 'Resume / CV', 'Other document'];

const COLLS = ['programs', 'students', 'applications', 'submissions', 'results', 'certs', 'jobApps', 'interviews',
  'attendanceLog', 'jobs', 'announcements', 'employers', 'messages', 'documents', 'checkins'];

/* ---------- staff roles and per-user access ----------
   admin: everything. hr: the admin console, limited to the sections the admin ticked. trainer (shown as Teacher): the mentor
   panel, limited to the ticked sections and assigned programs. student: own data only. */
const SECTIONS = {
  hr: ['students', 'programs', 'assessments', 'certificates', 'placement', 'announcements', 'inbox', 'attendance', 'website', 'reports', 'settings'],
  trainer: ['students', 'content', 'assignments', 'assessments', 'attendance']
};
const DEFAULT_PERMS = { hr: ['students', 'placement', 'announcements', 'inbox', 'attendance', 'reports'], trainer: SECTIONS.trainer.slice() };
const ROLES = ['admin', 'hr', 'trainer', 'student'];
const cleanPerms = (role, v) => (SECTIONS[role] && Array.isArray(v) ? SECTIONS[role].filter((k) => v.includes(k)) : null);
const effPerms = (u) => (!u ? [] : u.role === 'admin' ? ['*'] : (SECTIONS[u.role] ? (Array.isArray(u.perms) ? cleanPerms(u.role, u.perms) : DEFAULT_PERMS[u.role]) : []));
const can = (u, k) => { const p = effPerms(u); return p.includes('*') || p.includes(k); };
/* which console section controls each collection (hr) */
const COLL_PERM = { students: 'students', applications: 'students', documents: 'students', attendanceLog: 'students', submissions: 'assessments', results: 'assessments',
  certs: 'certificates', jobs: 'placement', jobApps: 'placement', interviews: 'placement', employers: 'placement', announcements: 'announcements', messages: 'inbox', programs: 'programs', checkins: 'attendance' };
const hrCan = (u, coll, write) => can(u, COLL_PERM[coll]) || (!write && (can(u, 'reports') || ['programs', 'jobs', 'announcements'].includes(coll)));

class Deny extends Error {}
const deny = (m) => { throw new Deny(m); };
const clone = (o) => JSON.parse(JSON.stringify(o));
const str = (v, max = 5000) => String(v == null ? '' : v).slice(0, max);
const num = (v, d = 0) => (Number.isFinite(+v) ? +v : d);
const arr = (v) => (Array.isArray(v) ? v : []);
const slug = /^[a-z0-9][a-z0-9-]{1,60}$/;
const inProg = (u, pid) => arr(u.programs).includes(pid);
const studentOf = (email) => store.all('students').find((s) => s.email === email);

/* ---------- read filters ---------- */
function canRead(user, coll, d) {
  if (!user) return coll === 'programs' && d.published !== false;
  if (user.role === 'admin') return true;
  if (user.role === 'hr') return hrCan(user, coll, false);
  if (user.role === 'trainer') {
    if (['programs', 'jobs', 'announcements'].includes(coll)) return true;
    if (coll === 'students') return inProg(user, d.program) && (can(user, 'students') || can(user, 'attendance') || can(user, 'assignments') || can(user, 'assessments'));
    if (coll === 'submissions') return inProg(user, d.pid) && (can(user, 'assignments') || can(user, 'assessments'));
    if (coll === 'results') return inProg(user, d.pid) && can(user, 'assessments');
    if (coll === 'attendanceLog') return inProg(user, d.pid) && can(user, 'attendance');
    if (coll === 'checkins') return d.email === user.email || (inProg(user, d.pid) && can(user, 'attendance'));
    return false;
  }
  // student
  if (coll === 'programs') return d.published !== false;
  if (['jobs', 'announcements'].includes(coll)) return true;
  if (['students', 'submissions', 'results', 'jobApps', 'interviews', 'certs', 'documents', 'checkins'].includes(coll)) return d.email === user.email;
  return false;
}
function outbound(coll, d) {
  if (coll === 'applications') { const { passHash, ...rest } = d; return rest; }
  return d;
}

/* ---------- program validation ---------- */
const PROG_LISTS = ['skills', 'careers', 'topics', 'outcomes', 'assess', 'eligibility'];
function cleanProgram(p, old) {
  if (!slug.test(str(p.id, 80))) deny('Program id must be lowercase letters, numbers and dashes.');
  if (old && old.id !== p.id) deny('Program id cannot change.');
  const o = {
    id: p.id, name: str(p.name, 160), icon: str(p.icon || '🎓', 8), color: str(p.color || '#e8eefe', 20),
    cat: str(p.cat, 60), months: Math.max(1, Math.min(24, num(p.months, 3))), mode: str(p.mode, 30),
    partner: str(p.partner || 'finsang', 30), mentor: str(p.mentor, 120), short: str(p.short, 600),
    overview: str(p.overview, 4000), live: str(p.live, 3000), published: p.published !== false, order: num(p.order, 0)
  };
  if (!o.name) deny('Program name is required.');
  for (const k of PROG_LISTS) o[k] = arr(p[k]).map((x) => str(x, 300)).filter(Boolean);
  o.roadmap = arr(p.roadmap).map((m) => arr(m).map((x) => str(x, 300)).filter(Boolean));
  o.links = arr(p.links).map((l) => [str(l[0], 200), str(l[1], 500)]).filter((l) => l[0] && /^https?:\/\//i.test(l[1]));
  o.faqs = arr(p.faqs).map((l) => [str(l[0], 300), str(l[1], 1500)]).filter((l) => l[0]);
  Object.assign(o, cleanContent(p));
  return o;
}
function cleanContent(p) {
  const ids = new Set();
  const vfile = (id) => { id = str(id, 80); return /^[a-f0-9]{24}$/.test(id) && q('SELECT 1 FROM files WHERE id=? AND kind=?').get(id, 'video') ? id : ''; };
  const uniq = (x) => { x = str(x, 80); if (!x || ids.has(x)) deny('Content items need unique ids.'); ids.add(x); return x; };
  const url = (u) => { u = str(u, 800); return u === '' || /^https?:\/\//i.test(u) ? u : ''; };
  return {
    modules: arr(p.modules).map((m) => ({
      id: uniq(m.id), title: str(m.title, 200),
      videos: arr(m.videos).map((v) => ({ id: uniq(v.id), title: str(v.title, 200), url: url(v.url), fileId: vfile(v.fileId), fileName: str(v.fileName, 200), dur: Math.max(1, num(v.dur, 10)), desc: str(v.desc, 1000) })),
      docs: arr(m.docs).map((d) => ({ id: uniq(d.id), title: str(d.title, 200), type: ['PDF', 'PPT', 'DOC', 'ZIP', 'LINK'].includes(d.type) ? d.type : 'PDF', fileId: str(d.fileId, 80), url: url(d.url) }))
    })),
    assignments: arr(p.assignments).map((a) => ({ id: uniq(a.id), title: str(a.title, 200), desc: str(a.desc, 3000), due: str(a.due, 10), marks: Math.max(1, num(a.marks, 25)), fileId: str(a.fileId, 80) })),
    quiz: arr(p.quiz).map((x) => {
      const opts = arr(x.opts).map((o) => str(o, 300)); const a = num(x.a, 0);
      if (opts.length < 2 || a < 0 || a >= opts.length) deny('Each MCQ needs 2+ options and a valid correct answer.');
      return { id: uniq(x.id), mid: str(x.mid, 80), q: str(x.q, 1000), opts, a };
    }),
    papers: arr(p.papers).map((x) => ({ id: uniq(x.id), title: str(x.title, 200), type: str(x.type, 40), q: Math.max(1, num(x.q, 20)), mins: Math.max(1, num(x.mins, 30)), fileId: str(x.fileId, 80) }))
  };
}

/* ---------- write rules: return the sanitised doc to store ---------- */
const WRITERS = {
  admin: {
    programs: (nd, od) => cleanProgram(nd, od),
    students: (nd, od) => {
      if (!od) deny('Create students from the Students page.');
      return { ...od, ...pick(nd, ['name', 'city', 'college', 'program', 'status', 'attendance', 'progress', 'score', 'feeStatus', 'feeRef', 'phone']),
        attendance: clamp(num(nd.attendance, od.attendance)), email: od.email, id: od.id };
    },
    applications: (nd, od) => {
      if (!od) deny('Applications are created by applicants only.');
      if (!['Pending', 'Under Review', 'Approved', 'Rejected'].includes(nd.status)) deny('Invalid status.');
      if (nd.status === 'Approved' && od.status !== 'Approved') deny('Use the Approve action to create the account.');
      return { ...od, status: nd.status, reason: str(nd.reason, 500), notes: str(nd.notes, 1000) };
    },
    submissions: (nd, od) => { if (!od) deny('Not allowed.'); return { ...od, marks: nd.marks == null ? null : num(nd.marks), feedback: str(nd.feedback, 3000), status: nd.status === 'Evaluated' ? 'Evaluated' : 'Submitted' }; },
    results: (nd, od) => { if (od) deny('Results are immutable.'); return nd; },
    certs: (nd, od) => { if (!od) deny('Use the Generate action.'); return od; },
    jobApps: (nd, od) => { if (!od) deny('Not allowed.'); return { ...od, status: str(nd.status, 40) }; },
    interviews: (nd) => ({ id: str(nd.id, 40), email: str(nd.email, 200), jobId: str(nd.jobId, 40), date: str(nd.date, 10), time: str(nd.time, 20), mode: str(nd.mode, 30) }),
    attendanceLog: (nd) => ({ id: str(nd.id, 40), pid: str(nd.pid, 80), date: str(nd.date, 10), present: arr(nd.present).map(String), absent: arr(nd.absent).map(String) }),
    jobs: (nd) => {
      const j = { id: str(nd.id, 40), title: str(nd.title, 200), company: str(nd.company, 200), org: str(nd.org || 'finsang', 30), type: nd.type === 'Internship' ? 'Internship' : 'Job',
        loc: str(nd.loc, 200), prog: str(nd.prog || 'any', 80), min: clamp(num(nd.min, 60)), desc: str(nd.desc, 3000), elig: arr(nd.elig).map((x) => str(x, 300)).filter(Boolean) };
      if (!j.title) deny('Job title is required.'); return j;
    },
    announcements: (nd, od) => {
      const a = { id: str(nd.id, 40), type: str(nd.type, 40), title: str(nd.title, 200), body: str(nd.body, 3000), date: str(nd.date, 10), prog: str(nd.prog || 'all', 80), by: od ? od.by : 'admin' };
      if (!a.title) deny('Title is required.'); return a;
    },
    employers: (nd) => ({ id: str(nd.id, 40), name: str(nd.name, 200), contact: str(nd.contact, 200), phone: str(nd.phone, 40), notes: str(nd.notes, 1000) }),
    messages: (nd, od) => { if (!od) deny('Not allowed.'); return { ...od, read: !!nd.read }; },
    documents: (nd, od) => {
      if (!od) deny('Documents are uploaded by students.');
      if (!['Pending review', 'Verified', 'Rejected'].includes(nd.status)) deny('Invalid status.');
      return { ...od, status: nd.status, note: str(nd.note, 300) };
    }
  },
  trainer: {
    programs: (nd, od, u) => {
      if (!od || !inProg(u, od.id)) deny('You can only edit your assigned programs.');
      return { ...od, ...cleanContent(nd), links: cleanProgram({ ...od, links: nd.links }, od).links };
    },
    submissions: (nd, od, u) => {
      if (!od || !inProg(u, od.pid)) deny('Not your student.');
      return { ...od, marks: nd.marks == null ? null : num(nd.marks), feedback: str(nd.feedback, 3000), status: nd.status === 'Evaluated' ? 'Evaluated' : od.status };
    },
    students: (nd, od, u) => {
      if (!od || !inProg(u, od.program)) deny('Not your student.');
      return { ...od, attendance: clamp(num(nd.attendance, od.attendance)) };
    },
    attendanceLog: (nd, od, u) => {
      if (od) deny('Attendance records cannot be edited.');
      if (!inProg(u, nd.pid)) deny('Not your program.');
      return { id: str(nd.id, 40), pid: nd.pid, date: str(nd.date, 10), present: arr(nd.present).map(String), absent: arr(nd.absent).map(String) };
    },
    announcements: (nd, od, u) => {
      if (od) deny('Only admins can edit announcements.');
      if (nd.prog !== 'all' && !inProg(u, nd.prog)) deny('Not your program.');
      return { id: str(nd.id, 40), type: str(nd.type, 40), title: str(nd.title, 200), body: str(nd.body, 3000), date: str(nd.date, 10), prog: str(nd.prog, 80), by: u.email };
    }
  },
  student: {
    submissions: (nd, od, u) => {
      const me = studentOf(u.email); if (!me) deny('No enrollment.');
      if (od && (od.email !== u.email || od.status === 'Evaluated')) deny('Cannot change this submission.');
      const prog = store.get('programs', me.program);
      const a = prog && arr(prog.assignments).find((x) => x.id === nd.aid);
      if (!a) deny('Unknown assignment.');
      return { id: str(nd.id, 40), email: u.email, name: u.name, pid: me.program, aid: a.id, title: a.title, link: /^https?:\/\//i.test(nd.link) ? str(nd.link, 800) : '',
        file: str(nd.file, 200), fileId: str(nd.fileId, 80), note: str(nd.note, 2000), date: str(nd.date, 10), status: 'Submitted', marks: null, feedback: '' };
    },
    results: (nd, od, u) => {
      if (od) deny('Results are immutable.');
      const total = Math.max(1, num(nd.total, 1)), score = Math.max(0, Math.min(total, num(nd.score, 0)));
      return { id: str(nd.id, 40), email: u.email, pid: str(nd.pid, 80), title: str(nd.title, 200), score, total, date: str(nd.date, 10), mode: str(nd.mode, 20) };
    },
    jobApps: (nd, od, u) => {
      if (od) deny('Cannot change an application.');
      if (!store.get('jobs', nd.jobId)) deny('Unknown job.');
      if (store.all('jobApps').some((a) => a.email === u.email && a.jobId === nd.jobId)) deny('Already applied.');
      return { id: str(nd.id, 40), email: u.email, name: u.name, jobId: nd.jobId, date: str(nd.date, 10), status: 'Applied' };
    },
    documents: (nd, od, u) => {
      if (od) {
        if (od.email !== u.email) deny('Not allowed.');
        if (od.status === 'Verified') deny('Verified documents cannot be changed.');
        return { ...od, title: str(nd.title, 120) };
      }
      if (!studentOf(u.email)) deny('No enrollment.');
      if (!DOC_TYPES.includes(nd.type)) deny('Choose a document type.');
      const f = q('SELECT * FROM files WHERE id=?').get(str(nd.fileId, 80));
      if (!f || f.kind !== 'document' || f.owner !== u.email) deny('Upload the file first.');
      if (store.all('documents').filter((d) => d.email === u.email).length >= 30) deny('You can keep up to 30 documents.');
      return { id: str(nd.id, 40), email: u.email, name: u.name, type: nd.type, title: str(nd.title, 120) || f.name, fileId: f.id, fileName: f.name, size: f.size, date: str(nd.date, 10), status: 'Pending review', note: '' };
    },
    students: (nd, od, u) => {
      if (!od || od.email !== u.email) deny('Not allowed.');
      if (!store.get('programs', nd.program)) deny('Unknown program.');
      return { ...od, program: nd.program, resume: str(nd.resume, 200), resumeId: str(nd.resumeId, 80) };
    }
  }
};
const clamp = (n) => Math.max(0, Math.min(100, n));
const pick = (o, ks) => Object.fromEntries(ks.filter((k) => k in o).map((k) => [k, typeof o[k] === 'string' ? str(o[k], 300) : o[k]]));

function validateWrite(user, coll, nd, od) {
  if (!user) deny('Not logged in.');
  if (!COLLS.includes(coll)) deny('Unknown collection.');
  const hr = user.role === 'hr';
  const w = WRITERS[hr ? 'admin' : user.role] && WRITERS[hr ? 'admin' : user.role][coll];
  if (!w) deny('You are not allowed to change ' + coll + '.');
  if (hr && !hrCan(user, coll, true)) deny('You do not have access to change ' + coll + '.');
  if (user.role === 'trainer') {
    const need = { programs: ['content', 'assignments', 'assessments'], submissions: ['assignments', 'assessments'], students: ['attendance'], attendanceLog: ['attendance'] }[coll];
    if (need && !need.some((k) => can(user, k))) deny('You do not have access to this section.');
  }
  if (!nd || typeof nd !== 'object' || !nd.id) deny('Invalid record.');
  if (od && !(user.role === 'admin' || hr || canRead(user, coll, od))) deny('Not allowed.');
  return w(clone(nd), od, user);
}

function validateDelete(user, coll, od) {
  if (!od) return;
  if (user.role === 'student' && coll === 'documents') {
    if (od.email !== user.email) deny('Not allowed.');
    if (od.status === 'Verified') deny('Verified documents cannot be deleted.');
    return;
  }
  if (user.role === 'hr' ? !hrCan(user, coll, true) : user.role !== 'admin') deny('Only admins can delete records.');
  if (coll === 'programs') {
    if (store.all('students').some((s) => s.program === od.id)) deny('Cannot delete a program that has enrolled students. Move them first or unpublish it.');
  }
  if (coll === 'students') deny('Delete students from the Students page.');
  if (coll === 'applications' || coll === 'jobs' || coll === 'announcements' || coll === 'messages' || coll === 'employers' ||
      coll === 'certs' || coll === 'documents' || coll === 'jobApps' || coll === 'interviews' || coll === 'submissions' || coll === 'results' || coll === 'attendanceLog' || coll === 'programs' || coll === 'checkins') return;
  deny('Not allowed.');
}


/* ---------- editable website content (home, about, pricing, partners, FAQs, contact, legal, footer) ----------
   Stored as one document (settings/content). Only the sections present in the input are kept, so an admin can
   "reset" a section by omitting it; the public site falls back to its built-in defaults for missing sections. */
function cleanSiteContent(c) {
  c = c && typeof c === 'object' && !Array.isArray(c) ? c : {};
  const t = (v, m) => str(v, m).trim();
  const lst = (v, n, m) => arr(v).slice(0, n).map((x) => t(x, m)).filter(Boolean);
  const pairs = (v, n, a, b) => arr(v).slice(0, n).map((x) => [t(arr(x)[0], a), t(arr(x)[1], b)]).filter((x) => x[0]);
  const o = {};
  if (c.welcome && typeof c.welcome === 'object') o.welcome = { enabled: c.welcome.enabled !== false, fileId: /^[a-f0-9]{24}$/.test(c.welcome.fileId || '') ? c.welcome.fileId : '', fileName: t(c.welcome.fileName, 120) };
  if (c.announcement) o.announcement = { enabled: c.announcement.enabled !== false, text: t(c.announcement.text, 200), cta: t(c.announcement.cta, 40) };
  if (c.hero) o.hero = { eyebrow: t(c.hero.eyebrow, 120), title: t(c.hero.title, 120), highlight: t(c.hero.highlight, 80), lead: t(c.hero.lead, 600) };
  if (c.home) o.home = { progTitle: t(c.home.progTitle, 140), progSub: t(c.home.progSub, 240), whyTitle: t(c.home.whyTitle, 140), ctaTitle: t(c.home.ctaTitle, 140), ctaText: t(c.home.ctaText, 240) };
  if (c.programsPage) o.programsPage = { title: t(c.programsPage.title, 100), sub: t(c.programsPage.sub, 240) };
  if (c.about) o.about = { sub: t(c.about.sub, 240), intro: t(c.about.intro, 1500),
    cards: arr(c.about.cards).slice(0, 6).map((x) => ({ icon: t(x && x.icon, 8), h: t(x && x.h, 80), p: t(x && x.p, 400) })).filter((x) => x.h) };
  if (c.pricing) o.pricing = { title: t(c.pricing.title, 140), sub: t(c.pricing.sub, 240), includes: lst(c.pricing.includes, 14, 200), note: t(c.pricing.note, 80) };
  if (Array.isArray(c.partners)) {
    const seen = new Set();
    const siteUrl = (u) => { u = t(u, 200); if (!u) return ''; if (!/^https?:\/\//i.test(u)) u = 'https://' + u; try { const x = new URL(u); return /^https?:$/.test(x.protocol) && x.hostname.includes('.') ? x.href.replace(/\/$/, '') : ''; } catch (e) { return ''; } };
const logo = (v) => { v = String(v || ''); return /^img\/[\w.-]{1,80}$/.test(v) || (v.length <= 150000 && /^data:image\/(png|jpeg|webp);base64,[A-Za-z0-9+\/=]+$/.test(v)) ? v : ''; };
    o.partners = c.partners.slice(0, 8).map((p) => p || {}).map((p) => ({ id: t(p.id, 30).toLowerCase().replace(/[^a-z0-9-]/g, ''), name: t(p.name, 120), short: t(p.short, 40), mono: t(p.mono, 4),
      color: /^#[0-9a-f]{6}$/i.test(p.color) ? p.color : '#9a7a2e', role: t(p.role, 80), desc: t(p.desc, 500), web: siteUrl(p.web), logo: logo(p.logo), wide: p.wide === true, contrib: lst(p.contrib, 8, 200) }))
      .filter((p) => p.id && p.name && !seen.has(p.id) && seen.add(p.id));
    if (!o.partners.length) delete o.partners;
  }
  if (Array.isArray(c.faqs)) o.faqs = pairs(c.faqs, 40, 300, 1500);
  if (Array.isArray(c.stories)) o.stories = c.stories.slice(0, 12).map((x) => ({ name: t(x && x.name, 80), city: t(x && x.city, 60), track: t(x && x.track, 80), role: t(x && x.role, 100), quote: t(x && x.quote, 400) })).filter((x) => x.name && x.quote);
  if (c.contact) o.contact = { sub: t(c.contact.sub, 240), hours: t(c.contact.hours, 120), note: t(c.contact.note, 240) };
  if (c.legal) o.legal = { privacy: pairs(c.legal.privacy, 20, 120, 1500), terms: pairs(c.legal.terms, 20, 120, 1500) };
  if (c.footer) o.footer = { about: t(c.footer.about, 320) };
  return o;
}
module.exports = { SECTIONS, DEFAULT_PERMS, ROLES, cleanPerms, effPerms, can, hrCan, DOC_TYPES, cleanSiteContent, COLLS, Deny, canRead, outbound, validateWrite, validateDelete, clamp };
