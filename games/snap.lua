-- Snap, as a game file, and the first game of speed: cards are turned over one at a time, by the clock, and when the
-- two on show match, whoever says Snap first takes the pile. Against the tablet, which is quick but not instant. A
-- touch on either card is "Snap"; so is any press at all (press, below), which makes it a one-switch game. Saying it
-- when they do not match gives the pile away. When the cards run out, whoever holds more has won.
-- The clock is tick(s, ms): the host calls it ten times a second, and it gives back the game as it now is whenever
-- something has happened (a card turned, the tablet's snap), with a few words to say aloud.
local S = { id = "snap", name = "Snap", players = { "You", "The tablet" }, alone = true, solo = true, hidden = true, scale = 0.6,
            look = { dark = "#115E59", light = "#115E59", to = "#115E59", marks = { "#1C1917", "#1C1917" } } }
local FACES = { { "🐶", "dog" }, { "🐱", "cat" }, { "🍎", "apple" }, { "⭐", "star" }, { "🚗", "car" }, { "🌻", "sunflower" } }
local EACH = 5                                             -- five of each picture
-- How hard: how long a card stays before the next (pace), and how long the tablet takes to notice a pair (between
-- quick and slow, in milliseconds). A level is how the game is set out, so changing it starts a new one (restart).
S.restart = true
S.levels = { { name = "Very easy", pace = 3000, quick = 2600, slow = 3600 }, { name = "Easy", pace = 2200, quick = 1700, slow = 2500 },
             { name = "Medium", pace = 1700, quick = 1100, slow = 1700 }, { name = "Hard", pace = 1400, quick = 700, slow = 1100 },
             { name = "Very hard", pace = 1100, quick = 400, slow = 700 } }

local function copy(s)
  local t = {}
  for k, v in pairs(s) do t[k] = v end
  t.score = { s.score[1], s.score[2] }
  return t
end
function S.size() return 2, 1 end
function S.start(opt)
  local lv = (opt and opt.level) or S.levels[2]
  local deck = {}
  for f = 1, #FACES do for _ = 1, EACH do deck[#deck + 1] = f end end
  for k = #deck, 2, -1 do local j = math.random(k) deck[k], deck[j] = deck[j], deck[k] end
  -- b: the two cards on show (0: none yet). at: the next card of the deck. pile: how many are on the table.
  return { b = { 0, 0 }, deck = deck, at = 1, pile = 0, score = { 0, 0 }, turn = 1, t = 0, react = 0,
           pace = lv.pace or 2200, quick = lv.quick or 1700, slow = lv.slow or 2500 }
end
local function pair(s) return s.b[1] ~= 0 and s.b[1] == s.b[2] end
function S.moves(s)
  if s.done or s.b[2] == 0 then return {} end              -- (nothing to snap at before two cards are down)
  return { { to = 1 }, { to = 2 } }
end
function S.press(s) return S.moves(s)[1] end               -- any press at all is "Snap"
local function take(s, who)                                -- the pile goes to a player, and the table is cleared
  local t = copy(s)
  t.score[who] = t.score[who] + t.pile
  t.pile, t.b, t.t, t.took = 0, { 0, 0 }, 0, who
  return t
end
function S.play(s) return take(s, pair(s) and 1 or 2) end  -- right: the pile is yours; wrong: it is the tablet's
function S.say(s, m, after) return pair(s) and ("Snap! " .. s.pile .. " cards to you") or "Not a pair: the tablet takes them" end
function S.tick(s, ms)
  if s.done then return nil end
  local t = s.t + ms
  if pair(s) and t >= s.react then                         -- the tablet has seen it
    return take(s, 2), "Snap, says the tablet"
  end
  if t < s.pace then s.t = t return nil end                  -- (only the clock has moved: nothing to show)
  local n = copy(s)
  if n.at > #n.deck then                                   -- no more cards: what is on the table is nobody's
    n.done = true
    return n
  end
  n.b = { s.b[2], n.deck[n.at] }
  n.at, n.pile, n.t, n.took = n.at + 1, n.pile + 1, 0, nil
  n.react = s.quick + math.random(s.slow - s.quick)
  return n, FACES[n.b[2]][2]
end
function S.over(s)
  if not s.done then return nil end
  local a, b = s.score[1], s.score[2]
  if a == b then return { winner = 0, why = a .. " cards each" } end
  return { winner = a > b and 1 or 2, text = (a > b and "You win" or "The tablet wins") .. ", " .. math.max(a, b) .. " cards to " .. math.min(a, b) .. "." }
end
function S.status(s)                                       -- the status line: the score, and what to do
  return "Snap when they match!   You " .. s.score[1] .. ", tablet " .. s.score[2]
end
function S.piece(s, i)
  if s.b[i] == 0 then return nil end
  return FACES[s.b[i]][1], 1
end
function S.tile(s, i) if s.b[i] ~= 0 then return "#FAFAF9" end end
function S.dark() return true end
return S
