<?php
/* Email for the PHP edition: SMTP client (or Resend API, or PHP mail()), and the student onboarding sequence.
   Configure in _app/config.php:  'smtp_host', 'smtp_port' (465 SSL / 587 STARTTLS), 'smtp_user', 'smtp_pass', 'mail_from' ("Finsang <info@finsang.in>")
   or 'resend_key'. With only 'mail_from' set, PHP's built-in mail() is used. */
require_once __DIR__ . '/db.php';

function mail_ensure_table(): void {
  pdo()->exec("CREATE TABLE IF NOT EXISTS mailq(
    id INT AUTO_INCREMENT PRIMARY KEY, to_email VARCHAR(190) NOT NULL, to_name VARCHAR(190) NOT NULL DEFAULT '', kind VARCHAR(20) NOT NULL DEFAULT '',
    step VARCHAR(40) NOT NULL DEFAULT '', subject VARCHAR(255) NOT NULL, body MEDIUMTEXT NOT NULL, send_at BIGINT NOT NULL, sent_at BIGINT NULL,
    tries INT NOT NULL DEFAULT 0, status VARCHAR(12) NOT NULL DEFAULT 'queued', error VARCHAR(300) NOT NULL DEFAULT '', KEY(status, send_at)
  ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
}
function mail_cfg(): array {
  $from = (string)cfg('mail_from', '');
  if ($from === '' && cfg('smtp_user')) $from = 'Finsang <' . cfg('smtp_user') . '>';
  return ['host' => (string)cfg('smtp_host', ''), 'port' => (int)cfg('smtp_port', 465), 'user' => (string)cfg('smtp_user', ''), 'pass' => (string)cfg('smtp_pass', ''), 'from' => $from, 'resend' => (string)cfg('resend_key', '')];
}
function mail_configured(): bool { $c = mail_cfg(); return $c['from'] !== '' && ($c['resend'] !== '' || ($c['host'] !== '' && $c['user'] !== '' && $c['pass'] !== '') || (bool)cfg('mail_from')); }
function mail_via(): string { $c = mail_cfg(); return $c['resend'] !== '' ? 'Resend' : ($c['host'] !== '' ? 'SMTP ' . $c['host'] : 'PHP mail()'); }
function mail_clean($s): string { return trim(preg_replace('/[\r\n]+/', ' ', (string)$s)); }
function mail_addr(string $s): string { return preg_match('/<([^>]+)>/', $s, $m) ? trim($m[1]) : trim($s); }
function mail_esc($s): string { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }
function mail_raw(string $from, string $to, string $subject, string $text, string $html): string {
  $b = 'fs' . bin2hex(random_bytes(12)); $dom = explode('@', mail_addr($from))[1] ?? 'finsang.local';
  $w = fn($s) => rtrim(chunk_split(base64_encode($s), 76, "\r\n"));
  return implode("\r\n", ['From: ' . mail_clean($from), 'To: ' . mail_clean($to), 'Subject: =?UTF-8?B?' . base64_encode(mail_clean($subject)) . '?=', 'Date: ' . gmdate('D, d M Y H:i:s') . ' GMT',
    'Message-ID: <' . bin2hex(random_bytes(12)) . '@' . $dom . '>', 'MIME-Version: 1.0', 'Content-Type: multipart/alternative; boundary="' . $b . '"', '',
    '--' . $b, 'Content-Type: text/plain; charset=UTF-8', 'Content-Transfer-Encoding: base64', '', $w($text),
    '--' . $b, 'Content-Type: text/html; charset=UTF-8', 'Content-Transfer-Encoding: base64', '', $w($html), '--' . $b . '--', '']);
}
function smtp_send(array $c, string $from, string $to, string $data): void {
  $port = (int)$c['port'];
  $fp = @stream_socket_client(($port === 465 ? 'ssl://' : 'tcp://') . $c['host'] . ':' . $port, $en, $es, 20, STREAM_CLIENT_CONNECT);
  if (!$fp) throw new Exception('Could not connect to the mail server: ' . $es);
  stream_set_timeout($fp, 25);
  $rd = function () use ($fp) { $t = ''; while (($l = fgets($fp, 1024)) !== false) { $t .= $l; if (strlen($l) >= 4 && $l[3] === ' ') break; if (strlen(rtrim($l)) === 3) break; } return $t; };
  $cmd = function (?string $line, array $ok) use ($fp, $rd) {
    if ($line !== null) fwrite($fp, $line . "\r\n");
    $r = $rd(); $code = (int)substr($r, 0, 3);
    if (!in_array($code, $ok, true)) throw new Exception('SMTP ' . substr(trim($r), 0, 200));
    return $r;
  };
  try {
    $cmd(null, [220]);
    $r = $cmd('EHLO finsang.local', [250]);
    if ($port !== 465 && stripos($r, 'STARTTLS') !== false) {
      $cmd('STARTTLS', [220]);
      if (!stream_socket_enable_crypto($fp, true, STREAM_CRYPTO_METHOD_TLS_CLIENT)) throw new Exception('Could not start a secure mail connection.');
      $cmd('EHLO finsang.local', [250]);
    }
    $cmd('AUTH LOGIN', [334]); $cmd(base64_encode($c['user']), [334]); $cmd(base64_encode($c['pass']), [235]);
    $cmd('MAIL FROM:<' . mail_addr($from) . '>', [250]); $cmd('RCPT TO:<' . mail_addr($to) . '>', [250, 251]);
    $cmd('DATA', [354]);
    fwrite($fp, preg_replace('/^\./m', '..', str_replace(["\r\n", "\n"], "\r\n", $data)) . "\r\n.\r\n");
    $cmd(null, [250]);
    @fwrite($fp, "QUIT\r\n");
  } finally { @fclose($fp); }
}
function mail_send_now(string $to, string $name, string $subject, string $text, string $html): void {
  if (!mail_configured()) throw new Exception('Email is not configured on the server.');
  $c = mail_cfg();
  $dest = $name !== '' ? '"' . str_replace('"', '', mail_clean($name)) . '" <' . mail_clean($to) . '>' : mail_clean($to);
  if ($c['resend'] !== '') {
    $ch = curl_init('https://api.resend.com/emails');
    curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 20, CURLOPT_HTTPHEADER => ['Authorization: Bearer ' . $c['resend'], 'Content-Type: application/json'],
      CURLOPT_POSTFIELDS => json_encode(['from' => $c['from'], 'to' => [$dest], 'subject' => mail_clean($subject), 'text' => $text, 'html' => $html])]);
    $res = curl_exec($ch); $code = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE); curl_close($ch);
    if ($code < 200 || $code >= 300) throw new Exception('Resend ' . $code . ': ' . substr((string)$res, 0, 160));
    return;
  }
  if ($c['host'] !== '' && $c['user'] !== '' && $c['pass'] !== '') { smtp_send($c, $c['from'], $to, mail_raw($c['from'], $dest, $subject, $text, $html)); return; }
  $raw = mail_raw($c['from'], $dest, $subject, $text, $html);
  [$head, $bodyPart] = explode("\r\n\r\n", $raw, 2);
  $hl = array_values(array_filter(explode("\r\n", $head), fn($l) => !preg_match('/^(To|Subject):/i', $l)));
  if (!@mail($to, '=?UTF-8?B?' . base64_encode(mail_clean($subject)) . '?=', $bodyPart, implode("\r\n", $hl))) throw new Exception('PHP mail() could not send the message.');
}

