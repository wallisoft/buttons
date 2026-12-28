<?php
// The word game's referee and opponent (games/words.lua in Buttons). One question, one answer, nothing kept.
//
//   words.php?n=3&level=3&rack=aeinrst&b=<56 squares, row by row: a letter, or - for empty>&put=12,13,14
//
// b is the board with the player's new letters on it; put names the squares they are on (1 to 56). The answer:
//   {"n":3, "you":{"ok":true,"words":["HOUSE"],"score":14}, "me":{"put":[[20,"z"],...],"words":["ZEBRA"],"score":23}}
// you is null when nothing was put (the player swapped or passed); "ok":false comes with why, and then no move of
// the tablet's (me is null). me is null too when the tablet's letters make nothing.
//
// The words are the ENABLE list (public domain) with a few modern ones, two to eight letters (tools/wordlist.py).
// Each word carries how many books of a library it was found in, so the easier levels play only words people use.
// Thirty questions a minute from one address.
declare(strict_types=1);
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Cache-Control: no-store');
const COLS = 8, ROWS = 7, STAR = 27, ALL7 = 30, PER_MINUTE = 30;
const PREM = 'T..dd..T' . '.D....D.' . '..t..t..' . 'd..D...d' . '..t..t..' . '.D....D.' . 'T..dd..T';
const VAL = ['a' => 1, 'e' => 1, 'i' => 1, 'o' => 1, 'n' => 1, 'r' => 1, 't' => 1, 'l' => 1, 's' => 1, 'u' => 2, 'd' => 2, 'g' => 2, 'b' => 3, 'c' => 3,
             'm' => 3, 'p' => 3, 'f' => 4, 'h' => 4, 'v' => 4, 'w' => 4, 'y' => 4, 'k' => 5, 'j' => 8, 'x' => 8, 'q' => 9, 'z' => 9];
const ENOUGH = [1 => 150, 2 => 60, 3 => 15, 4 => 3, 5 => 0];       // a level plays words found in at least this many books
function out(int $code, array $a): never { http_response_code($code); echo json_encode($a); exit; }

$b = (string)($_GET['b'] ?? '');
$put = (string)($_GET['put'] ?? '');
$rack = (string)($_GET['rack'] ?? '');
$level = max(1, min(5, (int)($_GET['level'] ?? 3)));
if (!preg_match('/^[a-z-]{56}$/', $b) || !preg_match('/^[a-z]{0,7}$/', $rack) || ($put !== '' && !preg_match('/^\d{1,2}(,\d{1,2}){0,6}$/', $put)))
    out(400, ['error' => 'not a board']);

$dir = sys_get_temp_dir() . '/words-api';
@mkdir($dir, 0700);
$fh = fopen($dir . '/ip-' . sha1($_SERVER['HTTP_CF_CONNECTING_IP'] ?? $_SERVER['REMOTE_ADDR'] ?? ''), 'c+');
flock($fh, LOCK_EX);
$now = time();
$times = array_values(array_filter(array_map('intval', explode(' ', (string)stream_get_contents($fh))), fn($t) => $t > $now - 60));
if (count($times) >= PER_MINUTE) { flock($fh, LOCK_UN); out(429, ['error' => 'busy', 'why' => 'too many turns in a minute']); }
$times[] = $now;
ftruncate($fh, 0); rewind($fh); fwrite($fh, implode(' ', $times)); flock($fh, LOCK_UN); fclose($fh);

$data = getenv('WORDS_DATA') ?: '/var/www/html/api.tiny-web.uk/data/words';
$W = require $data . '/words.php';
$A = require $data . '/grams.php';

/** The run of letters through square $i, across ($d = 1) or down ($d = COLS): its squares, first to last. */
function run(array $g, int $i, int $d): array {
    $ok = fn(int $a, int $b) => $b >= 0 && $b < COLS * ROWS && ($d === COLS || intdiv($a, COLS) === intdiv($b, COLS));
    $a = $i;
    while ($ok($a, $a - $d) && $g[$a - $d] !== '') $a -= $d;
    $cells = [$a];
    while ($ok($a, $a + $d) && $g[$a + $d] !== '') { $a += $d; $cells[] = $a; }
    return $cells;
}
/** New letters ($new: square => letter) put on board $g: [true, words, score, fewest books] or [false, why]. */
function judge(array $g, array $new, array $W): array {
    $sq = array_keys($new);
    $rows = array_unique(array_map(fn($i) => intdiv($i, COLS), $sq));
    $cols = array_unique(array_map(fn($i) => $i % COLS, $sq));
    if (count($rows) > 1 && count($cols) > 1) return [false, 'The letters must be in one line'];
    $empty = !array_filter($g, fn($l) => $l !== '');
    foreach ($new as $i => $l) $g[$i] = $l;
    $d = count($rows) > 1 ? COLS : 1;                          // down only if they are in different rows
    if (count($sq) === 1 && count(run($g, $sq[0], 1)) < 2) $d = COLS;
    $main = run($g, $sq[0], $d);
    if (array_diff($sq, $main)) return [false, 'The letters must make one word, with no gaps'];
    $found = count($main) > 1 ? [$main] : [];
    foreach ($sq as $i) { $c = run($g, $i, $d === 1 ? COLS : 1); if (count($c) > 1) $found[] = $c; }
    if (!$found) return [false, 'A word needs two letters or more'];
    if ($empty) { if (!isset($new[STAR])) return [false, 'The first word must cover the star']; }
    else {
        $joined = false;
        foreach ($found as $c) foreach ($c as $i) if (!isset($new[$i])) $joined = true;
        if (!$joined) return [false, 'The word must join on to letters already there'];
    }
    $words = []; $score = 0; $books = PHP_INT_MAX;
    foreach ($found as $c) {
        $w = ''; $sum = 0; $times = 1;
        foreach ($c as $i) {
            $w .= $g[$i];
            $p = isset($new[$i]) ? PREM[$i] : '.';
            $sum += VAL[$g[$i]] * ($p === 'd' ? 2 : ($p === 't' ? 3 : 1));
            $times *= $p === 'D' ? 2 : ($p === 'T' ? 3 : 1);
        }
        if (!isset($W[$w])) return [false, strtoupper($w) . ' is not in the word list'];
        $words[] = strtoupper($w); $score += $sum * $times; $books = min($books, $W[$w]);
    }
    return [true, $words, $score + (count($sq) === 7 ? ALL7 : 0), $books];
}

