-- Draughts (English rules, eight by eight), as a game file: it answers start, moves, play and over, and knows nothing
-- of screens, switches or networks. Squares are numbered 1 to 64, left to right and top to bottom. Player 1 (White)
-- starts at the bottom and moves up the board; player 2 (Black) starts at the top. A capture must be taken when there
-- is one, and a piece that can go on capturing must; a man that reaches the far row is crowned and its move ends.
local D = { id = "draughts", name = "Draughts", players = { "White", "Black" } }

local MAN, KING = { 1, 2 }, { 3, 4 }
local unpack = table.unpack or unpack                      -- (either Lua)
local function owner(p) return p == 0 and 0 or ((p == 1 or p == 3) and 1 or 2) end
local function king(p) return p == 3 or p == 4 end
local function rc(i) return math.floor((i - 1) / 8) + 1, (i - 1) % 8 + 1 end
local function at(r, c) return (r >= 1 and r <= 8 and c >= 1 and c <= 8) and ((r - 1) * 8 + c) or nil end

function D.start()
  local b = {}
  for i = 1, 64 do
    local r, c = rc(i)
    local dark = (r + c) % 2 == 1
    b[i] = (dark and r <= 3) and 2 or ((dark and r >= 6) and 1 or 0)
  end
  return { b = b, turn = 1 }
end

-- The ways a piece may step: a man forwards only, a king both ways.
local function ways(p)
  if king(p) then return { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } end
  return owner(p) == 1 and { { -1, -1 }, { -1, 1 } } or { { 1, -1 }, { 1, 1 } }
end

-- Every capture this piece can make from here, each followed to its end: { to, path = {squares landed on}, takes = {squares} }.
local function jumps(b, from, p, i, path, takes, out)
  local r, c = rc(i)
  local more = false
  for _, w in ipairs(ways(p)) do
    local over, land = at(r + w[1], c + w[2]), at(r + 2 * w[1], c + 2 * w[2])
    if over and land and owner(b[over]) ~= 0 and owner(b[over]) ~= owner(p) and (b[land] == 0 or land == from) then
      local taken = false
      for _, t in ipairs(takes) do if t == over then taken = true end end
      if not taken then
        more = true
        local np, nt = { unpack(path) }, { unpack(takes) }
        np[#np + 1], nt[#nt + 1] = land, over
        local lr = rc(land)
        local crowned = not king(p) and ((owner(p) == 1 and lr == 1) or (owner(p) == 2 and lr == 8))
        if crowned then out[#out + 1] = { from = from, to = land, path = np, takes = nt }      -- (crowned: the move ends)
        else jumps(b, from, p, land, np, nt, out) end
      end
    end
  end
  if not more and #path > 0 then out[#out + 1] = { from = from, to = i, path = path, takes = takes } end
end

function D.moves(s)
  local b, me, takes, steps = s.b, s.turn, {}, {}
  for i = 1, 64 do
    local p = b[i]
    if owner(p) == me then
      jumps(b, i, p, i, {}, {}, takes)
      local r, c = rc(i)
      for _, w in ipairs(ways(p)) do
        local to = at(r + w[1], c + w[2])
        if to and b[to] == 0 then steps[#steps + 1] = { from = i, to = to, path = { to }, takes = {} } end
      end
    end
  end
  return #takes > 0 and takes or steps
end

function D.play(s, m)
  local b = { unpack(s.b) }
  local p = b[m.from]
  b[m.from] = 0
  for _, t in ipairs(m.takes) do b[t] = 0 end
  local r = rc(m.to)
  if not king(p) and ((owner(p) == 1 and r == 1) or (owner(p) == 2 and r == 8)) then p = KING[owner(p)] end
  b[m.to] = p
  return { b = b, turn = 3 - s.turn, last = { m.from, m.to } }
end

-- nil while it goes on; else { winner = 1 or 2, why = "..." }: whoever cannot move has lost.
function D.over(s, moves)
  moves = moves or D.moves(s)
  if #moves > 0 then return nil end
  local left = 0
  for i = 1, 64 do if owner(s.b[i]) == s.turn then left = left + 1 end end
  return { winner = 3 - s.turn, why = left == 0 and "every piece taken" or "no move left" }
end

-- How good the board is for a player (for the tablet's own play): men, kings, and getting up the board.
function D.score(s, me)
  local v = 0
  for i = 1, 64 do
    local p = s.b[i]
    if p ~= 0 then
      local r = rc(i)
      local worth = king(p) and 175 or (100 + (owner(p) == 1 and (8 - r) or (r - 1)) * 3)
      v = v + (owner(p) == me and worth or -worth)
    end
  end
  return v
end

-- What is on a square, to draw: its mark and whose it is (nil: nothing). And whether a square is one of the board's own.
function D.piece(s, i)
  local p = s.b[i]
  if p == 0 then return nil end
  return king(p) and "♛" or "●", owner(p)
end
function D.dark(i) local r, c = rc(i) return (r + c) % 2 == 1 end

-- A move, for the list of moves: W 6c-5d (rows 1 to 8 from the top, columns a to h), x where it takes.
function D.note(s, m)
  local function sq(i) local r, c = rc(i) return r .. string.char(96 + c) end
  return D.players[s.turn]:sub(1, 1) .. sq(m.from) .. (#m.takes > 0 and "x" or "-") .. sq(m.to)
end

-- A move, in words to say aloud.
function D.say(s, m, after)
  local who = D.players[s.turn]
  local crowned = not king(s.b[m.from]) and king(after.b[m.to])
  local text = who .. (#m.takes == 0 and " moves" or (#m.takes == 1 and " takes a piece" or (" takes " .. #m.takes .. " pieces")))
  return text .. (crowned and ", and is crowned" or "")
end

-- How hard: five steps, the same names in every game. own: how many moves ahead the tablet looks. slip: how often
-- (0 to 1) it plays any move at all instead of its best, which is what lets a beginner win.
D.levels = { { name = "Very easy", own = 1, slip = 0.5 }, { name = "Easy", own = 2, slip = 0.2 },
             { name = "Medium", own = 2 }, { name = "Hard", own = 4 }, { name = "Very hard", own = 6 } }
return D
