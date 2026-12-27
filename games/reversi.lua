-- Reversi, as a game file: a counter goes where it traps one or more of the other colour in a line (across, down or
-- slanting) between itself and another of its own, and every counter trapped is turned over. A player who cannot go
-- misses that turn; when neither can, whoever has more counters wins. Black goes first. A move is { to = the square }.
local V = { id = "reversi", name = "Reversi", players = { "Black", "White" }, level = 3, scale = 0.75,
            words = { to = "a square" },
            look = { dark = "#15803D", light = "#15803D", to = "#22A355", edge = "#BBF7D0", last = "#14532D", marks = { "#1C1917", "#FAFAF9" } } }
local ALL = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }
local CORNERS = { 1, 8, 57, 64 }
local NEXT_TO = { [1] = { 2, 9, 10 }, [8] = { 7, 15, 16 }, [57] = { 49, 50, 58 }, [64] = { 55, 56, 63 } }
local function rc(i) return math.floor((i - 1) / 8) + 1, (i - 1) % 8 + 1 end
local function at(r, c) return (r >= 1 and r <= 8 and c >= 1 and c <= 8) and ((r - 1) * 8 + c) or nil end

function V.start()
  local b = {}
  for i = 1, 64 do b[i] = 0 end
  b[28], b[37], b[29], b[36] = 2, 2, 1, 1
  return { b = b, turn = 1 }
end
local function turned(b, i, me)                          -- the counters a counter put here would turn over
  local out = {}
  if b[i] ~= 0 then return out end
  local r, c = rc(i)
  for _, d in ipairs(ALL) do
    local run, k = {}, 1
    while true do
      local j = at(r + d[1] * k, c + d[2] * k)
      if not j or b[j] == 0 then break end
      if b[j] == me then for _, t in ipairs(run) do out[#out + 1] = t end break end
      run[#run + 1] = j
      k = k + 1
    end
  end
  return out
end
local function places(b, me)
  local out = {}
  for i = 1, 64 do
    if b[i] == 0 then
      local t = turned(b, i, me)
      if #t > 0 then out[#out + 1] = { to = i, turns = t } end
    end
  end
  return out
end
function V.moves(s)
  if s.done then return {} end
  return places(s.b, s.turn)
end
function V.play(s, m)
  local b, me = {}, s.turn
  for i = 1, 64 do b[i] = s.b[i] end
  local t = m.turns or turned(b, m.to, me)
  b[m.to] = me
  local last = { m.to }
  for _, j in ipairs(t) do b[j] = me; last[#last + 1] = j end
  local out = { b = b, turn = 3 - me, last = last }
  if #places(b, 3 - me) == 0 then                          -- the other cannot go: the same player again, or it is over
    if #places(b, me) > 0 then out.turn, out.missed = me, true else out.done = true end
  end
  return out
end
local function count(b)
  local n = { 0, 0 }
  for i = 1, 64 do if b[i] ~= 0 then n[b[i]] = n[b[i]] + 1 end end
  return n[1], n[2]
end
function V.over(s, moves)
  moves = moves or V.moves(s)
  if #moves > 0 then return nil end
  local a, b = count(s.b)
  if a == b then return { winner = 0, why = a .. " each" } end
  return { winner = a > b and 1 or 2, why = math.max(a, b) .. " counters to " .. math.min(a, b) }
end
-- How good the board is for a player: corners above all (they can never be turned back), not the squares beside an
-- empty corner, and having more places to go than the other side; counters themselves only a little, until the end.
function V.score(s, me)
  local b, them, v = s.b, 3 - me, 0
  for _, c in ipairs(CORNERS) do
    if b[c] == me then v = v + 30 elseif b[c] == them then v = v - 30
    else for _, j in ipairs(NEXT_TO[c]) do if b[j] == me then v = v - 8 elseif b[j] == them then v = v + 8 end end end
  end
  v = v + 3 * (#places(b, me) - #places(b, them))
  local a, c = count(b)
  local mine, theirs = me == 1 and a or c, me == 1 and c or a
  return v + (mine - theirs) * ((a + c) > 52 and 4 or 1)
end
function V.piece(s, i)
  local p = s.b[i]
  if p == 0 then return nil end
  return "●", p
end
function V.dark() return true end
function V.note(s, m)                                    -- (for the list of moves: Bd3 is Black on column d, row 3)
  local r, c = rc(m.to)
  return V.players[s.turn]:sub(1, 1) .. string.char(96 + c) .. r
end
function V.say(s, m, after)
  local n = #after.last - 1
  local text = V.players[s.turn] .. " turns over " .. n .. (n == 1 and " counter" or " counters")
  if after.missed then text = text .. ". " .. V.players[3 - s.turn] .. " cannot go" end
  return text
end
-- How hard: five steps, the same names in every game. own: how many moves ahead the tablet looks. slip: how often
-- (0 to 1) it plays any move at all instead of its best, which is what lets a beginner win.
V.levels = { { name = "Very easy", own = 1, slip = 0.5 }, { name = "Easy", own = 1, slip = 0.2 },
             { name = "Medium", own = 2 }, { name = "Hard", own = 3 }, { name = "Very hard", own = 4 } }
return V
