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

const ldTag = (o) => '<script type="application/ld+json">' + JSON.stringify(o).replace(/</g, '\\u003c') + '</script>';
const crumbLd = (o, crumbs) => ({ '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [['Home', '/']].concat(crumbs).map((c, i) => ({ '@type': 'ListItem', position: i + 1, name: c[0], item: o + c[1] })) });
const orgLd = (o) => ({ '@context': 'https://schema.org', '@type': ['EducationalOrganization', 'Organization'], '@id': o + '/#org', name: SITE, alternateName: 'Finsang', url: o + '/', logo: o + '/img/logo.png', image: o + OG_IMAGE, description: PAGES['/'].desc, areaServed: 'IN', sameAs: ['https://grainzap.com', 'https://growtechecom.in'] });
const siteLd = (o) => ({ '@context': 'https://schema.org', '@type': 'WebSite', '@id': o + '/#site', url: o + '/', name: SITE, inLanguage: 'en-IN', publisher: { '@id': o + '/#org' } });

/* the <head> block for one page */
function headBlock(o, m) {
  const url = o + m.path, img = o + (m.image || OG_IMAGE);
  const robots = m.noindex ? '<meta name="robots" content="noindex,nofollow">' : '<meta name="robots" content="index,follow,max-image-preview:large,max-snippet:-1">';
  return `<!--seo-->
<title>${esc(m.title)}</title>
<meta name="description" content="${esc(m.desc)}">
${robots}
${m.noindex ? '' : `<link rel="canonical" href="${esc(url)}">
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

/* the crawler-only body: shown when JavaScript is off (search engines, previews, text browsers) */
function bodyBlock(m) {
  if (m.noindex) return '';
  const links = [['/', 'Home'], ['/programs', 'Programs'], ['/about', 'About'], ['/partners', 'Partners'], ['/contact', 'Contact'], ['/faq', 'FAQ'], ['/register', 'Apply now']];
  return `<noscript data-seo><main><h1>${esc(m.h1)}</h1><p>${esc(m.p)}</p>${m.extra || ''}<nav aria-label="Main">${links.map((l) => `<a href="${l[0]}">${l[1]}</a>`).join(' · ')}</nav></main></noscript>`;
}

/* write the block into an HTML document (idempotent) */
function inject(html, head, body) {
  html = html.replace(/<!--seo-->[\s\S]*?<!--\/seo-->\s*/g, '').replace(/<noscript data-seo>[\s\S]*?<\/noscript>\s*/g, '')
    .replace(/<title>[\s\S]*?<\/title>\s*/, '').replace(/<meta name="description"[^>]*>\s*/, '');
  html = html.replace(/(<meta name="viewport"[^>]*>)/, '$1\n' + head);
  if (body) html = html.replace(/<body([^>]*)>/, '<body$1>\n' + body);
  return html;
}

const listLd = (o, progs) => ({ '@context': 'https://schema.org', '@type': 'ItemList', itemListElement: progs.map((p, i) => ({ '@type': 'ListItem', position: i + 1, url: o + '/programs/' + p.id, name: p.name })) });

/* meta for a program page; `site` = settings doc (fee), `p` = program doc */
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
  const li = (a) => (a && a.length ? '<ul>' + a.slice(0, 12).map((x) => `<li>${esc(x)}</li>`).join('') + '</ul>' : '');
  return {
    path: '/programs/' + p.id, title: clip(p.name + ' Course: ' + days + ' Days | Finsang 360° Program', 70),
    desc: clip(p.name + ' program: ' + short + ' ' + days + ' days, live projects, certificate and placement assistance.', 158), ogType: 'website',
    ld: [crumbLd(o, [['Programs', '/programs'], [p.name, '/programs/' + p.id]]), course],
    h1: p.name + ' Program', p: short,
    extra: (p.skills && p.skills.length ? '<h2>Skills you will learn</h2>' + li(p.skills) : '') + (p.careers && p.careers.length ? '<h2>Career roles</h2>' + li(p.careers) : '')
  };
}

/* a complete HTML page for a static page definition */
function pageMeta(o, path) {
  const d = PAGES[path]; if (!d) return null;
  const ld = [];
  (d.ld || []).forEach((k) => { if (k === 'org') ld.push(orgLd(o)); if (k === 'site') ld.push(siteLd(o)); });
  if (d.crumbs) ld.unshift(crumbLd(o, d.crumbs));
  return Object.assign({ path }, d, { ld });
}

function sitemapXml(o, progs) {
  const urls = Object.keys(PAGES).map((p) => [p, SITEMAP_PRIORITY[p] || '0.6']).concat(progs.map((p) => ['/programs/' + p.id, '0.8']));
  return '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n' + urls.map((u) => `  <url><loc>${esc(o + (u[0] === '/' ? '/' : u[0]))}</loc><changefreq>weekly</changefreq><priority>${u[1]}</priority></url>`).join('\n') + '\n</urlset>\n';
}
const robotsTxt = (o) => `User-agent: *\nAllow: /\nDisallow: /api/\n\nSitemap: ${o}/sitemap.xml\n`;

module.exports = { SITE, DEFAULT_ORIGIN, OG_IMAGE, PAGES, esc, clip, origin, headBlock, bodyBlock, inject, programMeta, pageMeta, sitemapXml, robotsTxt, listLd, crumbLd };
