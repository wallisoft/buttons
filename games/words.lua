-- Word Cross: letters put on a board to make words that cross, against the tablet. The board is eight wide and
-- seven deep, with the player's seven letters in the row beneath it and one square to play the word (or, with no
-- letters put down, to swap them). The words are checked, and the tablet's own word found, by server/words.php: the
-- word list is too big to carry in the app. So this game needs the internet, and says so when it has none.
--   squares 1..56 the board, 57..63 the player's letters, 64 the play square
local G = { id = "words", name = "Word Cross", players = { "You", "The tablet" }, tablet = true, hidden = true, level = 0, scale = 0.5 }
local WORDS = "https://api.tiny-web.uk/words.php"
local COLS, BOARD, PLAY = 8, 56, 64
local PREM = "T..dd..T" .. ".D....D." .. "..t..t.." .. "d..D...d" .. "..t..t.." .. ".D....D." .. "T..dd..T"   -- (as in server/words.php)
local VAL = { a = 1, e = 1, i = 1, o = 1, n = 1, r = 1, t = 1, l = 1, s = 1, u = 2, d = 2, g = 2, b = 3, c = 3, m = 3, p = 3, f = 4, h = 4, v = 4,
              w = 4, y = 4, k = 5, j = 8, x = 8, q = 9, z = 9 }
local BAG = "eeeeeeaaaaaiiiioooonnnrrrtttllssuuddggbcmpfhvwykjxqz"      -- fifty-two letters
local SMALL = { "₁", "₂", "₃", "₄", "₅", "₆", "₇", "₈", "₉" }
local LABEL = { T = "3W", D = "2W", t = "3L", d = "2L" }
local COLOUR = { T = "#B91C1C", D = "#BE185D", t = "#1D4ED8", d = "#0284C7", ["."] = "#14532D" }
G.levels = { { name = "Very easy", skill = 1 }, { name = "Easy", skill = 2 }, { name = "Medium", skill = 3 }, { name = "Hard", skill = 4 }, { name = "Very hard", skill = 5 } }
G.look = { marks = { "#111827", "#F9FAFB" } }
G.words = { piece = "a letter", to = "where it goes" }

local function copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = copy(x) end
  return t
