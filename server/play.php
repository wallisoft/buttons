<?php
// Two people far apart, joined up to play a game by pressing at the same moment: no names, no accounts, no words.
//
//   play.php?a=go&game=four            I pressed.            -> {"ok":true,"me":"<my secret>"}
//   play.php?a=who&me=SECRET           Am I joined yet?      -> {"state":"waiting"} | {"state":"joined","seat":1,"picture":7}
//                                                               | {"state":"crowded"} | {"state":"expired"}
//   play.php?a=move&me=SECRET&n=5&m=12-20   My move, the 5th of the game.   -> {"ok":true}
//   play.php?a=moves&me=SECRET&after=4      The moves after the 4th.        -> {"moves":[{"n":5,"seat":2,"m":"12-20"}],"gone":false}
//   play.php?a=leave&me=SECRET              I have left.
//
// How two are joined (the same idea as TinyRDP's): both press within five seconds of each other, for the same game.
// If exactly two pressed, they are joined; if three or more did, nobody is, and they press again. Nothing says who
// anyone is. Each side is then shown the same picture, so two friends on the phone can tell they have each other
// and not a stranger who happened to press just then.
//
// What can pass between them: a move, as one or two square numbers ("12" or "12-20"), or the word "new". Nothing
// else is taken. Each app checks a move against the rules before playing it, so the worst a stranger or a meddler can
// do is play legal moves, or leave. The guardrails, since anyone can call this:
//   - a secret of 32 random letters and digits for each player; only its holder can move or read
//   - presses limited to 12 a minute from one address; everything else to 240 a minute
//   - at most 600 moves in a game; a game nobody has touched for two hours is cleared away
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Cache-Control: no-store');
const WINDOW_MS = 5000;       // pressed within five seconds of each other
const GIVE_UP_MS = 25000;     // a press that has waited this long has expired
const PICTURES = 12;          // how many pictures the apps have to show (they keep the list)
const GAMES = ['draughts', 'four', 'reversi', 'noughts', 'chess'];

function out(int $code, array $a): void { http_response_code($code); echo json_encode($a); exit; }
function now_ms(): int { return (int)floor(microtime(true) * 1000); }

$dir = '/var/www/html/api.tiny-web.uk/data';
$db = new PDO("sqlite:$dir/play.sqlite");
$db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
$db->exec('PRAGMA journal_mode=WAL; PRAGMA busy_timeout=3000');
$db->exec('CREATE TABLE IF NOT EXISTS players (me TEXT PRIMARY KEY, game TEXT, at INTEGER, ip TEXT, state TEXT, room TEXT, seat INTEGER, seen INTEGER)');
$db->exec('CREATE TABLE IF NOT EXISTS rooms (room TEXT PRIMARY KEY, game TEXT, picture INTEGER, made INTEGER, touched INTEGER, gone INTEGER DEFAULT 0)');
$db->exec('CREATE TABLE IF NOT EXISTS moves (room TEXT, n INTEGER, seat INTEGER, m TEXT, PRIMARY KEY (room, n))');
$db->exec('CREATE TABLE IF NOT EXISTS calls (ip TEXT, what TEXT, at INTEGER)');
$db->exec('CREATE INDEX IF NOT EXISTS calls_ip ON calls (ip, at)');

$a = (string)($_GET['a'] ?? '');
$ip = $_SERVER['HTTP_CF_CONNECTING_IP'] ?? $_SERVER['REMOTE_ADDR'] ?? '';
$now = now_ms();

// how often this address is calling
$what = $a === 'go' ? 'go' : 'other';
$q = $db->prepare('SELECT COUNT(*) FROM calls WHERE ip=? AND what=? AND at>?');
$q->execute([$ip, $what, $now - 60000]);
if ((int)$q->fetchColumn() >= ($what === 'go' ? 12 : 240)) out(429, ['ok' => false, 'error' => 'busy']);
$db->prepare('INSERT INTO calls (ip, what, at) VALUES (?,?,?)')->execute([$ip, $what, $now]);
if (random_int(1, 100) === 1) {                          // its own old notes, tidied
    $db->prepare('DELETE FROM calls WHERE at<?')->execute([$now - 3600000]);
    $old = $now - 7200000;
    $db->prepare('DELETE FROM moves WHERE room IN (SELECT room FROM rooms WHERE touched<?)')->execute([$old]);
    $db->prepare('DELETE FROM players WHERE at<? AND (room IS NULL OR room IN (SELECT room FROM rooms WHERE touched<?))')->execute([$old, $old]);
    $db->prepare('DELETE FROM rooms WHERE touched<?')->execute([$old]);
}

if ($a === 'go') {
    $game = (string)($_GET['game'] ?? '');
    if (!in_array($game, GAMES, true)) out(400, ['ok' => false, 'error' => 'not a game for two far apart']);
    $me = bin2hex(random_bytes(16));
    $db->prepare("INSERT INTO players (me, game, at, ip, state, seen) VALUES (?,?,?,?,'waiting',?)")->execute([$me, $game, $now, $ip, $now]);
    out(200, ['ok' => true, 'me' => $me]);
}

