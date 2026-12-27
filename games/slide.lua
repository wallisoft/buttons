-- The sliding puzzle, as a game file: numbered tiles in a square with one gap; a tile next to the gap slides into it,
-- and the aim is to put them in order, the gap last. Three by three (eight tiles), four by four (the "fifteen puzzle")
-- or five by five. For one player. A move is { to = the tile to slide }. It is mixed up by sliding, so it can always
-- be done.
local L = { id = "slide", name = "Sliding Puzzle", players = { "You", "You" }, alone = true, solo = true, sizes = { 2, 3, 4, 5 }, scale = 0.45,
            words = { to = "a tile to slide" },
            look = { dark = "#D6D3D1", light = "#D6D3D1", to = "#5EEAD4", last = "#D6D3D1", marks = { "#1C1917", "#1C1917" } } }
local GAP = "#1C1917"

local function gap(s) for i = 1, #s.b do if s.b[i] == 0 then return i end end end
local function beside(n, g)                              -- the tiles that touch the gap
  local out, r, c = {}, math.floor((g - 1) / n) + 1, (g - 1) % n + 1
  if r > 1 then out[#out + 1] = g - n end
  if c > 1 then out[#out + 1] = g - 1 end
  if c < n then out[#out + 1] = g + 1 end
  if r < n then out[#out + 1] = g + n end
  return out
end
local function solved(s)
  for i = 1, #s.b - 1 do if s.b[i] ~= i then return false end end
  return true
end
function L.size(s) return s.n, s.n end
function L.start(opt)
  local n = (opt and opt.size) or 4
  local s = { b = {}, n = n, turn = 1, count = 0 }
  for i = 1, n * n do s.b[i] = i % (n * n) end
  local g, came = n * n, 0
  for k = 1, 40 * n * n do                                 -- mixed by sliding at random, never straight back
    local near, pick = beside(n, g), nil
    repeat pick = near[math.random(#near)] until pick ~= came
    s.b[g], s.b[pick], came, g = s.b[pick], 0, g, pick
  end
  if solved(s) then local t = beside(n, g)[1]; s.b[g], s.b[t] = s.b[t], 0 end
  return s
end
function L.moves(s)
  local out = {}
  if solved(s) then return out end
  for _, i in ipairs(beside(s.n, gap(s))) do out[#out + 1] = { to = i } end
  return out
end
function L.play(s, m)
  local t = { b = {}, n = s.n, turn = 1, count = s.count + 1 }
  for i = 1, #s.b do t.b[i] = s.b[i] end
  local g = gap(s)
  t.b[g], t.b[m.to] = s.b[m.to], 0
  return t
end
function L.over(s)
  if solved(s) then return { winner = 1, text = "Solved, in " .. s.count .. (s.count == 1 and " move." or " moves.") } end
end
function L.piece(s, i)
  if s.b[i] ~= 0 then return string.format("%d", s.b[i]), 1 end
end
function L.tile(s, i)
  if s.b[i] == 0 then return GAP end
end
function L.dark() return true end
function L.say(s, m) return string.format("%d", s.b[m.to]) end
L.sizenames = { [2] = "Very easy", [3] = "Easy", [4] = "Hard", [5] = "Very hard" }
return L
