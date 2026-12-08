/* SEO helpers shared by the Node server and scripts/seo-build.js.
   (php/_app/lib/seo.php is the PHP twin used on Hostinger — keep the two in step.) */
const SITE = 'Finsang 360° Career Program';
const DEFAULT_ORIGIN = 'https://360skills.finsang.in';
const OG_IMAGE = '/img/og.png';

const esc = (s) => String(s == null ? '' : s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const clip = (s, n) => { s = String(s || '').replace(/\s+/g, ' ').trim(); return s.length <= n ? s : s.slice(0, n - 1).replace(/\s+\S*$/, '') + '…'; };

/* public, indexable pages (everything else gets noindex) */
const PAGES = {
  '/': { file: 'index.html', title: 'Finsang 360° Career Program: 90-Day Job-Ready Training, Certification & Placement Support', desc: 'Join the Finsang 360° Career Program: a 90-day, job-ready training with five career tracks, live projects, certification, placement assistance and startup support. Apply online.', h1: 'Finsang 360° Career Program: job-ready training in 90 days', p: 'Five career tracks in software development, digital marketing, UI/UX design, banking & finance and e-commerce, with live projects, certification and placement assistance, run by Finsang India with GrainZap IT Solutions, Growtech Ecommerce Service and SkyWorlds India.', ld: ['org', 'site'] },
  '/programs': { file: 'programs.html', title: 'Career Programs: Software, Marketing, UI/UX, Finance & E-commerce | Finsang', desc: 'Compare all Finsang 360° career tracks: software development, digital marketing, UI/UX designing, banking & finance and e-commerce. 90 days, live projects, certificate and placement assistance.', h1: 'Career programs', p: 'Pick the track that fits your career goal. Every track includes mentor-led learning, live projects, assessments, a certificate and placement assistance.', crumbs: [['Programs', '/programs']], ld: ['list'] },
  '/about': { file: 'about.html', title: 'About Finsang 360° Career Program: Our Mission, Method & Partners', desc: 'Learn how the Finsang 360° Career Program prepares students and graduates for jobs: practical learning, industry partners, mentors, certification and placement assistance.', h1: 'About the Finsang 360° Career Program', p: 'Finsang India Digital Solution Pvt. Ltd. designs the curriculum, runs admissions and certification and coordinates placement, together with industry partners.', crumbs: [['About', '/about']] },
  '/partners': { file: 'partners.html', title: 'Our Partners: Finsang, GrainZap, Growtech & SkyWorlds', desc: 'Meet the organisations behind the program: Finsang India, GrainZap IT Solutions, Growtech Ecommerce Service and SkyWorlds India Digital Solutions: live projects, mentors and hiring conversations.', h1: 'Our partners', p: 'Finsang India, GrainZap IT Solutions, Growtech Ecommerce Service and SkyWorlds India Digital Solutions contribute projects, mentors and career guidance.', crumbs: [['Partners', '/partners']] },
  '/contact': { file: 'contact.html', title: 'Contact Finsang 360° Career Program: Admissions & Counselling', desc: 'Talk to the Finsang admissions team: ask about fees, tracks, eligibility or request a free counselling call back.', h1: 'Contact us', p: 'Reach the admissions team for fees, tracks, eligibility and free counselling.', crumbs: [['Contact', '/contact']] },
  '/faq': { file: 'faq.html', title: 'FAQs: Fees, Certificate, Placement & Eligibility | Finsang 360°', desc: 'Answers to common questions about the Finsang 360° Career Program: fees, duration, certification, placement assistance, eligibility and how to apply.', h1: 'Frequently asked questions', p: 'Quick answers about the program, fees, certification and support.', crumbs: [['FAQ', '/faq']] },
  '/founder': { file: 'founder.html', title: 'Founder Sprint: Startup Support for Student Founders | Finsang', desc: 'The Finsang Founder Sprint helps student entrepreneurs validate an idea, build a first version and pitch it, with mentor and partner support.', h1: 'Founder Sprint', p: 'Startup support for students who want to build their own venture.', crumbs: [['Founder Sprint', '/founder']] },
  '/register': { file: 'register.html', title: 'Apply Now: Finsang 360° Career Program Admission', desc: 'Apply online for the Finsang 360° Career Program. Choose your track, submit your details and track your application.', h1: 'Apply for the Finsang 360° Career Program', p: 'Choose your track and submit your application online.', crumbs: [['Apply', '/register']] },
  '/privacy': { file: 'privacy.html', title: 'Privacy Policy | Finsang 360° Career Program', desc: 'How Finsang 360° Career Program collects, uses and protects your personal information.', h1: 'Privacy policy', p: 'How we collect, use and protect your information.', crumbs: [['Privacy', '/privacy']] },
  '/terms': { file: 'terms.html', title: 'Terms & Conditions | Finsang 360° Career Program', desc: 'Terms and conditions for using the Finsang 360° Career Program website and enrolling in the program.', h1: 'Terms & conditions', p: 'The terms that apply to the program and this website.', crumbs: [['Terms', '/terms']] }
};
const SITEMAP_PRIORITY = { '/': '1.0', '/programs': '0.9', '/register': '0.8' };

const origin = (req) => process.env.SITE_URL || (req ? ((req.headers['x-forwarded-proto'] || req.protocol || 'https').split(',')[0] + '://' + req.headers.host) : DEFAULT_ORIGIN);

const NAV = [['/', 'Home'], ['/programs', 'Programs'], ['/about', 'About us'], ['/partners', 'Partners'], ['/contact', 'Contact us'], ['/faq', 'FAQ'], ['/register', 'Apply now'], ['/privacy', 'Privacy policy'], ['/terms', 'Terms & conditions']];
const ABOUT = 'The Finsang 360° Career Program is a 90-day, job-ready training program run by Finsang India Digital Solution Pvt. Ltd. with partners GrainZap IT Solutions, Growtech Ecommerce Service and SkyWorlds India Digital Solutions. It offers five career tracks, live projects, assessments, a certificate and placement assistance.';
const PARTNER_SITES = ['https://grainzap.com', 'https://growtechecom.in'];

const ldTag = (o) => '<script type="application/ld+json">' + JSON.stringify(o).replace(/</g, '\\u003c') + '</script>';
const crumbLd = (o, crumbs) => ({ '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [['Home', '/']].concat(crumbs).map((c, i) => ({ '@type': 'ListItem', position: i + 1, name: c[0], item: o + c[1] })) });
const tel = (s) => String(s || '').replace(/[^\d+]/g, '');
const orgLd = (o, site) => {
  const x = { '@context': 'https://schema.org', '@type': ['EducationalOrganization', 'Organization'], '@id': o + '/#org', name: SITE, alternateName: 'Finsang', legalName: 'Finsang India Digital Solution Pvt. Ltd.', url: o + '/', logo: o + '/img/logo.png', image: o + OG_IMAGE, description: PAGES['/'].desc, areaServed: 'IN', sameAs: PARTNER_SITES.concat((site && site.sameAs) || []) };
  if (site && site.email) x.email = site.email;
  if (site && site.phone) x.telephone = site.phone;
  if (site && site.address) x.address = { '@type': 'PostalAddress', streetAddress: site.address, addressCountry: 'IN' };
  if (site && (site.email || site.phone)) x.contactPoint = [{ '@type': 'ContactPoint', contactType: 'admissions', areaServed: 'IN', availableLanguage: ['en', 'hi'], email: site.email || undefined, telephone: site.phone || undefined }];
  return x;
};
const siteLd = (o) => ({ '@context': 'https://schema.org', '@type': 'WebSite', '@id': o + '/#site', url: o + '/', name: SITE, inLanguage: 'en-IN', publisher: { '@id': o + '/#org' } });
const listLd = (o, progs) => ({ '@context': 'https://schema.org', '@type': 'ItemList', name: 'Career tracks', itemListElement: progs.map((p, i) => ({ '@type': 'ListItem', position: i + 1, url: o + '/programs/' + p.id, name: p.name })) });

/* the <head> block for one page */
function headBlock(o, m) {
  const url = o + m.path, img = o + (m.image || OG_IMAGE);
  const robots = m.noindex ? '<meta name="robots" content="noindex,nofollow">' : '<meta name="robots" content="index,follow,max-image-preview:large,max-snippet:-1">';
  return `<!--seo-->
<title>${esc(m.title)}</title>
<meta name="description" content="${esc(m.desc)}">
${robots}
${m.noindex ? '' : `<link rel="canonical" href="${esc(url)}">
<link rel="alternate" type="text/markdown" href="${esc(url)}" title="Markdown version">
<link rel="alternate" type="text/plain" href="${esc(o + '/llms.txt')}" title="llms.txt">
<meta property="og:type" content="${m.ogType || 'website'}">
<meta property="og:site_name" content="${esc(SITE)}">
<meta property="og:locale" content="en_IN">
<meta property="og:title" content="${esc(m.title)}">
<meta property="og:description" content="${esc(m.desc)}">
<meta property="og:url" content="${esc(url)}">
<meta property="og:image" content="${esc(img)}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${esc(m.title)}">
<meta name="twitter:description" content="${esc(m.desc)}">
<meta name="twitter:image" content="${esc(img)}">
${(m.ld || []).map(ldTag).join('\n')}`}
<!--/seo-->`;
}

/* ---- page content model: sections = [{h, p, list:[{t,u,d}], contact:{email,phone,address}}] — rendered as HTML (for crawlers) and Markdown (for agents) ---- */
const secHtml = (s) => (s.h ? `<h2>${esc(s.h)}</h2>` : '') + (s.p ? `<p>${esc(s.p)}</p>` : '') +
  (s.list ? '<ul>' + s.list.map((i) => `<li>${i.u ? `<a href="${esc(i.u)}">${esc(i.t)}</a>` : esc(i.t)}${i.d ? ': ' + esc(i.d) : ''}</li>`).join('') + '</ul>' : '') +
  (s.contact ? '<p>' + [s.contact.email && `Email: <a href="mailto:${esc(s.contact.email)}">${esc(s.contact.email)}</a>`, s.contact.phone && `Phone: <a href="tel:${esc(tel(s.contact.phone))}">${esc(s.contact.phone)}</a>`, s.contact.address && `Address: ${esc(s.contact.address)}`].filter(Boolean).join('<br>') + '</p>' : '');
const secMd = (o, s) => (s.h ? `## ${s.h}\n\n` : '') + (s.p ? s.p + '\n\n' : '') +
  (s.list ? s.list.map((i) => `- ${i.u ? `[${i.t}](${i.u.startsWith('http') ? i.u : o + i.u})` : i.t}${i.d ? ': ' + i.d : ''}`).join('\n') + '\n\n' : '') +
  (s.contact ? [s.contact.email && `- Email: ${s.contact.email}`, s.contact.phone && `- Phone: ${s.contact.phone}`, s.contact.address && `- Address: ${s.contact.address}`].filter(Boolean).join('\n') + '\n\n' : '');

/* crawler-readable body, placed inside #app (the app replaces it when it renders); visually hidden, not display:none */
function bodyBlock(o, m) {
  if (m.noindex) return '';
  const hide = 'position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);white-space:nowrap';
  return `<main data-seo style="${hide}"><h1>${esc(m.h1)}</h1><p>${esc(m.p)}</p>${(m.sections || []).map(secHtml).join('')}<nav aria-label="Main">${NAV.map((l) => `<a href="${l[0]}">${esc(l[1])}</a>`).join(' · ')}</nav></main>`;
}
function markdown(o, m) {
  return `# ${m.h1}\n\n${m.p}\n\nSource: ${o}${m.path}\n\n${(m.sections || []).map((s) => secMd(o, s)).join('')}## Key pages\n\n${NAV.map((l) => `- [${l[1]}](${o}${l[0]})`).join('\n')}\n`;
}

/* write the block into an HTML document (idempotent) */
function inject(html, head, body) {
  html = html.replace(/<!--seo-->[\s\S]*?<!--\/seo-->\s*/g, '').replace(/<main data-seo[\s\S]*?<\/main>/g, '').replace(/<noscript data-seo>[\s\S]*?<\/noscript>\s*/g, '')
    .replace(/<title>[\s\S]*?<\/title>\s*/, '').replace(/<meta name="description"[^>]*>\s*/, '');
  html = html.replace(/(<meta name="viewport"[^>]*>)/, '$1\n' + head);
  if (body) html = html.replace('<div id="app">', () => '<div id="app">' + body);
  return html;
}

const trackList = (progs, withDesc) => progs.map((p) => ({ t: p.name, u: '/programs/' + p.id, d: withDesc ? clip(p.short || p.overview || '', 160) : '' }));
const contactSec = (site) => (site && (site.email || site.phone || site.address) ? { h: 'Contact', contact: site } : null);

/* meta for a program page */
function programMeta(o, p, site) {
  const days = Math.round((+p.months || 3) * 30), short = clip(p.short || p.overview || '', 140);
  const url = o + '/programs/' + p.id;
  const course = {
    '@context': 'https://schema.org', '@type': 'Course', name: p.name + ' Program', description: clip((p.short || '') + ' ' + (p.overview || ''), 480), url,
    provider: { '@type': 'Organization', name: SITE, sameAs: o + '/' }, inLanguage: 'en-IN', educationalCredentialAwarded: 'Certificate of completion',
    teaches: (p.skills || []).slice(0, 12).join(', ') || undefined,
    hasCourseInstance: { '@type': 'CourseInstance', courseMode: /online/i.test(p.mode || '') ? 'online' : 'blended', courseWorkload: 'P' + days + 'D', duration: 'P' + days + 'D' }
  };
  if (site && +site.fee > 0) course.offers = { '@type': 'Offer', category: 'Paid', price: String(+site.fee), priceCurrency: 'INR', availability: 'https://schema.org/InStock', url };
  const li = (a) => (a || []).slice(0, 12).map((x) => ({ t: String(x) }));
  return {
    path: '/programs/' + p.id, title: clip(p.name + ' Course: ' + days + ' Days | Finsang 360° Program', 70),
    desc: clip(p.name + ' program: ' + short + ' ' + days + ' days, live projects, certificate and placement assistance.', 158), ogType: 'website',
    ld: [crumbLd(o, [['Programs', '/programs'], [p.name, '/programs/' + p.id]]), course], h1: p.name + ' Program', p: clip((p.short || '') + ' ' + (p.overview || ''), 600),
    sections: [p.skills && p.skills.length && { h: 'Skills you will learn', list: li(p.skills) }, p.careers && p.careers.length && { h: 'Career roles', list: li(p.careers) },
      { h: 'Program details', p: `${days} days, ${p.mode || 'hybrid'} mode, live project, assessments, certificate on completion and placement assistance.${site && +site.fee > 0 ? ' One-time fee: INR ' + (+site.fee) + ' for all career tracks.' : ''}` }, contactSec(site)].filter(Boolean)
  };
}

/* meta for a static page; ctx = { site, progs } from the database (or the seed when building static files) */
function pageMeta(o, path, ctx) {
  const d = PAGES[path]; if (!d) return null;
  ctx = ctx || {}; const progs = ctx.progs || [], site = ctx.site || null;
  const ld = [];
  (d.ld || []).forEach((k) => { if (k === 'org') ld.push(orgLd(o, site)); if (k === 'site') ld.push(siteLd(o)); });
  if (path === '/') { ld.push(listLd(o, progs)); }
  if (path === '/programs') ld.push(listLd(o, progs));
  if (d.crumbs) ld.unshift(crumbLd(o, d.crumbs));
  const sections = [];
  if (path === '/') sections.push({ h: 'About the program', p: ABOUT }, { h: 'Career tracks', list: trackList(progs, true) }, { h: 'Why join', list: [{ t: '90 days of guided learning across five career tracks' }, { t: 'Live projects with industry partners' }, { t: 'Assessments and a certificate on completion' }, { t: 'Placement assistance and startup support (assistance, not a guarantee of employment)' }] });
  else if (path === '/programs') sections.push({ h: 'All career tracks', list: trackList(progs, true) });
  else if (path === '/about') sections.push({ h: 'Who runs the program', p: ABOUT });
  else if (path === '/partners') sections.push({ h: 'Program partners', list: [{ t: 'Finsang India Digital Solution Pvt. Ltd.', d: 'program organizer: curriculum, admissions, certification, placement coordination' }, { t: 'GrainZap IT Solutions Pvt. Ltd.', u: 'https://grainzap.com', d: 'technology and project partner' }, { t: 'Growtech Ecommerce Service', u: 'https://growtechecom.in', d: 'e-commerce partner' }, { t: 'SkyWorlds India Digital Solutions Pvt. Ltd.', d: 'financial services partner' }] });
  const cs = contactSec(site); if (cs && (path === '/' || path === '/contact' || path === '/about')) sections.push(cs);
  return Object.assign({ path }, d, { ld, sections });
}

const urlsOf = (progs) => Object.keys(PAGES).map((p) => [p, SITEMAP_PRIORITY[p] || '0.6']).concat(progs.map((p) => ['/programs/' + p.id, '0.8']));
function sitemapXml(o, progs) {
  return '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n' + urlsOf(progs).map((u) => `  <url><loc>${esc(o + (u[0] === '/' ? '/' : u[0]))}</loc><changefreq>weekly</changefreq><priority>${u[1]}</priority></url>`).join('\n') + '\n</urlset>\n';
}
const robotsTxt = (o) => `# Finsang 360° Career Program: public pages may be read, quoted and used for search and AI answers, not for model training.\nUser-agent: *\nContent-Signal: search=yes, ai-input=yes, ai-train=no\nAllow: /\nDisallow: /api/\n\nSitemap: ${o}/sitemap.xml\n`;
const LINK_HEADER = '</llms.txt>; rel="describedby"; type="text/plain", </sitemap.xml>; rel="sitemap"; type="application/xml", </>; rel="alternate"; type="text/markdown"';

function llmsTxt(o, progs, site) {
  return `# ${SITE}\n\n> ${PAGES['/'].desc}\n\nRun by Finsang India Digital Solution Pvt. Ltd. with GrainZap IT Solutions, Growtech Ecommerce Service and SkyWorlds India Digital Solutions. Placement assistance is not a guarantee of employment.\n\n## Career tracks\n\n${progs.map((p) => `- [${p.name}](${o}/programs/${p.id}): ${clip(p.short || p.overview || '', 140)}`).join('\n')}\n\n## Key pages\n\n${NAV.map((l) => `- [${l[1]}](${o}${l[0]})`).join('\n')}\n\n## Contact\n\n${site && site.email ? '- Email: ' + site.email + '\n' : ''}${site && site.phone ? '- Phone: ' + site.phone + '\n' : ''}- Contact page: ${o}/contact\n\n## Machine-readable\n\n- Sitemap: ${o}/sitemap.xml\n- Markdown: request any page with the header "Accept: text/markdown"\n`;
}

module.exports = { ABOUT, SITEMAP_PRIORITY, SITE, DEFAULT_ORIGIN, OG_IMAGE, PAGES, NAV, esc, clip, origin, headBlock, bodyBlock, markdown, inject, programMeta, pageMeta, sitemapXml, robotsTxt, llmsTxt, LINK_HEADER, urlsOf };