$g = array_map(fn($ch) => $ch === '-' ? '' : $ch, str_split($b));
$you = null;
if ($put !== '') {
    $new = [];
    foreach (explode(',', $put) as $n) {
        $i = (int)$n - 1;
        if ($i < 0 || $i >= COLS * ROWS || $g[$i] === '' || isset($new[$i])) out(400, ['error' => 'not a board']);
        $new[$i] = $g[$i];
    }
    $before = $g;
    foreach ($new as $i => $l) $before[$i] = '';
    $j = judge($before, $new, $W);
    $you = $j[0] ? ['ok' => true, 'words' => $j[1], 'score' => $j[2]] : ['ok' => false, 'why' => $j[1]];
    if (!$j[0]) out(200, ['n' => (int)($_GET['n'] ?? 0), 'you' => $you, 'me' => null]);
}

// the tablet's turn: every place a word could go, and every word its letters make there
$mine = str_split($rack);
sort($mine);
$subs = [];                                                    // its letters, taken 1, 2, ... at a time (each lot once)
for ($m = 1; $m < (1 << count($mine)); $m++) {
    $s = '';
    foreach ($mine as $k => $l) if ($m >> $k & 1) $s .= $l;
    $subs[strlen($s)][$s] = true;
}
$bare = !array_filter($g, fn($l) => $l !== '');
$plays = [];
foreach ([1, COLS] as $d) {
    $lines = $d === 1 ? ROWS : COLS; $len = $d === 1 ? COLS : ROWS; $across = $d === 1 ? COLS : 1;
    for ($ln = 0; $ln < $lines; $ln++) {
        $at = fn(int $k) => $d === 1 ? $ln * COLS + $k : $k * COLS + $ln;
        for ($s = 0; $s < $len - 1; $s++) {
            if ($s > 0 && $g[$at($s - 1)] !== '') continue;
            for ($e = $s + 1; $e < $len; $e++) {
                if ($e < $len - 1 && $g[$at($e + 1)] !== '') continue;
                $fixed = ''; $gaps = []; $joins = false;
                for ($k = $s; $k <= $e; $k++) {
                    $i = $at($k);
                    if ($g[$i] !== '') { $fixed .= $g[$i]; $joins = true; continue; }
                    $gaps[] = $k - $s;
                    if ($bare) { if ($i === STAR) $joins = true; continue; }
                    foreach ([-$across, $across] as $step) {       // a letter beside this square, across the line?
                        $o = $i + $step;
                        if ($o >= 0 && $o < COLS * ROWS && ($across === COLS || intdiv($o, COLS) === intdiv($i, COLS)) && $g[$o] !== '') $joins = true;
                    }
                }
                $need = count($gaps);
                if (!$joins || $need === 0 || empty($subs[$need])) continue;
                foreach ($subs[$need] as $lot => $_) {
                    $key = str_split($fixed . $lot);
                    sort($key);
                    foreach (explode(' ', $A[implode('', $key)] ?? '') as $w) {
                        if ($w === '') continue;
                        $fits = true;
                        for ($k = 0; $k <= $e - $s; $k++) { $l = $g[$at($s + $k)]; if ($l !== '' && $l !== $w[$k]) { $fits = false; break; } }
                        if (!$fits) continue;
                        $new = [];
                        foreach ($gaps as $k) $new[$at($s + $k)] = $w[$k];
                        $j = judge($g, $new, $W);
                        if ($j[0]) $plays[] = ['new' => $new, 'words' => $j[1], 'score' => $j[2], 'books' => $j[3]];
                    }
                }
            }
        }
    }
}
$me = null;
if ($plays) {
    $known = array_values(array_filter($plays, fn($p) => $p['books'] >= ENOUGH[$level]));
    $from = $known ?: $plays;
    usort($from, fn($x, $y) => $y['score'] <=> $x['score']);     // best first
    $n = count($from);
    [$lo, $hi] = match (true) {
        !$known && $level <= 2 => [$n - 1, $n - 1],              // (nothing well known: its least)
        $level >= 4 => [0, 0],                                   // hard: its best
        $level === 3 => [0, intdiv($n, 4)],                      // medium: among its better ones
        $level === 2 => [intdiv($n, 3), intdiv(2 * $n, 3)],      // easy: middling
        default => [intdiv($n, 2), $n - 1],                      // very easy: among its poorer ones
    };
    $p = $from[random_int(min($lo, $n - 1), min($hi, $n - 1))];
    $putMe = [];
    foreach ($p['new'] as $i => $l) $putMe[] = [$i + 1, $l];
    $me = ['put' => $putMe, 'words' => $p['words'], 'score' => $p['score']];
}
out(200, ['n' => (int)($_GET['n'] ?? 0), 'you' => $you, 'me' => $me]);
