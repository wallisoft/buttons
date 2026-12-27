-- Solitaire (the peg game), as a game file: thirty-two pegs on a cross-shaped board with the middle hole empty. A peg
-- jumps over the one next to it (across or down) into an empty hole, and the one jumped over is taken off. The aim is
-- to leave one peg; best of all, in the middle. For one player. A move is { from, to, over = the peg jumped }.
local S = { id = "solitaire", name = "Solitaire", players = { "You", "You" }, alone = true, solo = true, scale = 0.75,
            words = { piece = "a peg", to = "where it jumps to" },
            look = { dark = "#44403C", light = "#44403C", last = "#44403C", marks = { "#99F6E4", "#99F6E4" } } }
local N, OFF = 7, "#1C1917"                                -- (the corners of the square are not part of the board: painted out)
local function rc(i) return math.floor((i - 1) / N) + 1, (i - 1) % N + 1 end
local function at(r, c) return (r >= 1 and r <= N and c >= 1 and c <= N) and ((r - 1) * N + c) or nil end

-- How hard: how many pegs it starts with. The small ones are the old named problems (each can be brought down to one
-- peg); the last is the whole board. A level is how the game is set out, so changing it starts a new one (restart).
S.restart = true
S.levels = { { name = "Very easy", pegs = { "24", "33", "34", "35", "44", "54" } },                                -- the cross: six
             { name = "Easy", pegs = { "24", "34", "42", "43", "44", "45", "46", "54", "64" } },                   -- the plus: nine
             { name = "Medium", pegs = { "13", "14", "15", "23", "24", "25", "33", "34", "35", "43", "45" } },     -- the fireplace: eleven
             { name = "Hard", pegs = { "24", "33", "34", "35", "42", "43", "44", "45", "46", "51", "52", "53", "54", "55", "56", "57" } },   -- the pyramid: sixteen
             { name = "Very hard" } }                                                                              -- all thirty-two
function S.size() return N, N end
function S.start(opt)
  local lv = (opt and opt.level) or S.levels[2]
  local b = {}
  for i = 1, N * N do
    local r, c = rc(i)
    local hole = (r >= 3 and r <= 5) or (c >= 3 and c <= 5)
    b[i] = hole and (lv.pegs and 0 or 1) or -1             -- -1 no hole, 0 an empty hole, 1 a peg
  end
  if lv.pegs then for _, rc2 in ipairs(lv.pegs) do b[at(tonumber(rc2:sub(1, 1)), tonumber(rc2:sub(2, 2)))] = 1 end
  else b[25] = 0 end
  return { b = b, turn = 1 }
end
function S.moves(s)
  local b, out = s.b, {}
  for i = 1, N * N do
    if b[i] == 1 then
      local r, c = rc(i)
      for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
        local over, to = at(r + d[1], c + d[2]), at(r + 2 * d[1], c + 2 * d[2])
        if to and b[over] == 1 and b[to] == 0 then out[#out + 1] = { from = i, to = to, over = over } end
      end
    end
  end
  return out
end
function S.left(s)
  local n = 0
  for i = 1, N * N do if s.b[i] == 1 then n = n + 1 end end
  return n
end
function S.play(s, m)
  local b = {}
  for i = 1, N * N do b[i] = s.b[i] end
  b[m.from], b[m.over], b[m.to] = 0, 0, 1
  return { b = b, turn = 1 }
end
function S.over(s, moves)
  moves = moves or S.moves(s)
  if #moves > 0 then return nil end
  local n = S.left(s)
  if n > 1 then return { winner = 1, text = "No more jumps: " .. n .. " pegs left." } end
  return { winner = 1, text = s.b[25] == 1 and "Solved, with the last peg in the middle!" or "Solved: one peg left." }
end
function S.piece(s, i)
  if s.b[i] == 1 then return "●", 1 end
end
function S.tile(s, i)
  if s.b[i] == -1 then return OFF end
end
function S.dark() return true end
function S.say(s, m, after) return S.left(after) .. " left" end
return S
