-- Chess, as a game file. Squares are numbered 1 to 64, left to right and top to bottom; White starts at the bottom
-- and moves up the board. All the rules are here: check, castling, taking in passing, and a pawn that reaches the far
-- row becomes a queen (always a queen: one thing fewer to choose). A draw by stalemate, by fifty moves with nothing
-- taken and no pawn moved, or when neither side has enough left to win. A move is { from, to }.
local C = { id = "chess", name = "Chess", players = { "White", "Black" }, level = 2, scale = 0.72,
            -- (a board of middling blues, so that white pieces and black both stand out on either square)
            look = { light = "#7F9CAD", dark = "#4F6B7A", last = "#9A8F3C", marks = { "#FFFFFF", "#0C0A09" } } }

-- A piece is 1 to 6 (White's pawn, knight, bishop, rook, queen, king) or 7 to 12 (Black's, the same order).
local PAWN, KNIGHT, BISHOP, ROOK, QUEEN, KING = 1, 2, 3, 4, 5, 6
local NAMES = { "pawn", "knight", "bishop", "rook", "queen", "king" }
local LETTER = { "", "N", "B", "R", "Q", "K" }
-- (the solid shapes for both sides, coloured by whose they are; the pawn is marked "as text", or a phone draws a picture)
local GLYPH = { "\226\153\159\239\184\142", "\226\153\158", "\226\153\157", "\226\153\156", "\226\153\155", "\226\153\154" }
local VALUE = { 100, 320, 330, 500, 900, 0 }
local function owner(p) return p == 0 and 0 or (p <= 6 and 1 or 2) end
local function kind(p) return (p - 1) % 6 + 1 end
local function rc(i) return math.floor((i - 1) / 8) + 1, (i - 1) % 8 + 1 end
local function at(r, c) return (r >= 1 and r <= 8 and c >= 1 and c <= 8) and ((r - 1) * 8 + c) or nil end
local STRAIGHT = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
local SLANT = { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }
local ALL = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }
local JUMPS = { { -2, -1 }, { -2, 1 }, { -1, -2 }, { -1, 2 }, { 1, -2 }, { 1, 2 }, { 2, -1 }, { 2, 1 } }

function C.start()
  local back, b = { ROOK, KNIGHT, BISHOP, QUEEN, KING, BISHOP, KNIGHT, ROOK }, {}
  for i = 1, 64 do b[i] = 0 end
  for c = 1, 8 do b[c], b[8 + c], b[48 + c], b[56 + c] = back[c] + 6, PAWN + 6, PAWN, back[c] end
  -- cr: who may still castle, and which way (K Q White's, k q Black's). ep: the square a pawn has just skipped, or 0.
  -- half: moves since anything was taken or a pawn moved.
  return { b = b, turn = 1, cr = "KQkq", ep = 0, half = 0 }
end

-- Whether a square is attacked by a player.
local function attacked(b, i, by)
  local r, c = rc(i)
  local pr = by == 1 and r + 1 or r - 1                    -- (a pawn takes one row ahead of itself, to either side)
  for dc = -1, 1, 2 do
    local j = at(pr, c + dc)
    if j and b[j] == (by == 1 and PAWN or PAWN + 6) then return true end
  end
  for _, d in ipairs(JUMPS) do
    local j = at(r + d[1], c + d[2])
    if j and b[j] == (by == 1 and KNIGHT or KNIGHT + 6) then return true end
  end
  for n, d in ipairs(ALL) do
    local k = 1
    while true do
      local j = at(r + d[1] * k, c + d[2] * k)
      if not j then break end
      local p = b[j]
      if p ~= 0 then
        if owner(p) == by then
          local t = kind(p)
          if t == QUEEN or (t == KING and k == 1) or (t == ROOK and n <= 4) or (t == BISHOP and n > 4) then return true end
        end
        break
      end
      k = k + 1
    end
  end
  return false
end
local function king(b, who)
  local k = who == 1 and KING or KING + 6
  for i = 1, 64 do if b[i] == k then return i end end
end
function C.check(s, who) local k = king(s.b, who) return k ~= nil and attacked(s.b, k, 3 - who) end

