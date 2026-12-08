<?php
/* SEO / agent-readiness helpers (PHP twin of server/seo.js). The page table comes from _app/seed/seo-pages.json,
   which scripts/seo-build.js writes from server/seo.js — edit titles and descriptions there, not here. */
const SEO_SITE = 'Finsang 360° Career Program';
const SEO_LINK = '</llms.txt>; rel="describedby"; type="text/plain", </sitemap.xml>; rel="sitemap"; type="application/xml", </>; rel="alternate"; type="text/markdown"';

function seo_cfg(): array { static $c = null; if ($c === null) $c = json_decode((string)@file_get_contents(__DIR__ . '/../seed/seo-pages.json'), true) ?: ['pages' => [], 'nav' => [], 'about' => '', 'priority' => []]; return $c; }
function seo_origin(): string {
  $c = function_exists('cfg') ? (string)cfg('site_url') : '';
  if ($c !== '') return rtrim($c, '/');
  $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') || (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https');
  return ($https ? 'https' : 'http') . '://' . preg_replace('/[^A-Za-z0-9.:-]/', '', $_SERVER['HTTP_HOST'] ?? 'localhost');
}
function seo_e($s): string { return htmlspecialchars((string)$s, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8'); }
function seo_clip($s, int $n): string {
  $s = trim(preg_replace('/\s+/u', ' ', (string)$s));
  if (mb_strlen($s) <= $n) return $s;
  return rtrim(preg_replace('/\s+\S*$/u', '', mb_substr($s, 0, $n - 1))) . '…';
}
function seo_ld($o): string { return '<script type="application/ld+json">' . str_replace('<', '\u003c', json_encode($o, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)) . '</script>'; }
function seo_tel($s): string { return preg_replace('/[^\d+]/', '', (string)$s); }
function seo_live_programs(): array {
  $p = array_values(array_filter(store::all('programs'), fn($x) => ($x['published'] ?? true) !== false));
  usort($p, fn($a, $b) => ($a['order'] ?? 0) <=> ($b['order'] ?? 0));
  return $p;
}
function seo_site(): array { $s = store::get('settings', 'site') ?: []; return ['fee' => $s['fee'] ?? 0, 'email' => $s['email'] ?? '', 'phone' => $s['phone'] ?? '', 'address' => $s['address'] ?? '']; }
function seo_text(string $type, string $body): void { header('Content-Type: ' . $type); header('Cache-Control: no-cache'); echo $body; exit; }

function seo_robots(): void {
  seo_text('text/plain; charset=utf-8', "# Finsang 360° Career Program: public pages may be read, quoted and used for search and AI answers, not for model training.\nUser-agent: *\nContent-Signal: search=yes, ai-input=yes, ai-train=no\nAllow: /\nDisallow: /api/\n\nSitemap: " . seo_origin() . "/sitemap.xml\n");
}
function seo_urls(array $progs): array {
  $c = seo_cfg(); $u = [];
  foreach (array_keys($c['pages']) as $p) $u[$p] = $c['priority'][$p] ?? '0.6';
  foreach ($progs as $p) $u['/programs/' . $p['id']] = '0.8';
  return $u;
}
function seo_sitemap(): void {
  $o = seo_origin(); $x = '<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' . "\n";
  foreach (seo_urls(seo_live_programs()) as $path => $pr) $x .= '  <url><loc>' . seo_e($o . $path) . '</loc><changefreq>weekly</changefreq><priority>' . $pr . "</priority></url>\n";
  seo_text('application/xml; charset=utf-8', $x . "</urlset>\n");
}
function seo_llms(): void {
  $o = seo_origin(); $c = seo_cfg(); $site = seo_site(); $progs = seo_live_programs();
  $t = '# ' . SEO_SITE . "\n\n> " . $c['pages']['/']['desc'] . "\n\nRun by Finsang India Digital Solution Pvt. Ltd. with GrainZap IT Solutions, Growtech Ecommerce Service and SkyWorlds India Digital Solutions. Placement assistance is not a guarantee of employment.\n\n## Career tracks\n\n";
  foreach ($progs as $p) $t .= '- [' . $p['name'] . '](' . $o . '/programs/' . $p['id'] . '): ' . seo_clip($p['short'] ?? ($p['overview'] ?? ''), 140) . "\n";
  $t .= "\n## Key pages\n\n"; foreach ($c['nav'] as $l) $t .= '- [' . $l[1] . '](' . $o . $l[0] . ")\n";
  $t .= "\n## Contact\n\n" . ($site['email'] ? '- Email: ' . $site['email'] . "\n" : '') . ($site['phone'] ? '- Phone: ' . $site['phone'] . "\n" : '') . '- Contact page: ' . $o . "/contact\n\n## Machine-readable\n\n- Sitemap: " . $o . "/sitemap.xml\n- Markdown: request any page with the header \"Accept: text/markdown\"\n";
  seo_text('text/plain; charset=utf-8', $t);
}

/* ---- content model: sections = [h, p, list=>[[t,u,d]], contact=>[email,phone,address]] ---- */
function seo_tracks(array $progs, bool $desc): array { return array_map(fn($p) => ['t' => $p['name'], 'u' => '/programs/' . $p['id'], 'd' => $desc ? seo_clip($p['short'] ?? ($p['overview'] ?? ''), 160) : ''], $progs); }
function seo_contact_sec(array $site): ?array { return ($site['email'] || $site['phone'] || $site['address']) ? ['h' => 'Contact', 'contact' => $site] : null; }
function seo_org_ld(string $o, array $site): array {
  $c = seo_cfg();
  $x = ['@context' => 'https://schema.org', '@type' => ['EducationalOrganization', 'Organization'], '@id' => $o . '/#org', 'name' => SEO_SITE, 'alternateName' => 'Finsang', 'legalName' => 'Finsang India Digital Solution Pvt. Ltd.', 'url' => $o . '/', 'logo' => $o . '/img/logo.png', 'image' => $o . '/img/og.png', 'description' => $c['pages']['/']['desc'], 'areaServed' => 'IN', 'sameAs' => ['https://grainzap.com', 'https://growtechecom.in']];
  if ($site['email']) $x['email'] = $site['email'];
  if ($site['phone']) $x['telephone'] = $site['phone'];
  if ($site['address']) $x['address'] = ['@type' => 'PostalAddress', 'streetAddress' => $site['address'], 'addressCountry' => 'IN'];
  if ($site['email'] || $site['phone']) $x['contactPoint'] = [array_filter(['@type' => 'ContactPoint', 'contactType' => 'admissions', 'areaServed' => 'IN', 'availableLanguage' => ['en', 'hi'], 'email' => $site['email'] ?: null, 'telephone' => $site['phone'] ?: null])];
  return $x;
}
function seo_crumb(string $o, array $crumbs): array {
  $items = [['Home', '/']] + $crumbs; $i = 0;
  return ['@context' => 'https://schema.org', '@type' => 'BreadcrumbList', 'itemListElement' => array_map(function ($c) use ($o, &$i) { $i++; return ['@type' => 'ListItem', 'position' => $i, 'name' => $c[0], 'item' => $o . $c[1]]; }, array_values($items))];
}
function seo_list_ld(string $o, array $progs): array {
  $i = 0; return ['@context' => 'https://schema.org', '@type' => 'ItemList', 'name' => 'Career tracks', 'itemListElement' => array_map(function ($p) use ($o, &$i) { $i++; return ['@type' => 'ListItem', 'position' => $i, 'url' => $o . '/programs/' . $p['id'], 'name' => $p['name']]; }, $progs)];
}
function seo_page_meta(string $o, string $path, array $site, array $progs): ?array {
  $c = seo_cfg(); $d = $c['pages'][$path] ?? null; if (!$d) return null;
  $ld = [];
  foreach ($d['ld'] ?? [] as $k) { if ($k === 'org') $ld[] = seo_org_ld($o, $site); if ($k === 'site') $ld[] = ['@context' => 'https://schema.org', '@type' => 'WebSite', '@id' => $o . '/#site', 'url' => $o . '/', 'name' => SEO_SITE, 'inLanguage' => 'en-IN', 'publisher' => ['@id' => $o . '/#org']]; }
  if ($path === '/' || $path === '/programs') $ld[] = seo_list_ld($o, $progs);
  if (!empty($d['crumbs'])) array_unshift($ld, seo_crumb($o, $d['crumbs']));
  $sec = [];
  if ($path === '/') { $sec[] = ['h' => 'About the program', 'p' => $c['about']]; $sec[] = ['h' => 'Career tracks', 'list' => seo_tracks($progs, true)];
    $sec[] = ['h' => 'Why join', 'list' => [['t' => '90 days of guided learning across five career tracks'], ['t' => 'Live projects with industry partners'], ['t' => 'Assessments and a certificate on completion'], ['t' => 'Placement assistance and startup support (assistance, not a guarantee of employment)']]]; }
  elseif ($path === '/programs') $sec[] = ['h' => 'All career tracks', 'list' => seo_tracks($progs, true)];
  elseif ($path === '/about') $sec[] = ['h' => 'Who runs the program', 'p' => $c['about']];
  elseif ($path === '/partners') $sec[] = ['h' => 'Program partners', 'list' => [['t' => 'Finsang India Digital Solution Pvt. Ltd.', 'd' => 'program organizer: curriculum, admissions, certification, placement coordination'], ['t' => 'GrainZap IT Solutions Pvt. Ltd.', 'u' => 'https://grainzap.com', 'd' => 'technology and project partner'], ['t' => 'Growtech Ecommerce Service', 'u' => 'https://growtechecom.in', 'd' => 'e-commerce partner'], ['t' => 'SkyWorlds India Digital Solutions Pvt. Ltd.', 'd' => 'financial services partner']]];
  $cs = seo_contact_sec($site); if ($cs && in_array($path, ['/', '/contact', '/about'], true)) $sec[] = $cs;
  return array_merge($d, ['path' => $path, 'ld' => $ld, 'sections' => $sec]);
}
function seo_program_meta(string $o, array $p, array $site): array {
  $days = (int)round(((float)($p['months'] ?? 3)) * 30); $url = $o . '/programs/' . $p['id'];
  $short = seo_clip($p['short'] ?? ($p['overview'] ?? ''), 140);
  $course = ['@context' => 'https://schema.org', '@type' => 'Course', 'name' => $p['name'] . ' Program', 'description' => seo_clip(($p['short'] ?? '') . ' ' . ($p['overview'] ?? ''), 480), 'url' => $url,
    'provider' => ['@type' => 'Organization', 'name' => SEO_SITE, 'sameAs' => $o . '/'], 'inLanguage' => 'en-IN', 'educationalCredentialAwarded' => 'Certificate of completion',
    'hasCourseInstance' => ['@type' => 'CourseInstance', 'courseMode' => preg_match('/online/i', $p['mode'] ?? '') ? 'online' : 'blended', 'courseWorkload' => 'P' . $days . 'D', 'duration' => 'P' . $days . 'D']];
  if (!empty($p['skills'])) $course['teaches'] = implode(', ', array_slice($p['skills'], 0, 12));
  $fee = (int)($site['fee'] ?? 0);
  if ($fee > 0) $course['offers'] = ['@type' => 'Offer', 'category' => 'Paid', 'price' => (string)$fee, 'priceCurrency' => 'INR', 'availability' => 'https://schema.org/InStock', 'url' => $url];
  $li = fn($a) => array_map(fn($x) => ['t' => (string)$x], array_slice($a ?? [], 0, 12));
  $sec = [];
  if (!empty($p['skills'])) $sec[] = ['h' => 'Skills you will learn', 'list' => $li($p['skills'])];
  if (!empty($p['careers'])) $sec[] = ['h' => 'Career roles', 'list' => $li($p['careers'])];
  $sec[] = ['h' => 'Program details', 'p' => $days . ' days, ' . ($p['mode'] ?? 'hybrid') . ' mode, live project, assessments, certificate on completion and placement assistance.' . ($fee > 0 ? ' One-time fee: INR ' . $fee . ' for all career tracks.' : '')];
  if ($cs = seo_contact_sec($site)) $sec[] = $cs;
  return ['path' => '/programs/' . $p['id'], 'title' => seo_clip($p['name'] . ' Course: ' . $days . ' Days | Finsang 360° Program', 70),
    'desc' => seo_clip($p['name'] . ' program: ' . $short . ' ' . $days . ' days, live projects, certificate and placement assistance.', 158),
    'ld' => [seo_crumb($o, [['Programs', '/programs'], [$p['name'], '/programs/' . $p['id']]]), $course], 'h1' => $p['name'] . ' Program', 'p' => seo_clip(($p['short'] ?? '') . ' ' . ($p['overview'] ?? ''), 600), 'sections' => $sec];
}

/* ---- renderers ---- */
function seo_head(string $o, array $m): string {
  $url = $o . $m['path']; $img = $o . '/img/og.png'; $t = seo_e($m['title']); $d = seo_e($m['desc']); $u = seo_e($url);
  return "<!--seo-->\n<title>$t</title>\n<meta name=\"description\" content=\"$d\">\n<meta name=\"robots\" content=\"index,follow,max-image-preview:large,max-snippet:-1\">\n<link rel=\"canonical\" href=\"$u\">\n"
    . "<link rel=\"alternate\" type=\"text/markdown\" href=\"$u\" title=\"Markdown version\">\n<link rel=\"alternate\" type=\"text/plain\" href=\"" . seo_e($o . '/llms.txt') . "\" title=\"llms.txt\">\n"
    . '<meta property="og:type" content="website"><meta property="og:site_name" content="' . seo_e(SEO_SITE) . '"><meta property="og:locale" content="en_IN">' . "\n"
    . "<meta property=\"og:title\" content=\"$t\"><meta property=\"og:description\" content=\"$d\"><meta property=\"og:url\" content=\"$u\"><meta property=\"og:image\" content=\"" . seo_e($img) . "\">\n"
    . "<meta name=\"twitter:card\" content=\"summary_large_image\"><meta name=\"twitter:title\" content=\"$t\"><meta name=\"twitter:description\" content=\"$d\"><meta name=\"twitter:image\" content=\"" . seo_e($img) . "\">\n"
    . implode("\n", array_map('seo_ld', $m['ld'])) . "\n<!--/seo-->";
}
function seo_sec_html(array $s): string {
  $h = (!empty($s['h']) ? '<h2>' . seo_e($s['h']) . '</h2>' : '') . (!empty($s['p']) ? '<p>' . seo_e($s['p']) . '</p>' : '');
  if (!empty($s['list'])) $h .= '<ul>' . implode('', array_map(fn($i) => '<li>' . (!empty($i['u']) ? '<a href="' . seo_e($i['u']) . '">' . seo_e($i['t']) . '</a>' : seo_e($i['t'])) . (!empty($i['d']) ? ': ' . seo_e($i['d']) : '') . '</li>', $s['list'])) . '</ul>';
  if (!empty($s['contact'])) { $c = $s['contact']; $l = [];
    if (!empty($c['email'])) $l[] = 'Email: <a href="mailto:' . seo_e($c['email']) . '">' . seo_e($c['email']) . '</a>';
    if (!empty($c['phone'])) $l[] = 'Phone: <a href="tel:' . seo_e(seo_tel($c['phone'])) . '">' . seo_e($c['phone']) . '</a>';
    if (!empty($c['address'])) $l[] = 'Address: ' . seo_e($c['address']);
    $h .= '<p>' . implode('<br>', $l) . '</p>'; }
  return $h;
}
function seo_body(array $m): string {
  $nav = implode(' · ', array_map(fn($l) => '<a href="' . $l[0] . '">' . seo_e($l[1]) . '</a>', seo_cfg()['nav']));
  return '<main data-seo style="position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);white-space:nowrap"><h1>' . seo_e($m['h1']) . '</h1><p>' . seo_e($m['p']) . '</p>' . implode('', array_map('seo_sec_html', $m['sections'])) . '<nav aria-label="Main">' . $nav . '</nav></main>';
}
function seo_md(string $o, array $m): string {
  $t = '# ' . $m['h1'] . "\n\n" . $m['p'] . "\n\nSource: " . $o . $m['path'] . "\n\n";
  foreach ($m['sections'] as $s) {
    if (!empty($s['h'])) $t .= '## ' . $s['h'] . "\n\n"; if (!empty($s['p'])) $t .= $s['p'] . "\n\n";
    if (!empty($s['list'])) { foreach ($s['list'] as $i) $t .= '- ' . (!empty($i['u']) ? '[' . $i['t'] . '](' . (strncmp($i['u'], 'http', 4) === 0 ? $i['u'] : $o . $i['u']) . ')' : $i['t']) . (!empty($i['d']) ? ': ' . $i['d'] : '') . "\n"; $t .= "\n"; }
    if (!empty($s['contact'])) { $c = $s['contact']; foreach (['email' => 'Email', 'phone' => 'Phone', 'address' => 'Address'] as $k => $lab) if (!empty($c[$k])) $t .= "- $lab: {$c[$k]}\n"; $t .= "\n"; }
  }
  $t .= "## Key pages\n\n"; foreach (seo_cfg()['nav'] as $l) $t .= '- [' . $l[1] . '](' . $o . $l[0] . ")\n";
  return $t;
}
function seo_inject(string $html, string $head, string $body): string {
  $html = preg_replace(['#<!--seo-->.*?<!--/seo-->\s*#s', '#<main data-seo.*?</main>#s', '#<noscript data-seo>.*?</noscript>\s*#s', '#<title>.*?</title>\s*#s', '#<meta name="description"[^>]*>\s*#'], '', $html);
  $html = preg_replace('#(<meta name="viewport"[^>]*>)#', '$1' . "\n" . str_replace('$', '\$', $head), $html, 1);
  return str_replace('<div id="app">', '<div id="app">' . $body, $html);
}

/* GET /, /about, /programs, … and /programs/<id>: HTML (or Markdown for agents), built from the live database; never worse than the static file */
function seo_page(string $path, ?string $id = null): void {
  try { seo_page_run($path, $id); }
  catch (Throwable $e) { /* never take a public page down: fall back to the plain static file */
    error_log('[finsang seo] ' . $e->getMessage());
    $f = __DIR__ . '/../../' . ($id !== null ? 'program.html' : (seo_cfg()['pages'][$path]['file'] ?? 'index.html'));
    header('Content-Type: text/html; charset=utf-8'); if (is_file($f)) readfile($f); exit;
  }
}
function seo_page_run(string $path, ?string $id): void {
  $o = seo_origin(); $site = seo_site();
  if ($id !== null) {
    $p = preg_match('/^[\w-]+$/', $id) ? store::get('programs', $id) : null;
    if (!$p || ($p['published'] ?? true) === false) { http_response_code(404); header('Content-Type: text/html; charset=utf-8'); readfile(__DIR__ . '/../../index.html'); exit; }
    $m = seo_program_meta($o, $p, $site); $file = 'program.html';
  } else { $m = seo_page_meta($o, $path, $site, seo_live_programs()); $file = seo_cfg()['pages'][$path]['file'] ?? 'index.html'; }
  if (!$m) { http_response_code(404); header('Content-Type: text/html; charset=utf-8'); readfile(__DIR__ . '/../../index.html'); exit; }
  header('Vary: Accept'); header('Link: ' . SEO_LINK);
  if (stripos($_SERVER['HTTP_ACCEPT'] ?? '', 'text/markdown') !== false) seo_text('text/markdown; charset=utf-8', seo_md($o, $m));
  $tpl = __DIR__ . '/../../' . $file;
  if (!is_file($tpl)) { http_response_code(404); exit; }
  seo_text('text/html; charset=utf-8', seo_inject((string)file_get_contents($tpl), seo_head($o, $m), seo_body($m)));
}
