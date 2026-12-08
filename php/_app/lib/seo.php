<?php
/* SEO helpers (PHP twin of server/seo.js): robots.txt, sitemap.xml and server-rendered program pages */
const SEO_SITE = 'Finsang 360° Career Program';
const SEO_PAGES = ['/' => '1.0', '/programs' => '0.9', '/about' => '0.6', '/partners' => '0.6', '/contact' => '0.6', '/faq' => '0.6', '/founder' => '0.6', '/register' => '0.8', '/privacy' => '0.6', '/terms' => '0.6'];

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
function seo_ld($o): string { return '<script type="application/ld+json">' . str_replace('<', '<', json_encode($o, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)) . '</script>'; }

function seo_live_programs(): array {
  $p = array_values(array_filter(store::all('programs'), fn($x) => ($x['published'] ?? true) !== false));
  usort($p, fn($a, $b) => ($a['order'] ?? 0) <=> ($b['order'] ?? 0));
  return $p;
}
function seo_robots(): void {
  header('Content-Type: text/plain; charset=utf-8');
  echo "User-agent: *\nAllow: /\nDisallow: /api/\n\nSitemap: " . seo_origin() . "/sitemap.xml\n"; exit;
}
function seo_sitemap(): void {
  $o = seo_origin(); $u = SEO_PAGES;
  foreach (seo_live_programs() as $p) $u['/programs/' . $p['id']] = '0.8';
  header('Content-Type: application/xml; charset=utf-8');
  echo '<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' . "\n";
  foreach ($u as $path => $pr) echo '  <url><loc>' . seo_e($o . $path) . '</loc><changefreq>weekly</changefreq><priority>' . $pr . "</priority></url>\n";
  echo "</urlset>\n"; exit;
}
/* /programs/<id>: public/program.html with the real head for that program */
function seo_program_page(string $id): void {
  $p = preg_match('/^[\w-]+$/', $id) ? store::get('programs', $id) : null;
  $tpl = __DIR__ . '/../../program.html';
  if (!$p || ($p['published'] ?? true) === false || !is_file($tpl)) { http_response_code(404); header('Content-Type: text/html; charset=utf-8'); readfile(__DIR__ . '/../../index.html'); exit; }
  $o = seo_origin(); $site = store::get('settings', 'site') ?: [];
  $days = (int)round(((float)($p['months'] ?? 3)) * 30); $url = $o . '/programs/' . $p['id'];
  $short = seo_clip($p['short'] ?? ($p['overview'] ?? ''), 140);
  $title = seo_clip($p['name'] . ' Course: ' . $days . ' Days | Finsang 360° Program', 70);
  $desc = seo_clip($p['name'] . ' program: ' . $short . ' ' . $days . ' days, live projects, certificate and placement assistance.', 158);
  $course = ['@context' => 'https://schema.org', '@type' => 'Course', 'name' => $p['name'] . ' Program', 'description' => seo_clip(($p['short'] ?? '') . ' ' . ($p['overview'] ?? ''), 480), 'url' => $url,
    'provider' => ['@type' => 'Organization', 'name' => SEO_SITE, 'sameAs' => $o . '/'], 'inLanguage' => 'en-IN', 'educationalCredentialAwarded' => 'Certificate of completion',
    'hasCourseInstance' => ['@type' => 'CourseInstance', 'courseMode' => preg_match('/online/i', $p['mode'] ?? '') ? 'online' : 'blended', 'courseWorkload' => 'P' . $days . 'D', 'duration' => 'P' . $days . 'D']];
  if (!empty($p['skills'])) $course['teaches'] = implode(', ', array_slice($p['skills'], 0, 12));
  if ((int)($site['fee'] ?? 0) > 0) $course['offers'] = ['@type' => 'Offer', 'category' => 'Paid', 'price' => (string)(int)$site['fee'], 'priceCurrency' => 'INR', 'availability' => 'https://schema.org/InStock', 'url' => $url];
  $crumb = ['@context' => 'https://schema.org', '@type' => 'BreadcrumbList', 'itemListElement' => [
    ['@type' => 'ListItem', 'position' => 1, 'name' => 'Home', 'item' => $o . '/'], ['@type' => 'ListItem', 'position' => 2, 'name' => 'Programs', 'item' => $o . '/programs'], ['@type' => 'ListItem', 'position' => 3, 'name' => $p['name'], 'item' => $url]]];
  $img = $o . '/img/og.png';
  $head = "<!--seo-->\n<title>" . seo_e($title) . "</title>\n<meta name=\"description\" content=\"" . seo_e($desc) . "\">\n<meta name=\"robots\" content=\"index,follow,max-image-preview:large,max-snippet:-1\">\n<link rel=\"canonical\" href=\"" . seo_e($url) . "\">\n"
    . '<meta property="og:type" content="website"><meta property="og:site_name" content="' . seo_e(SEO_SITE) . '"><meta property="og:locale" content="en_IN">' . "\n"
    . '<meta property="og:title" content="' . seo_e($title) . '"><meta property="og:description" content="' . seo_e($desc) . '"><meta property="og:url" content="' . seo_e($url) . '"><meta property="og:image" content="' . seo_e($img) . '">' . "\n"
    . '<meta name="twitter:card" content="summary_large_image"><meta name="twitter:title" content="' . seo_e($title) . '"><meta name="twitter:description" content="' . seo_e($desc) . '"><meta name="twitter:image" content="' . seo_e($img) . '">' . "\n"
    . seo_ld($crumb) . "\n" . seo_ld($course) . "\n<!--/seo-->";
  $li = fn($a) => $a ? '<ul>' . implode('', array_map(fn($x) => '<li>' . seo_e($x) . '</li>', array_slice($a, 0, 12))) . '</ul>' : '';
  $body = '<noscript data-seo><main><h1>' . seo_e($p['name']) . ' Program</h1><p>' . seo_e($short) . '</p>'
    . (!empty($p['skills']) ? '<h2>Skills you will learn</h2>' . $li($p['skills']) : '') . (!empty($p['careers']) ? '<h2>Career roles</h2>' . $li($p['careers']) : '')
    . '<nav aria-label="Main"><a href="/">Home</a> · <a href="/programs">Programs</a> · <a href="/about">About</a> · <a href="/contact">Contact</a> · <a href="/register">Apply now</a></nav></main></noscript>';
  $html = file_get_contents($tpl);
  $html = preg_replace(['#<!--seo-->.*?<!--/seo-->\s*#s', '#<noscript data-seo>.*?</noscript>\s*#s', '#<title>.*?</title>\s*#s', '#<meta name="description"[^>]*>\s*#'], '', $html);
  $html = preg_replace('#(<meta name="viewport"[^>]*>)#', '$1' . "\n" . str_replace('$', '\$', $head), $html, 1);
  $html = preg_replace('#<body([^>]*)>#', '<body$1>' . "\n" . str_replace('$', '\$', $body), $html, 1);
  header('Content-Type: text/html; charset=utf-8'); header('Cache-Control: no-cache');
  echo $html; exit;
}