-- Every move the pieces could make, before asking whether it leaves the mover's own king in check.
local function reach(s)
  local b, me, out = s.b, s.turn, {}
  local function add(from, to, extra)
    local m = extra or {}
    m.from, m.to, m.cap = from, to, (b[to] ~= 0 or m.ep ~= nil) or nil
    out[#out + 1] = m
  end
  for i = 1, 64 do
    local p = b[i]
    if owner(p) == me then
      local t, r, c = kind(p), rc(i)
      if t == PAWN then
        local d, home = me == 1 and -1 or 1, me == 1 and 7 or 2
        local one = at(r + d, c)
        if one and b[one] == 0 then
          add(i, one)
          local two = at(r + 2 * d, c)
          if r == home and b[two] == 0 then add(i, two, { two = one }) end
        end
        for dc = -1, 1, 2 do
          local j = at(r + d, c + dc)
          if j and b[j] ~= 0 and owner(b[j]) ~= me then add(i, j)
          elseif j and j == s.ep then add(i, j, { ep = at(r, c + dc) }) end
        end
      elseif t == KNIGHT or t == KING then
        for _, w in ipairs(t == KNIGHT and JUMPS or ALL) do
          local j = at(r + w[1], c + w[2])
          if j and owner(b[j]) ~= me then add(i, j) end
        end
      else
        for n, w in ipairs(ALL) do
          if t == QUEEN or (t == ROOK and n <= 4) or (t == BISHOP and n > 4) then
            local k = 1
            while true do
              local j = at(r + w[1] * k, c + w[2] * k)
              if not j or owner(b[j]) == me then break end
              add(i, j)
              if b[j] ~= 0 then break end
              k = k + 1
            end
          end
        end
      end
    end
  end
  -- Castling: neither the king nor that rook has moved, nothing stands between them, and the king is not in check,
  -- does not pass through it, and does not land in it.
  local k0, rook, them = me == 1 and 61 or 5, me == 1 and ROOK or ROOK + 6, 3 - me
  if b[k0] == (me == 1 and KING or KING + 6) then
    if s.cr:find(me == 1 and "K" or "k", 1, true) and b[k0 + 3] == rook and b[k0 + 1] == 0 and b[k0 + 2] == 0
       and not attacked(b, k0, them) and not attacked(b, k0 + 1, them) and not attacked(b, k0 + 2, them) then
      add(k0, k0 + 2, { rook = { k0 + 3, k0 + 1 } })
    end
    if s.cr:find(me == 1 and "Q" or "q", 1, true) and b[k0 - 4] == rook and b[k0 - 1] == 0 and b[k0 - 2] == 0 and b[k0 - 3] == 0
       and not attacked(b, k0, them) and not attacked(b, k0 - 1, them) and not attacked(b, k0 - 2, them) then
      add(k0, k0 - 2, { rook = { k0 - 4, k0 - 1 } })
    end
  end
  return out
end

local LOSES = { [61] = "[KQ]", [57] = "Q", [64] = "K", [5] = "[kq]", [1] = "q", [8] = "k" }   -- (leave or land here: that castling is gone)
function C.play(s, m)
  local b = {}
  for i = 1, 64 do b[i] = s.b[i] end
  local p = b[m.from]
  local quiet = b[m.to] == 0 and kind(p) ~= PAWN
  b[m.from] = 0
  if m.ep then b[m.ep] = 0 end
  if m.rook then b[m.rook[2]], b[m.rook[1]] = b[m.rook[1]], 0 end
  local r = rc(m.to)
  if kind(p) == PAWN and (r == 1 or r == 8) then p = p + 4 end          -- (a pawn on the far row: a queen)
  b[m.to] = p
  local cr = s.cr
  if LOSES[m.from] then cr = cr:gsub(LOSES[m.from], "") end
  if LOSES[m.to] then cr = cr:gsub(LOSES[m.to], "") end
  return { b = b, turn = 3 - s.turn, cr = cr, ep = m.two or 0, half = quiet and s.half + 1 or 0, last = { m.from, m.to } }
end

function C.moves(s)
  local out, me = {}, s.turn
  for _, m in ipairs(reach(s)) do
    local t = C.play(s, m)
    local k = king(t.b, me)
    if k and not attacked(t.b, k, 3 - me) then out[#out + 1] = m end
  end
  return out
end

function C.over(s, moves)
  moves = moves or C.moves(s)
  if #moves == 0 then
    if C.check(s, s.turn) then return { winner = 3 - s.turn, why = "checkmate" } end
    return { winner = 0, why = "stalemate (no move left, and not in check)" }
  end
  if s.half >= 100 then return { winner = 0, why = "fifty moves with nothing taken and no pawn moved" } end
  local small, big = 0, 0                                  -- (kings alone, or one knight or bishop between them: nobody can win)
  for i = 1, 64 do
    local p = s.b[i]
    if p ~= 0 then
      local t = kind(p)
      if t == KNIGHT or t == BISHOP then small = small + 1 elseif t ~= KING then big = big + 1 end
    end
  end
  if big == 0 and small <= 1 then return { winner = 0, why = "not enough pieces left to win" } end
end

-- How good the board is for a player: what each side has, with a little for pawns getting on, for knights and
-- bishops near the middle, and for a king staying at home while there are queens about.
function C.score(s, me)
  local b, v, queens = s.b, 0, false
  for i = 1, 64 do if kind(b[i] == 0 and 1 or b[i]) == QUEEN then queens = true end end
  for i = 1, 64 do
    local p = b[i]
    if p ~= 0 then
      local t, who, r, c = kind(p), owner(p), rc(i)
      local on = who == 1 and (8 - r) or (r - 1)           -- (rows from its own back row)
      local mid = 3 - math.floor(math.max(math.abs(r - 4.5), math.abs(c - 4.5)))
      local w = VALUE[t]
      if t == PAWN then w = w + on * 4 + mid * 3
      elseif t == KNIGHT or t == BISHOP then w = w + mid * 6 + (on > 0 and 8 or 0)
      elseif t == KING and queens then w = w - on * 12 end
      v = v + (who == me and w or -w)
    end
  end
  return v
end

function C.alert(s) if C.check(s, s.turn) then return "Check!" end end   -- (said on the bar: only moves that end the check are lit)
function C.piece(s, i)
  local p = s.b[i]
  if p == 0 then return nil end
  return GLYPH[kind(p)], owner(p)
end
function C.dark(i) local r, c = rc(i) return (r + c) % 2 == 1 end

-- ---- how strong the tablet plays. The first three are its own play, here on the tablet (own: how far it looks
-- ahead; slip: how often it plays any move at all instead of its best).
-- The rest ask Stockfish, a chess program on our server, for the move (skill: its own scale, 0 to 20): that needs the
-- internet, and when there is none, or the server is busy, the tablet simply plays its own move instead.
C.levels = { { name = "Very easy", own = 1, slip = 0.5 }, { name = "Easy", own = 1 }, { name = "Medium", own = 2 },
             { name = "Hard", skill = 3 }, { name = "Very hard", skill = 10 }, { name = "Grandmaster", skill = 20 } }
local ENGINE = "https://stockfish.eur.im/move"         -- (a free service of ours: see that address for what it is)
local FEN = { "P", "N", "B", "R", "Q", "K", "p", "n", "b", "r", "q", "k" }
-- The position as chess programs write it (FEN). The move number is not kept, and nothing here needs it: 1.
function C.fen(s)
  local rows = {}
  for r = 1, 8 do
    local row, gap = "", 0
    for c = 1, 8 do
      local p = s.b[(r - 1) * 8 + c]
      if p == 0 then gap = gap + 1
      else row = row .. (gap > 0 and gap or "") .. FEN[p]; gap = 0 end
    end
    rows[r] = row .. (gap > 0 and gap or "")
  end
  local ep = "-"
  if (s.ep or 0) ~= 0 then local r, c = rc(s.ep) ep = string.char(96 + c) .. (9 - r) end
  return table.concat(rows, "/") .. " " .. (s.turn == 1 and "w" or "b") .. " " .. (s.cr ~= "" and s.cr or "-") .. " " .. ep .. " " .. (s.half or 0) .. " 1"
end
function C.remote(s, level)                              -- where to ask for a move at this level (nil: play its own)
  if not (level and level.skill) then return nil end
  return ENGINE .. "?skill=" .. level.skill .. "&fen=" .. C.fen(s):gsub("[^%w/-]", function(ch) return string.format("%%%02X", ch:byte()) end)
end
-- What came back, as one of this position's moves. nil, "other": an answer about some other position (a game since
-- taken back or started again): to be ignored. nil alone: no use (no connection, busy, or not a move here).
function C.answer(s, text)
  text = tostring(text or "")
  local fen, mv = text:match('"fen"%s*:%s*"([^"]*)"'), text:match('"move"%s*:%s*"(%l%d%l%d)')
  if fen and fen ~= C.fen(s) then return nil, "other" end
  if not mv then return nil end
  local function idx(file, rank) return (8 - tonumber(rank)) * 8 + (file:byte() - 96) end
  local from, to = idx(mv:sub(1, 1), mv:sub(2, 2)), idx(mv:sub(3, 3), mv:sub(4, 4))
  for _, m in ipairs(C.moves(s)) do if m.from == from and m.to == to then return m end end
end

local function sq(i) local r, c = rc(i) return string.char(96 + c) .. (9 - r) end     -- (e4: as chess is written)
-- A move, for the list of moves: Ng1-f3, e4xd5, O-O.
function C.note(s, m)
  if m.rook then return m.to > m.from and "O-O" or "O-O-O" end
  return LETTER[kind(s.b[m.from])] .. sq(m.from) .. (m.cap and "x" or "-") .. sq(m.to)
end
-- A move, in words to say aloud.
function C.say(s, m, after)
  local who, p = C.players[s.turn], s.b[m.from]
  local text
  if m.rook then text = who .. " castles"
  elseif m.cap then text = who .. ": " .. NAMES[kind(p)] .. " takes " .. NAMES[m.ep and PAWN or kind(s.b[m.to])]
  else text = who .. ": " .. NAMES[kind(p)] .. " to " .. sq(m.to) end
  if kind(p) == PAWN and kind(after.b[m.to]) == QUEEN then text = text .. ", and becomes a queen" end
  if C.check(after, after.turn) then text = text .. ". Check" end
  return text
end
return C
