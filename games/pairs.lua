-- Pairs, as a game file: cards face down, two turned over at a time; a pair that matches stays up. From two by two
-- (two pairs) to eight by eight (thirty-two). One player counts the turns taken; two take turns, and a pair found
-- earns another go. A move is { to = the card to turn over }. Two that did not match stay showing until the next card
-- is turned, so there is as long as anyone wants to look at them.
local P = { id = "pairs", name = "Pairs", players = { "First player", "Second player" }, alone = true, hidden = true, sizes = { 2, 4, 6, 8 },
            words = { to = "a card" },
            look = { dark = "#115E59", light = "#115E59", to = "#0F766E", marks = { "#1C1917", "#1C1917" } } }
-- Pictures chosen to be told apart at a glance, small: different shapes and colours, nothing that looks like another.
local FACES = {
  { "🐶", "dog" }, { "🐱", "cat" }, { "🐸", "frog" }, { "🐵", "monkey" }, { "🐔", "chicken" }, { "🐧", "penguin" }, { "🐴", "horse" }, { "🐝", "bee" },
  { "🦋", "butterfly" }, { "🐢", "tortoise" }, { "🐙", "octopus" }, { "🐠", "fish" }, { "🍎", "apple" }, { "🍌", "banana" }, { "🍇", "grapes" }, { "🍓", "strawberry" },
  { "🍒", "cherries" }, { "🍋", "lemon" }, { "🍉", "watermelon" }, { "🥕", "carrot" }, { "⚽", "football" }, { "🚗", "car" }, { "🚀", "rocket" }, { "⭐", "star" },
  { "🌙", "moon" }, { "🌈", "rainbow" }, { "🔥", "fire" }, { "🎈", "balloon" }, { "🎁", "present" }, { "🔔", "bell" }, { "🌵", "cactus" }, { "🌻", "sunflower" },
}
P.faces = FACES

function P.size(s) return s.n, s.n end
function P.start(opt)
  local n = (opt and opt.size) or 4
  local picks, deck = {}, {}
  for k = 1, #FACES do picks[k] = k end
  for k = #picks, 2, -1 do local j = math.random(k) picks[k], picks[j] = picks[j], picks[k] end
  for k = 1, n * n / 2 do deck[#deck + 1] = picks[k]; deck[#deck + 1] = picks[k] end
  for k = #deck, 2, -1 do local j = math.random(k) deck[k], deck[j] = deck[j], deck[k] end
  local up = {}
  for k = 1, n * n do up[k] = 0 end                        -- 0 face down, 1 showing for now, 2 found
  return { b = deck, up = up, n = n, turn = 1, tries = 0, score = { 0, 0 }, two = opt and opt.two or false }
end
function P.moves(s)
  local out = {}
  for i = 1, #s.b do if s.up[i] ~= 2 and i ~= s.first then out[#out + 1] = { to = i } end end
  return out
end
function P.play(s, m)
  local t = { b = s.b, up = {}, n = s.n, turn = s.turn, tries = s.tries, score = { s.score[1], s.score[2] }, two = s.two, first = s.first }
  for i = 1, #s.b do t.up[i] = s.up[i] end
  if s.miss then t.up[s.miss[1]], t.up[s.miss[2]] = 0, 0 end        -- (the two that did not match go back over)
  local i = m.to
  if not t.first then
    t.up[i], t.first = 1, i
    return t
  end
  t.tries = t.tries + 1
  if t.b[i] == t.b[t.first] then
    t.up[i], t.up[t.first] = 2, 2
    t.score[t.turn] = t.score[t.turn] + 1
    t.pair = true                                          -- (and the same player goes again)
  else
    t.up[i] = 1
    t.miss = { t.first, i }
    if t.two then t.turn = 3 - t.turn end
  end
  t.first = nil
  return t
end
function P.over(s, moves)
  moves = moves or P.moves(s)
  if #moves > 0 then return nil end
  local pairs_ = #s.b / 2
  if not s.two then return { winner = 1, text = "All " .. pairs_ .. " pairs found, in " .. s.tries .. " turns." } end
  local a, b = s.score[1], s.score[2]
  if a == b then return { winner = 0, why = a .. " pairs each" } end
  return { winner = a > b and 1 or 2, why = math.max(a, b) .. " pairs to " .. math.min(a, b) }
end
function P.piece(s, i)
  if s.up[i] == 0 then return nil end
  return FACES[s.b[i]][1], 1
end
function P.tile(s, i)
  if s.up[i] == 2 then return "#A7F3D0" end                -- found: pale green
  if s.up[i] == 1 then return "#FAFAF9" end                -- showing: a white card
end
function P.dark() return true end
function P.say(s, m, after)
  local name = FACES[s.b[m.to]][2]
  if not s.first then return name end
  return name .. (after.pair and ": a pair!" or ": no match")
end
P.sizenames = { [2] = "Very easy", [4] = "Easy", [6] = "Hard", [8] = "Very hard" }   -- (how hard is how many)
return P