/* ---------- onboarding sequence ---------- */
function mail_default_steps(): array { return jdec(file_get_contents(dirname(__DIR__) . '/seed/mail_steps.json')) ?: []; }
function mail_settings(): array {
  $s = store::get('settings', 'mail');
  return ['enabled' => $s ? ($s['enabled'] ?? true) !== false : true, 'steps' => ($s && !empty($s['steps']) && is_array($s['steps'])) ? $s['steps'] : mail_default_steps()];
}
function mail_base(): string { return rtrim((string)cfg('base_url', ''), '/') ?: ((is_https() ? 'https://' : 'http://') . ($_SERVER['HTTP_HOST'] ?? 'localhost')); }
function mail_vars(string $email, string $name, ?string $program): array {
  $site = store::get('settings', 'site') ?: []; $p = $program ? store::get('programs', $program) : null;
  return ['name' => $name, 'first_name' => explode(' ', $name !== '' ? $name : 'there')[0], 'email' => $email, 'program' => $p ? $p['name'] : ($program ?: 'your track'),
    'login_url' => mail_base() . '/login.html', 'support_email' => $site['email'] ?? 'info@finsang.in', 'support_phone' => $site['phone'] ?? ''];
}
function mail_fill(string $t, array $v): string { return preg_replace_callback('/\{(\w+)\}/', fn($m) => array_key_exists($m[1], $v) ? (string)$v[$m[1]] : $m[0], $t); }
function mail_link(string $s): string { return preg_replace('~(https?://[^\s<]+)~', '<a href="$1" style="color:#9a7a2e">$1</a>', $s); }
function mail_html(string $text): string {
  $out = '';
  foreach (preg_split('/\n{2,}/', $text) as $p) {
    $lines = explode("\n", $p);
    if (count(array_filter($lines, fn($l) => strncmp($l, '• ', strlen('• ')) === 0)) === count($lines))
      $out .= '<ul style="margin:0 0 16px;padding-left:20px">' . implode('', array_map(fn($l) => '<li style="margin:4px 0">' . mail_link(mail_esc(substr($l, strlen('• ')))) . '</li>', $lines)) . '</ul>';
    else $out .= '<p style="margin:0 0 16px">' . implode('<br>', array_map(fn($l) => mail_link(mail_esc($l)), $lines)) . '</p>';
  }
  return '<!doctype html><html><body style="margin:0;background:#f5f4ef;font-family:Arial,Helvetica,sans-serif;color:#11110f"><div style="max-width:600px;margin:0 auto;padding:24px 12px"><div style="background:#11110f;padding:18px 24px;border-bottom:3px solid #d4b36a"><span style="color:#d4b36a;font-size:20px;font-weight:bold;letter-spacing:.5px">Finsang 360°</span></div><div style="background:#fff;padding:28px 24px;font-size:15px;line-height:1.6">' . $out . '</div><div style="padding:14px 24px;font-size:12px;color:#6f6d66">You are receiving this because you joined the Finsang 360° Career Program.</div></div></body></html>';
}
function mail_onboard(array $st): int {
  $s = mail_settings(); if (!$s['enabled'] || empty($st['email'])) return 0;
  mail_ensure_table();
  $v = mail_vars($st['email'], (string)($st['name'] ?? ''), $st['program'] ?? null); $now = (int)(microtime(true) * 1000); $n = 0;
  q("DELETE FROM mailq WHERE to_email=? AND kind='onboard' AND status='queued'", [strtolower($st['email'])]);
  foreach ($s['steps'] as $x) {
    if (($x['on'] ?? true) === false) continue;
    q('INSERT INTO mailq(to_email,to_name,kind,step,subject,body,send_at) VALUES(?,?,?,?,?,?,?)', [strtolower($st['email']), mail_clean($st['name'] ?? ''), 'onboard', (string)($x['id'] ?? ''), substr(mail_fill((string)$x['subject'], $v), 0, 255), mail_fill((string)$x['body'], $v), $now + max(0, (int)($x['day'] ?? 0)) * 86400000]);
    $n++;
  }
  return $n;
}
function mail_profile_done(string $email): bool {
  $docs = array_filter(store::all('documents'), fn($d) => ($d['email'] ?? '') === $email && ($d['status'] ?? '') !== 'Rejected');
  foreach (['ID proof', 'Photograph', 'Resume / CV'] as $t) { $f = false; foreach ($docs as $d) if (($d['type'] ?? '') === $t) $f = true; if (!$f) return false; }
  return true;
}
function mail_learning(string $email): bool { $w = store::get('watched', $email); return !empty($w['map']); }
function mail_due(): bool {
  if (!mail_configured()) return false;
  try { return (int)q("SELECT COUNT(*) n FROM mailq WHERE status IN ('queued','sending') AND send_at<=? AND tries<3", [(int)(microtime(true) * 1000)])->fetch()['n'] > 0; } catch (Throwable $e) { return false; }
}
function mail_tick(): void {
  if (!mail_configured()) return;
  $now = (int)(microtime(true) * 1000);
  q("UPDATE mailq SET status='queued' WHERE status='sending' AND send_at<=?", [$now]);
  $rows = q("SELECT * FROM mailq WHERE status='queued' AND send_at<=? AND tries<3 ORDER BY send_at LIMIT 8", [$now])->fetchAll();
  foreach ($rows as $r) {
    $lease = q("UPDATE mailq SET status='sending', send_at=? WHERE id=? AND status='queued'", [$now + 600000, $r['id']]);
    if ($lease->rowCount() !== 1) continue;
    $stp = null; foreach (mail_settings()['steps'] as $x) if (($x['id'] ?? '') === $r['step']) $stp = $x;
    if ($r['kind'] === 'onboard' && $stp && ((($stp['cond'] ?? '') === 'profile' && mail_profile_done($r['to_email'])) || (($stp['cond'] ?? '') === 'learning' && mail_learning($r['to_email'])))) {
      q("UPDATE mailq SET status='skipped', error='Already done' WHERE id=?", [$r['id']]); continue;
    }
    try { mail_send_now($r['to_email'], $r['to_name'], $r['subject'], $r['body'], mail_html($r['body'])); q("UPDATE mailq SET status='sent', sent_at=?, tries=tries+1, error='' WHERE id=?", [(int)(microtime(true) * 1000), $r['id']]); }
    catch (Throwable $e) { $t = (int)$r['tries'] + 1; q('UPDATE mailq SET tries=?, status=?, error=?, send_at=? WHERE id=?', [$t, $t >= 3 ? 'failed' : 'queued', substr($e->getMessage(), 0, 300), (int)(microtime(true) * 1000) + $t * 300000, $r['id']]); }
  }
}
function mail_log(): array {
  mail_ensure_table();
  return ['pending' => (int)q("SELECT COUNT(*) n FROM mailq WHERE status IN ('queued','sending')")->fetch()['n'],
    'rows' => array_map(function ($r) { $r['send_at'] = (int)$r['send_at']; $r['sent_at'] = $r['sent_at'] === null ? null : (int)$r['sent_at']; return $r; }, q('SELECT id,to_email,to_name,step,subject,status,send_at,sent_at,error FROM mailq ORDER BY id DESC LIMIT 40')->fetchAll())];
}