$me = (string)($_GET['me'] ?? '');
if (!preg_match('/^[0-9a-f]{32}$/', $me)) out(400, ['ok' => false, 'error' => 'who?']);
$q = $db->prepare('SELECT * FROM players WHERE me=?');
$q->execute([$me]);
$p = $q->fetch(PDO::FETCH_ASSOC);
if (!$p) out(404, ['ok' => false, 'error' => 'who?']);

if ($a === 'who') {
    if ($p['state'] === 'waiting') {
        $db->exec('BEGIN IMMEDIATE');                     // (one at a time: two can never both be given the same partner)
        $q = $db->prepare('SELECT * FROM players WHERE me=?');
        $q->execute([$me]);
        $p = $q->fetch(PDO::FETCH_ASSOC);
        if ($p['state'] === 'waiting') {
            $q = $db->prepare("SELECT me, at FROM players WHERE me<>? AND game=? AND state='waiting' AND ABS(at-?)<?");
            $q->execute([$me, $p['game'], $p['at'], WINDOW_MS]);
            $others = $q->fetchAll(PDO::FETCH_ASSOC);
            if (count($others) > 1) {                     // too many pressed at once to be sure who meant whom: nobody is joined
                $db->prepare("UPDATE players SET state='crowded' WHERE me=?")->execute([$me]);
                foreach ($others as $o) $db->prepare("UPDATE players SET state='crowded' WHERE me=?")->execute([$o['me']]);
                $p['state'] = 'crowded';
            } elseif (count($others) === 1) {
                $o = $others[0];
                $room = bin2hex(random_bytes(12));
                $first = ((int)$p['at'] <= (int)$o['at']);     // whoever pressed first has the first move
                $db->prepare('INSERT INTO rooms (room, game, picture, made, touched) VALUES (?,?,?,?,?)')->execute([$room, $p['game'], random_int(1, PICTURES), $now, $now]);
                $db->prepare("UPDATE players SET state='joined', room=?, seat=? WHERE me=?")->execute([$room, $first ? 1 : 2, $me]);
                $db->prepare("UPDATE players SET state='joined', room=?, seat=? WHERE me=?")->execute([$room, $first ? 2 : 1, $o['me']]);
                $p['state'] = 'joined'; $p['room'] = $room; $p['seat'] = $first ? 1 : 2;
            } elseif ($now - (int)$p['at'] > GIVE_UP_MS) {
                $db->prepare("UPDATE players SET state='expired' WHERE me=?")->execute([$me]);
                $p['state'] = 'expired';
            }
        }
        $db->exec('COMMIT');
    }
    if ($p['state'] !== 'joined') out(200, ['state' => $p['state']]);
    $q = $db->prepare('SELECT picture FROM rooms WHERE room=?');
    $q->execute([$p['room']]);
    out(200, ['state' => 'joined', 'seat' => (int)$p['seat'], 'picture' => (int)$q->fetchColumn()]);
}

if ($p['state'] !== 'joined') out(409, ['ok' => false, 'error' => 'not joined']);
$room = $p['room'];
$db->prepare('UPDATE rooms SET touched=? WHERE room=?')->execute([$now, $room]);
$db->prepare('UPDATE players SET seen=? WHERE me=?')->execute([$now, $me]);

if ($a === 'move') {
    $n = (int)($_GET['n'] ?? 0);
    $m = (string)($_GET['m'] ?? '');
    if ($n < 1 || $n > 600 || !preg_match('/^(new|[0-9]{1,2}(-[0-9]{1,2})?)$/', $m)) out(400, ['ok' => false, 'error' => 'not a move']);
    $q = $db->prepare('SELECT COALESCE(MAX(n),0) FROM moves WHERE room=?');
    $q->execute([$room]);
    if ($n !== (int)$q->fetchColumn() + 1) out(409, ['ok' => false, 'error' => 'out of turn']);
    try { $db->prepare('INSERT INTO moves (room, n, seat, m) VALUES (?,?,?,?)')->execute([$room, $n, (int)$p['seat'], $m]); }
    catch (PDOException $e) { out(409, ['ok' => false, 'error' => 'out of turn']); }
    out(200, ['ok' => true]);
}
if ($a === 'moves') {
    $after = max(0, (int)($_GET['after'] ?? 0));
    $q = $db->prepare('SELECT n, seat, m FROM moves WHERE room=? AND n>? ORDER BY n LIMIT 50');
    $q->execute([$room, $after]);
    $moves = array_map(fn($r) => ['n' => (int)$r['n'], 'seat' => (int)$r['seat'], 'm' => $r['m']], $q->fetchAll(PDO::FETCH_ASSOC));
    // gone: the other has said so, or has not been heard from for a minute and a half
    $q = $db->prepare('SELECT r.gone, (SELECT seen FROM players WHERE room=r.room AND me<>?) AS theirs FROM rooms r WHERE r.room=?');
    $q->execute([$me, $room]);
    $r = $q->fetch(PDO::FETCH_ASSOC);
    out(200, ['moves' => $moves, 'gone' => ((int)$r['gone'] === 1) || ($now - (int)$r['theirs'] > 90000)]);
}
if ($a === 'leave') {
    $db->prepare('UPDATE rooms SET gone=1 WHERE room=?')->execute([$room]);
    out(200, ['ok' => true]);
}
out(400, ['ok' => false, 'error' => 'what?']);
