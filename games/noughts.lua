-- Noughts and Crosses, as a game file: three by three, crosses first, three in a line wins. A move is { to = the square }.
-- The tablet looks three moves ahead: it takes a win and stops one, and can still be caught out.
local N = { id = "noughts", name = "Noughts and Crosses", players = { "Crosses", "Noughts" }, level = 3, tint = true, scale = 0.7,
            words = { to = "a square" },
            look = { dark = "#292524", light = "#292524", to = "#44403C", last = "#292524", marks = { "#38BDF8", "#F472B6" } } }
local LINES = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 }, { 1, 4, 7 }, { 2, 5, 8 }, { 3, 6, 9 }, { 1, 5, 9 }, { 3, 5, 7 } }
local WHERE = { "top left", "top middle", "top right", "middle left", "the middle", "middle right", "bottom left", "bottom middle", "bottom right" }

function N.size() return 3, 3 end
function N.start()
  return { b = { 0, 0, 0, 0, 0, 0, 0, 0, 0 }, turn = 1 }
end
local function line(b)                                   -- the line of three that has been made, if any
  for _, l in ipairs(LINES) do
    if b[l[1]] ~= 0 and b[l[1]] == b[l[2]] and b[l[2]] == b[l[3]] then return l end
  end
end
function N.moves(s)
  local out = {}
  if s.won then return out end
  for _, i in ipairs({ 5, 1, 3, 7, 9, 2, 4, 6, 8 }) do if s.b[i] == 0 then out[#out + 1] = { to = i } end end
  return out
end
function N.play(s, m)
  local b = {}
  for i = 1, 9 do b[i] = s.b[i] end
  b[m.to] = s.turn
  local l = line(b)
  return { b = b, turn = 3 - s.turn, last = l or { m.to }, won = l and s.turn or nil }
end
function N.over(s, moves)
  if s.won then return { winner = s.won, why = "three in a line", line = s.last } end
  moves = moves or N.moves(s)
  if #moves == 0 then return { winner = 0, why = "the board is full" } end
end
function N.score(s, me)                                  -- lines only one side is in, worth more with two in them
  local v = 0
  for _, l in ipairs(LINES) do
    local mine, theirs = 0, 0
    for k = 1, 3 do
      local p = s.b[l[k]]
      if p == me then mine = mine + 1 elseif p ~= 0 then theirs = theirs + 1 end
    end
    if theirs == 0 and mine > 0 then v = v + (mine == 2 and 6 or 1) elseif mine == 0 and theirs > 0 then v = v - (theirs == 2 and 6 or 1) end
  end
  return v
end
function N.piece(s, i)
  local p = s.b[i]
  if p == 0 then return nil end
  return p == 1 and "X" or "O", p
end
function N.dark() return true end
function N.note(s, m) return (s.turn == 1 and "X" or "O") .. m.to end
function N.say(s, m) return N.players[s.turn] .. ", " .. WHERE[m.to] end
-- How hard: five steps, the same names in every game. own: how many moves ahead the tablet looks. slip: how often
-- (0 to 1) it plays any move at all instead of its best, which is what lets a beginner win.
N.levels = { { name = "Very easy", own = 1, slip = 0.6 }, { name = "Easy", own = 1, slip = 0.2 },
             { name = "Medium", own = 2 }, { name = "Hard", own = 4 }, { name = "Very hard", own = 9 } }
return N
