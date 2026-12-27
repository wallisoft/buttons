-- Four in a Row, as a game file: seven columns, six rows; a counter dropped in a column falls to the lowest empty
-- place, and four of one colour in a line (across, down or slanting) wins. Tiles are numbered 1 to 42, left to right
-- and top to bottom. A move is { to = the tile the counter lands on }.
local F = { id = "four", name = "Four in a Row", players = { "Red", "Yellow" }, sweep = "columns", level = 5,
            tint = true,                                   -- (the bar is written in the colour of whoever is to move)
            round = true,                                  -- (every tile a round hole; a counter is the hole filled with its colour,
                                                           --  so it sits dead centre whatever the tablet's letters look like)

            words = { to = "a column" },
            -- (lit: the hole the highlight is on. White here, not the engine's usual amber: amber beside yellow counters
            --  reads as one more counter. Any game can say its own; the engine's amber is what the rest get.)
            look = { dark = "#1E3A8A", light = "#1E3A8A", to = "#3168CF", edge = "#BFDBFE", last = "#1E3A8A", lit = "#FFFFFF", marks = { "#EF4444", "#FACC15" } } }
local C, R = 7, 6
local function at(r, c) return (r >= 1 and r <= R and c >= 1 and c <= C) and ((r - 1) * C + c) or nil end
local function rc(i) return math.floor((i - 1) / C) + 1, (i - 1) % C + 1 end

-- every line of four on the board, once
local LINES = {}
for r = 1, R do for c = 1, C do
  for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { 1, 1 }, { 1, -1 } }) do
    local line = {}
    for k = 0, 3 do line[#line + 1] = at(r + d[1] * k, c + d[2] * k) end
    if #line == 4 then LINES[#LINES + 1] = line end
  end
end end
local ORDER = { 4, 3, 5, 2, 6, 1, 7 }                       -- (the middle first: the search finds its best move sooner)

function F.size() return C, R end
function F.start()
  local b = {}
  for i = 1, C * R do b[i] = 0 end
  return { b = b, turn = 1 }
end
local function land(b, c)                                -- where a counter dropped in this column comes to rest
  for r = R, 1, -1 do if b[at(r, c)] == 0 then return at(r, c) end end
end
function F.moves(s)
  local out = {}
  if s.won then return out end
  for _, c in ipairs(ORDER) do
    local i = land(s.b, c)
    if i then out[#out + 1] = { to = i } end
  end
  return out
end
local function four(b, i)                                -- the line of four through this tile, if it has made one
  local p, r, c = b[i], rc(i)
  for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { 1, 1 }, { 1, -1 } }) do
    local line = { i }
    for _, sign in ipairs({ 1, -1 }) do
      local k = 1
      while true do
        local j = at(r + d[1] * k * sign, c + d[2] * k * sign)
        if not j or b[j] ~= p then break end
        line[#line + 1] = j
        k = k + 1
      end
    end
    if #line >= 4 then return line end
  end
end
function F.play(s, m)
  local b = {}
  for i = 1, C * R do b[i] = s.b[i] end
  b[m.to] = s.turn
  local line = four(b, m.to)
  return { b = b, turn = 3 - s.turn, last = line or { m.to }, won = line and s.turn or nil }
end
function F.over(s, moves)
  if s.won then return { winner = s.won, why = "four in a row", line = s.last } end
  moves = moves or F.moves(s)
  if #moves == 0 then return { winner = 0, why = "the board is full" } end
end
-- How good the board is for a player: every line of four that only one colour is in, worth more the fuller it is.
local WORTH = { 1, 8, 40, 0 }
function F.score(s, me)
  local b, v = s.b, 0
  for _, l in ipairs(LINES) do
    local mine, theirs = 0, 0
    for k = 1, 4 do
      local p = b[l[k]]
      if p == me then mine = mine + 1 elseif p ~= 0 then theirs = theirs + 1 end
    end
    if theirs == 0 and mine > 0 then v = v + WORTH[mine] elseif mine == 0 and theirs > 0 then v = v - WORTH[theirs] end
  end
  return v
end
function F.piece() return nil end                        -- (nothing written on a tile: its colour says it all)
function F.tile(s, i)
  local p = s.b[i]
  if p ~= 0 then return F.look.marks[p] end
end
function F.dark() return true end
function F.aim(s, i)                                     -- a touch anywhere in a column means that column
  local _, c = rc(i)
  return land(s.b, c)
end
function F.note(s, m)                                    -- (for the list of moves: R4 is Red in column 4)
  local _, c = rc(m.to)
  return F.players[s.turn]:sub(1, 1) .. c
end
function F.say(s, m)
  local _, c = rc(m.to)
  return F.players[s.turn] .. ", column " .. c
end
-- How hard: five steps, the same names in every game. own: how many moves ahead the tablet looks. slip: how often
-- (0 to 1) it plays any move at all instead of its best, which is what lets a beginner win.
F.levels = { { name = "Very easy", own = 1, slip = 0.5 }, { name = "Easy", own = 2, slip = 0.2 },
             { name = "Medium", own = 3 }, { name = "Hard", own = 5 }, { name = "Very hard", own = 7 } }
return F
