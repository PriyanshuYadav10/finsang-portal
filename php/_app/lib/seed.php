<?php
/* First-run seeding (programs, settings, admin) and optional demo data. Content comes from seed/*.json (exported from the Node edition). */
require_once __DIR__ . '/auth.php';
require_once __DIR__ . '/mail.php';

function seed_base(string $adminEmail, string $adminPass, string $adminName = 'Administrator'): void {
  $base = jdec(file_get_contents(dirname(__DIR__) . '/seed/base.json'));
  if (store::count('programs') === 0) foreach ($base['programs'] as $p) store::put('programs', $p['id'], $p);
  if (!store::get('settings', 'site')) store::put('settings', 'site', ['id' => 'site', 'fee' => 19999, 'mrp' => 35000, 'email' => 'info@finsang.in', 'phone' => '+91 9929760623', 'address' => 'Finsang India Digital Solution Pvt. Ltd., Jaipur, Rajasthan', 'applicationsOpen' => true]);
  if (!store::get('settings', 'criteria')) store::put('settings', 'criteria', ['id' => 'criteria', 'progress' => 80, 'score' => 60, 'attendance' => 75]);
  store::put('settings', 'migrations', ['id' => 'migrations', 'v' => 11]);
  if (users::countRole('admin') === 0) users::create(strtolower($adminEmail), $adminName, 'admin', [], hash_password($adminPass));
}

/* One-time updates for sites installed earlier. v3: add any starter program that is missing (for example the
   Entrepreneurship track) without touching programs that already exist, so admin edits are never overwritten. */
function run_migrations(): void {
  $m = store::get('settings', 'migrations');
  $v = (int)($m['v'] ?? 0);
  if ($m && $v >= 11) return;
  if ($m && $v < 11) { try { mail_ensure_table(); } catch (Throwable $e) { error_log('[finsang] mail table: ' . $e->getMessage()); } }
  if ($m && $v < 9) { try { pdo()->exec('ALTER TABLE users ADD COLUMN perms TEXT NULL'); } catch (Throwable $e) { /* column already exists */ } }
  $base = jdec(file_get_contents(dirname(__DIR__) . '/seed/base.json'));
  if ($m && $v < 3) foreach ($base['programs'] as $p) if (!store::get('programs', $p['id'])) { $p['order'] = store::count('programs'); store::put('programs', $p['id'], $p); }
  /* v4: Banking & Finance and E commerce content; v5: Software Development and UI/UX content.
     A track is skipped where an admin already uploaded files; existing assignments are kept when students have submitted work. */
  $ids = [];
  if ($m && $v < 4) array_push($ids, 'sales-business-development', 'ecommerce-management');
  if ($m && $v < 5) array_push($ids, 'software-development', 'ui-ux-designing');
  if ($m && $v < 6) array_push($ids, 'entrepreneurship');
  if ($m && $v < 7) array_push($ids, 'digital-marketing');
  foreach ($ids as $id) {
    $old = store::get('programs', $id); $new = null;
    foreach ($base['programs'] as $p) if ($p['id'] === $id) $new = $p;
    if (!$old || !$new) continue;
    $hasFiles = false;
    foreach (($old['modules'] ?? []) as $mod) {
      foreach (($mod['videos'] ?? []) as $vd) if (!empty($vd['fileId'])) $hasFiles = true;
      foreach (($mod['docs'] ?? []) as $dc) if (!empty($dc['fileId'])) $hasFiles = true;
    }
    if ($hasFiles) continue;
    $hasSubs = false;
    foreach (store::all('submissions') as $sb) if (($sb['pid'] ?? '') === $id) { $hasSubs = true; break; }
    $new['order'] = $old['order'] ?? 0; $new['published'] = ($old['published'] ?? true) !== false; $new['mentor'] = $old['mentor'] ?? '';
    if ($hasSubs) $new['assignments'] = $old['assignments'] ?? $new['assignments'];
    store::put('programs', $id, $new);
  }
  if ($m && $v < 8) foreach (['programs', 'jobs', 'announcements', 'settings'] as $c) foreach (store::all($c) as $d) {
    $j = json_encode($d, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    $f = str_replace(['E-commerce', 'e-commerce', 'E-Commerce', 'E-COMMERCE'], ['E commerce', 'e commerce', 'E Commerce', 'E COMMERCE'], $j);
    if ($f !== $j) store::put($c, $d['id'], json_decode($f, true));
  }
  if ($m && $v < 10) {
    foreach (['jobs', 'programs', 'announcements'] as $c) foreach (store::all($c) as $d) {
      $j = json_encode($d, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES); $f = str_replace('Growtech E commerce Service', 'Growtech Ecommerce Service', $j);
      if ($f !== $j) store::put($c, $d['id'], json_decode($f, true));
    }
    $ct = store::get('settings', 'content');
    if ($ct && is_array($ct['partners'] ?? null)) {
      foreach ($ct['partners'] as $i => $p) if (($p['id'] ?? '') === 'growth') {
        if (($p['name'] ?? '') === 'Growtech E commerce Service') $ct['partners'][$i]['name'] = 'Growtech Ecommerce Service';
        if (($p['desc'] ?? '') === "E commerce partner providing real-world marketplace, catalog and campaign exposure through sample briefs and industry sessions.") $ct['partners'][$i]['desc'] = "A Jaipur and Surat-based e commerce service provider offering practical industry exposure, marketplace expertise and business growth insights. Our objective is to familiarise participants with real-world e commerce operations, marketplace management and digital marketing, and help them build the professional skills to succeed in the e commerce industry.";
        if (implode('|', $p['contrib'] ?? []) === "Campaign and marketplace briefs|Industry sessions on e commerce and growth|Practical campaign and store assignments|Hiring conversations for e commerce roles") $ct['partners'][$i]['contrib'] = ["Guidance on e commerce campaigns and marketplace strategies", "Industry sessions on e commerce trends and business growth", "Practical assignments in marketplace operations, catalog management and campaign execution", "Career guidance and recruitment opportunities in the e commerce industry"];
      }
      store::put('settings', 'content', $ct);
    }
  }
  store::put('settings', 'migrations', ['id' => 'migrations', 'v' => 11]);
}

function seed_demo(): void {
  $d = jdec(file_get_contents(dirname(__DIR__) . '/seed/demo.json'));
  $demoHash = hash_password('demo123'); $dayShift = null;
  foreach ($d['users'] as [$email, $name, $role, $pw, $programs]) if (!users::byEmail($email)) users::create($email, $name, $role, $programs, hash_password($pw));
  foreach ($d['docs'] as $coll => $docs) foreach ($docs as $doc) {
    if (($doc['passHash'] ?? '') === '__DEMO__') $doc['passHash'] = $demoHash;
    if (!store::get($coll, $doc['id'])) store::put($coll, $doc['id'], $doc);
  }
}
