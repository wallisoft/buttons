-- Battleships, as a game file: ships are hidden on the board (at Medium five: one of four squares, two of three, two of two),
-- and each move fires at a square: a hit or a miss. One player counts the shots it takes to sink them all; two take
-- turns at the same sea, a hit earns another go, and whoever has more hits wins. A move is { to = the square }.
local B = { id = "battleships", name = "Battleships", players = { "First player", "Second player" }, alone = true, hidden = true,
            words = { to = "a square to fire at" },
            look = { dark = "#1E40AF", light = "#1E40AF", to = "#2450C8", marks = { "#F8FAFC", "#F8FAFC" } } }
local FLEET = { 4, 3, 3, 2, 2 }
B.fleet = FLEET
-- How hard: how much there is to hit. Many big ships are soon found; two small ones in all that sea are not. A level is
-- how the game is set out, so changing it starts a new one (restart).
B.restart = true
B.levels = { { name = "Very easy", fleet = { 5, 4, 4, 3, 3, 3, 2, 2 } }, { name = "Easy", fleet = { 5, 4, 3, 3, 2, 2 } },
             { name = "Medium", fleet = { 4, 3, 3, 2, 2 } }, { name = "Hard", fleet = { 3, 2, 2 } }, { name = "Very hard", fleet = { 2, 1, 1 } } }
local MISS, HIT, SUNK = "#475569", "#DC2626", "#7F1D1D"

function B.start(opt)
  local b, shot, down = {}, {}, {}
  for i = 1, 64 do b[i], shot[i] = 0, 0 end
  local fleet = (opt and opt.level and opt.level.fleet) or B.levels[2].fleet
  for k, len in ipairs(fleet) do
    down[k] = 0
    while true do                                          -- anywhere it fits, across or down, on clear water
      local across = math.random(2) == 1
      local r, c = math.random(across and 8 or 9 - len), math.random(across and 9 - len or 8)
      local where, clear = {}, true
      for n = 0, len - 1 do
        local i = (r - 1 + (across and 0 or n)) * 8 + c + (across and n or 0)
        where[#where + 1] = i
        if b[i] ~= 0 then clear = false end
      end
      if clear then for _, i in ipairs(where) do b[i] = k end break end
    end
  end
  -- b: which ship is on each square (0: water). shot: 1 where fired at. down: 1 for each ship sunk.
  return { b = b, shot = shot, down = down, fleet = fleet, turn = 1, shots = 0, score = { 0, 0 }, two = opt and opt.two or false }
end
local function afloat(s)                                 -- squares of ship not yet hit
  local n = 0
  for i = 1, 64 do if s.b[i] ~= 0 and s.shot[i] == 0 then n = n + 1 end end
  return n
end
function B.moves(s)
  local out = {}
  if afloat(s) == 0 then return out end
  for i = 1, 64 do if s.shot[i] == 0 then out[#out + 1] = { to = i } end end
  return out
end
function B.play(s, m)
  local t = { b = s.b, shot = {}, down = {}, turn = s.turn, shots = s.shots + 1, score = { s.score[1], s.score[2] }, two = s.two, last = { m.to } }
  for i = 1, 64 do t.shot[i] = s.shot[i] end
  for k = 1, #s.down do t.down[k] = s.down[k] end
  t.shot[m.to] = 1
  local k = s.b[m.to]
  if k == 0 then
    if t.two then t.turn = 3 - t.turn end
    return t
  end
  t.hit = true
  t.score[t.turn] = t.score[t.turn] + 1
  local left = 0
  for i = 1, 64 do if t.b[i] == k and t.shot[i] == 0 then left = left + 1 end end
  if left == 0 then t.down[k], t.sunk = 1, (s.fleet or FLEET)[k] end
  return t
end
function B.over(s)
  if afloat(s) > 0 then return nil end
  if not s.two then return { winner = 1, text = "Every ship sunk, in " .. s.shots .. " shots." } end
  local a, b = s.score[1], s.score[2]
  if a == b then return { winner = 0, why = a .. " hits each" } end
  return { winner = a > b and 1 or 2, why = math.max(a, b) .. " hits to " .. math.min(a, b) }
end
function B.piece(s, i)
  if s.shot[i] == 0 then return nil end
  return s.b[i] == 0 and "•" or "X", 1                     -- (a mark as well as a colour: not everyone tells red from grey)
end
function B.tile(s, i)
  if s.shot[i] == 0 then return nil end
  if s.b[i] == 0 then return MISS end
  return s.down[s.b[i]] == 1 and SUNK or HIT
end
function B.dark() return true end
function B.say(s, m, after)
  if not after.hit then return "Miss" end
  return after.sunk and ("Hit, and a ship of " .. after.sunk .. " is sunk!") or "Hit!"
end
return B
