# Games

A game is one Lua file of rules here, and a board that names it. The rules know nothing of screens, switches or
pressing: `host.lua` turns the game as it stands into the board's tiles, and Buttons does the rest, so every way of
pressing Buttons has (touch, one press, a sound, the head pointer, a switch) works in every game.

## What a rules file answers

    local G = { id = "noughts", name = "Noughts and Crosses", players = { "Crosses", "Noughts" } }
    function G.start(opt)        -- a new game: a table with b (the squares, row by row) and turn (1 or 2)
    function G.moves(s)          -- every move that can be made now: { to = square } or { from = square, to = square }
    function G.play(s, m)        -- the game after that move (a new table: s is left alone)
    function G.over(s, moves)    -- nil while it goes on; else { winner = 1, 2 or 0 (a draw), why = "three in a row" }
    function G.piece(s, i)       -- what is on square i, to draw: its mark and whose (nil: nothing)
    function G.dark(i)           -- whether square i is one of the dark ones
    return G

That is a whole game. Any of these make it better:

    G.size(s)        columns, rows (eight by eight unless it says)
    G.score(s, me)   how good the board is for a player: then the tablet can play it (G.level: how far it looks ahead)
    G.say(s, m, after)   a move in words, said aloud
    G.words = { piece = "a peg", to = "where it jumps to" }      what the status line asks for
    G.look = { light =, dark =, to =, lit =, marks = { "#...", "#..." } }    its colours
    G.tile(s, i)     a square's own colour (a card showing, a counter)
    G.alone, G.solo, G.hidden, G.sizes, G.levels, G.aim, G.sweep, G.alert: see pairs.lua, slide.lua, chess.lua, four.lua

`noughts.lua` is the shortest to read (56 lines); `four.lua` is the next step up.

A game of speed has a clock of its own:

    G.tick(s, ms)    called ten times a second while the board is on show: nil if nothing has happened, or the game as
                     it now is (a card turned, time run out), and a few words to say aloud
    G.press(s)       the move that any press at all means (so one switch plays it, with no highlight to wait for)
    G.status(s)      its own words for the status line (a score, a countdown)

`snap.lua` is the one to read for those.

A game can mix the two kinds of move (a piece to pick up and put somewhere, and a square that is a move by itself),
and can have its moves judged somewhere else: `G.remote(s, level)` gives the address to ask and `G.answer(s, text)`
turns what comes back into a move (chess asks Stockfish this way). `G.tablet = true` is a game only ever played
against the tablet. `words.lua` (Word Cross) uses all three: its word list lives on the server (`server/words.php`,
made by `tools/wordlist.py`), which checks the player's word and finds the tablet's.

A game can carry a file too big for its rules: `G.carries = "wordlist.txt"` (a file beside Buttons.vml, named in its
`Carry=`), given to `G.carried(text)` once it is read; and `G.mind(s, level)` is the tablet's answer worked out there
and then. Word Cross carries its word list this way, so it plays with no internet; the server is what a copy without
the list falls back on.

## A friend far away

A game for two with no chance in how it is set out (draughts, four in a row, reversi, noughts and crosses, chess)
can be played between two tablets anywhere. "Against" has a third choice, Friend far away: both press at the same
moment and they are joined (`server/play.php`: within five seconds, only if exactly two pressed, no names, no
accounts). All that passes between them is moves, and each tablet checks a move against the rules before playing
it. Both are shown the same picture, so friends on the phone know they have each other. `tests/far.lua` plays one
side for real.

## Adding one

1. Copy `noughts.lua` to `snap.lua` and change its rules. Try them with no screen at all: `lua tests/rules.lua`-style
   checks (start a game, ask for the moves, play one, see who has won).
2. Add its name to `games/index.json`.
3. Give it a board, `boards/snap.json`: `{ "id": "snap", "name": "Snap", "game": "snap", "bar": { "name": "Games", "do": "go:games" }, "tiles": [] }`,
   list that in `boards/index.json`, and put a tile for it on `boards/games.json`: `{ "name": "Snap", "do": "go:snap" }`.
4. `python3 tools/boards.py` puts it all in the app (and in every pack).

Rules come with the app, from this folder: a board fetched as "the latest tiles" can name a game the app already
has, but cannot bring one.

## What fits

Turns on a grid (someone chooses a square, or a piece and then a square, and the game moves on): draughts, chess,
pairs, patience games, battleships, word and number puzzles. And, with `tick`, games against the clock: Snap, a
reaction game, a quiz with a time limit, anything that deals or counts down by itself.

## Friends

A tablet has a secret of its own (the server gives it one the first time a friend far away is pressed for), a picture
(one of twelve, changed on the Friends board) and, if someone types one, a name of at most twelve letters, digits and
spaces. Two who join by pressing together are told each other's name and picture and nothing else. If both then choose
"Keep as friend" they are friends, and each has the other on their Friends board. Only a friend can ask for a game
without pressing together: the asking shows on the status line while the games are on show, any press (or a touch on
the line) is yes, and it lapses after a minute. "Forget a friend" ends it for both. Nothing anyone writes, other than
that name, ever reaches another person. Tested by tests/far.lua against the live server.
