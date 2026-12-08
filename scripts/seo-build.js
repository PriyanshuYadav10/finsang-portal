#!/usr/bin/env node
/* Writes the SEO <head> block (title, description, canonical, Open Graph, JSON-LD) and a crawler-only <noscript> body
   into every public/*.html. Safe to re-run. Usage: node scripts/seo-build.js   (SITE_URL=https://example.com to change the domain) */
const fs = require('fs'), path = require('path');
const seo = require('../server/seo.js');
const { PROGRAMS } = require('../server/seed-data.js');
const O = (process.env.SITE_URL || seo.DEFAULT_ORIGIN).replace(/\/$/, '');
const dir = path.join(__dirname, '..', 'public');
const byFile = {}; Object.keys(seo.PAGES).forEach((p) => { byFile[seo.PAGES[p].file] = p; });
let n = 0;
for (const f of fs.readdirSync(dir).filter((x) => x.endsWith('.html') && !/^google/.test(x))) {
  const fp = path.join(dir, f); let html = fs.readFileSync(fp, 'utf8');
  const old = { title: (html.match(/<title>([\s\S]*?)<\/title>/) || [, ''])[1], desc: (html.match(/<meta name="description" content="([^"]*)"/) || [, ''])[1] };
  let m;
  if (byFile[f]) {
    m = seo.pageMeta(O, byFile[f]);
    if (byFile[f] === '/programs') m.ld.push(seo.listLd(O, PROGRAMS));
    if (byFile[f] === '/') m.extra = '<h2>Career tracks</h2><ul>' + PROGRAMS.map((p) => `<li><a href="/programs/${p.id}">${seo.esc(p.name)}</a></li>`).join('') + '</ul>';
    if (byFile[f] === '/programs') m.extra = '<ul>' + PROGRAMS.map((p) => `<li><a href="/programs/${p.id}">${seo.esc(p.name)}</a>: ${seo.esc(seo.clip(p.short, 140))}</li>`).join('') + '</ul>';
  } else {
    /* program.html is the template for /programs/<id>; the server fills in the real head. Portal / login / utility pages are not for search. */
    m = { path: '/' + f.replace(/\.html$/, ''), title: f === 'program.html' ? 'Program details | ' + seo.SITE : old.title, desc: old.desc || 'Finsang 360° Career Program portal.', noindex: true };
  }
  html = seo.inject(html, seo.headBlock(O, m), seo.bodyBlock(m));
  if (f === 'program.html' && !/<base /.test(html)) html = html.replace(/(<meta charset="utf-8">)/, '$1\n<base href="/">');
  fs.writeFileSync(fp, html); n++;
}
console.log('SEO head written to ' + n + ' pages for ' + O);