end
local function draw(s, n)                                -- n letters out of the bag (fewer if it runs out)
  local got = {}
  while #got < n and #s.bag > 0 do
    local k = math.random(#s.bag)
    got[#got + 1] = s.bag:sub(k, k)
    s.bag = s.bag:sub(1, k - 1) .. s.bag:sub(k + 1)
  end
  return got
end
local function fill(s)                                   -- the player's empty places, filled from the bag
  for i = BOARD + 1, PLAY - 1 do if s.b[i] == "" then s.b[i] = draw(s, 1)[1] or "" end end
end
local function back(s)                                   -- the letters put down this turn, back where they came from
  for _, p in ipairs(s.put) do s.b[p[2]], s.b[p[1]] = s.b[p[1]], "" end
  s.put = {}
end
local function held(s) local n = 0 for i = BOARD + 1, PLAY - 1 do if s.b[i] ~= "" then n = n + 1 end end return n end

function G.start(opt)
  local s = { b = {}, bag = BAG, put = {}, last = {}, sc = { 0, 0 }, turn = 1, n = 1, idle = 0 }
  for i = 1, PLAY do s.b[i] = "" end
  fill(s)
  s.r2 = table.concat(draw(s, 7))
  s.msg = "Choose a letter, then where it goes. ✔ plays your word"
  return s
end
function G.size(s) return COLS, 8 end
function G.dark(i) return false end

function G.moves(s)
  if s.done then return {} end
  if s.turn == 2 then return { { to = PLAY, offline = true } } end     -- (waiting to be checked: all the tablet can do alone is give up)
  local row, col = nil, nil                              -- the line this turn's letters are in, once there are any
  for k, p in ipairs(s.put) do
    local r, c = (p[1] - 1) // COLS, (p[1] - 1) % COLS
    if k == 1 then row, col = r, c else if r ~= row then row = false end if c ~= col then col = false end end
  end
  local list = {}
  for from = BOARD + 1, PLAY - 1 do
    if s.b[from] ~= "" then
      for to = 1, BOARD do
        local r, c = (to - 1) // COLS, (to - 1) % COLS
        if s.b[to] == "" and (#s.put == 0 or r == row or c == col) then list[#list + 1] = { from = from, to = to } end
      end
    end
  end
  for _, p in ipairs(s.put) do list[#list + 1] = { to = p[1] } end      -- (a letter put down this turn: chosen again, it comes back)
  list[#list + 1] = { to = PLAY }
  return list
end

local function tell(words, score) return tostring(words and words[1] or "?"):gsub("[^%a]", "") .. " +" .. (tonumber(score) or 0) end
local function settle(s, r)                              -- the server's answer: my word judged, and the tablet's own
  if #s.put > 0 then
    local you = type(r.you) == "table" and r.you or { ok = false, why = "That could not be checked" }
    if not you.ok then
      back(s)
      s.turn, s.msg = 1, tostring(you.why or "Not a word"):gsub("[^%w ,.']", ""):sub(1, 60)
      return s
    end
    s.sc[1], s.put, s.idle = s.sc[1] + (tonumber(you.score) or 0), {}, 0
    s.msg = "You: " .. tell(you.words, you.score)
    fill(s)
  end
  local me, placed = r.me, false
  s.last = {}
  if type(me) == "table" and type(me.put) == "table" and #me.put > 0 then
    local left, ok = s.r2, true
    for _, p in ipairs(me.put) do                        -- (checked: an empty square, and a letter the tablet has)
      local i, l = tonumber(p[1]), tostring(p[2])
      local k = #l == 1 and left:find(l, 1, true)
      if not i or i < 1 or i > BOARD or i % 1 ~= 0 or s.b[i] ~= "" or not k then ok = false break end
      left = left:sub(1, k - 1) .. left:sub(k + 1)
    end
    if ok then
      for _, p in ipairs(me.put) do s.b[p[1]] = p[2]; s.last[#s.last + 1] = p[1] end
      s.r2 = left .. table.concat(draw(s, 7 - #left))
      s.sc[2], s.idle, placed = s.sc[2] + (tonumber(me.score) or 0), 0, true
      s.msg = s.msg .. ". Tablet: " .. tell(me.words, me.score)
    end
  end
  if not placed then                                     -- nothing it can make: new letters if there are any
    if #s.bag >= 7 then s.bag = s.bag .. s.r2; s.r2 = table.concat(draw(s, 7)); s.msg = s.msg .. ". Tablet swapped letters"
    else s.msg = s.msg .. ". Tablet passed" end
    s.idle = s.idle + 1
  end
  if (#s.bag == 0 and (held(s) == 0 or #s.r2 == 0)) or s.idle >= 4 then s.done = true end
  s.turn, s.n = 1, s.n + 1
  return s
end
function G.play(s, m)
  local t = copy(s)
  if m.reply then return settle(t, m.reply) end
  if m.offline then
    if #t.put > 0 then back(t); t.msg = "No internet, so the word could not be checked" else t.msg = t.msg .. ". No internet for the tablet's turn" end
    t.turn = 1
    return t
  end
  if not m.from and m.to ~= PLAY then                    -- a letter taken back
    for k, p in ipairs(t.put) do
      if p[1] == m.to then t.b[p[2]], t.b[p[1]] = t.b[p[1]], ""; table.remove(t.put, k) break end
    end
    t.msg = nil
    return t
  end
  if not m.from then                                     -- the play square: the word, or (nothing put down) new letters
    if #t.put > 0 then t.msg = "Checking..."
    else
      if #t.bag >= 7 then
        for i = BOARD + 1, PLAY - 1 do t.bag, t.b[i] = t.bag .. t.b[i], "" end
        fill(t)
        t.msg = "You swapped letters"
      else t.msg = "You passed" end
      t.idle = t.idle + 1
    end
    t.turn = 2
    return t
  end
  t.b[m.to], t.b[m.from] = t.b[m.from], ""
  t.put[#t.put + 1] = { m.to, m.from }
  t.msg = nil
  return t
end
function G.over(s)
  if not s.done then return nil end
  local a, b = s.sc[1], s.sc[2]
  return { winner = a > b and 1 or (b > a and 2 or 0), why = a .. " to " .. b,
           text = a > b and ("You win, " .. a .. " to " .. b .. ".") or (b > a and ("The tablet wins, " .. b .. " to " .. a .. ".") or ("A draw, " .. a .. " each.")) }
end

local function put(s, i) for _, p in ipairs(s.put) do if p[1] == i then return true end end return false end
function G.piece(s, i)
  if i == PLAY then return #s.put > 0 and "✔" or "⇄", 2 end
  local l = s.b[i]
  if l ~= "" then return l:upper() .. (SMALL[VAL[l] or 0] or ""), 1 end
  if i <= BOARD then
    if i == 28 and #s.last == 0 and #s.put == 0 and s.n == 1 then return "★", 2 end
    return LABEL[PREM:sub(i, i)], 2, true
  end
end
function G.tile(s, i)
  if i == PLAY then return #s.put > 0 and "#15803D" or "#4B5563" end
  if s.b[i] == "" then return i <= BOARD and COLOUR[PREM:sub(i, i)] or "#1F2937" end
  if put(s, i) then return "#FDE047" end                 -- put down this turn
  for _, k in ipairs(s.last) do if k == i then return "#86EFAC" end end      -- the tablet's last word
  return "#F5E6C8"
end
function G.status(s)
  local score = "You " .. s.sc[1] .. ", tablet " .. s.sc[2]
  if s.turn == 2 then return (#s.put > 0 and "Checking your word..." or "The tablet is thinking...") end
  if s.msg then return s.msg .. "  (" .. score .. ")" end
  return score .. ". " .. #s.bag .. " letters left" .. (#s.put > 0 and ". ✔ plays your word" or "")
end
function G.say(before, m, after)
  if m.reply or m.offline or (not m.from and #before.put == 0) then return (after.msg or ""):gsub("[+✔]", " ") end
end

function G.remote(s, level)                              -- the board as it stands, the letters just put, and the tablet's own
  if s.turn ~= 2 then return nil end
  local b, sq = {}, {}
  for i = 1, BOARD do b[i] = s.b[i] == "" and "-" or s.b[i] end
  for _, p in ipairs(s.put) do sq[#sq + 1] = p[1] end
  return WORDS .. "?n=" .. s.n .. "&level=" .. ((level and level.skill) or 3) .. "&rack=" .. s.r2 .. "&b=" .. table.concat(b) .. "&put=" .. table.concat(sq, ",")
end
function G.answer(s, text)
  local got = json.decode(tostring(text or ""))
  if type(got) ~= "table" or got.error then return nil end
  if tonumber(got.n) ~= s.n then return nil, "other" end
  return { to = PLAY, reply = got }
end
return G
