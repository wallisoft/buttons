-- Word Cross: letters put on a board to make words that cross, against the tablet. The board is eight wide and
-- seven deep, with the player's seven letters in the row beneath it and one square to play the word (or, with no
-- letters put down, to swap them). The app carries the word list (wordlist.txt, beside Buttons.vml), so the words are
-- checked and the tablet's own word found here, with no internet; server/words.php does the same for a copy of the
-- app that has not got the list with it.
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

-- ---- the word list, and the tablet's own play. The app carries the list (wordlist.txt: a line for each set of
-- letters, aet=ate:5 eat:9 tea:7, each word with how many books it was found in), so the game needs no internet.
-- What follows is server/words.php over again; the server is only asked when the list is not with the app.
G.carries = "wordlist.txt"
local W, A = nil, nil                                    -- word -> books; letters in order -> its line
local ROWS, STAR, ALL7 = 7, 28, 30
local ENOUGH = { 150, 60, 15, 3, 0 }                     -- a level plays words found in at least this many books
function G.carried(text)
  local w, a = {}, {}
  for key, line in text:gmatch("(%l+)=([^\n]+)") do
    a[key] = line
    for word, n in line:gmatch("(%l+):(%d+)") do w[word] = tonumber(n) end
  end
  if next(w) then W, A = w, a end
end
local function inline(a, b, d) return b >= 1 and b <= BOARD and (d == COLS or (a - 1) // COLS == (b - 1) // COLS) end
local function run(g, i, d)                              -- the run of letters through square i, across (d = 1) or down (d = COLS)
  local a = i
  while inline(a, a - d, d) and g[a - d] ~= "" do a = a - d end
  local cells = { a }
  while inline(a, a + d, d) and g[a + d] ~= "" do a = a + d; cells[#cells + 1] = a end
  return cells
end
-- New letters (square -> letter) on board g: true, the words, the score, the fewest books; or false and why.
local function judge(g, new)
  local sq, rows, cols, nr, nc = {}, {}, {}, 0, 0
  for i in pairs(new) do sq[#sq + 1] = i end
  table.sort(sq)
  for _, i in ipairs(sq) do
    local r, c = (i - 1) // COLS, (i - 1) % COLS
    if not rows[r] then rows[r], nr = true, nr + 1 end
    if not cols[c] then cols[c], nc = true, nc + 1 end
  end
  if nr > 1 and nc > 1 then return false, "The letters must be in one line" end
  local empty = true
  for i = 1, BOARD do if g[i] ~= "" then empty = false break end end
  for i, l in pairs(new) do g[i] = l end
  local function done(...) for i in pairs(new) do g[i] = "" end return ... end       -- (the board is given back as it was)
  local d = nr > 1 and COLS or 1
  if #sq == 1 and #run(g, sq[1], 1) < 2 then d = COLS end
  local main, inmain = run(g, sq[1], d), {}
  for _, i in ipairs(main) do inmain[i] = true end
  for _, i in ipairs(sq) do if not inmain[i] then return done(false, "The letters must make one word, with no gaps") end end
  local found = {}
  if #main > 1 then found[1] = main end
  for _, i in ipairs(sq) do
    local c = run(g, i, d == 1 and COLS or 1)
    if #c > 1 then found[#found + 1] = c end
  end
  if #found == 0 then return done(false, "A word needs two letters or more") end
  if empty then
    if not new[STAR] then return done(false, "The first word must cover the star") end
  else
    local joined = false
    for _, c in ipairs(found) do for _, i in ipairs(c) do if not new[i] then joined = true end end end
    if not joined then return done(false, "The word must join on to letters already there") end
  end
  local words, score, books = {}, 0, math.huge
  for _, c in ipairs(found) do
    local w, sum, times = {}, 0, 1
    for _, i in ipairs(c) do
      w[#w + 1] = g[i]
      local p = new[i] and PREM:sub(i, i) or "."
      sum = sum + VAL[g[i]] * (p == "d" and 2 or (p == "t" and 3 or 1))
      times = times * (p == "D" and 2 or (p == "T" and 3 or 1))
    end
    local word = table.concat(w)
    if not W[word] then return done(false, word:upper() .. " is not in the word list") end
    words[#words + 1], score, books = word:upper(), score + sum * times, math.min(books, W[word])
  end
  return done(true, words, score + (#sq == 7 and ALL7 or 0), books)
end
-- Every word the tablet's letters make, everywhere one could go.
local function plays(g, rack)
  local mine, subs = {}, {}
  for l in rack:gmatch("%l") do mine[#mine + 1] = l end
  table.sort(mine)
  for m = 1, (1 << #mine) - 1 do                         -- its letters, taken 1, 2, ... at a time (each lot once)
    local lot = {}
    for k = 1, #mine do if (m >> (k - 1)) & 1 == 1 then lot[#lot + 1] = mine[k] end end
    subs[#lot] = subs[#lot] or {}
    subs[#lot][table.concat(lot)] = true
  end
  local bare = true
  for i = 1, BOARD do if g[i] ~= "" then bare = false break end end
  local list = {}
  for _, d in ipairs({ 1, COLS }) do
    local lines, len, across = d == 1 and ROWS or COLS, d == 1 and COLS or ROWS, d == 1 and COLS or 1
    for ln = 0, lines - 1 do
      local function at(k) return d == 1 and (ln * COLS + k + 1) or (k * COLS + ln + 1) end
      for s = 0, len - 2 do
        if s == 0 or g[at(s - 1)] == "" then
          for e = s + 1, len - 1 do
            if e == len - 1 or g[at(e + 1)] == "" then
              local fixed, gaps, joins = {}, {}, false
              for k = s, e do
                local i = at(k)
                if g[i] ~= "" then fixed[#fixed + 1] = g[i]; joins = true
                else
                  gaps[#gaps + 1] = k - s
                  if bare then if i == STAR then joins = true end
                  else
                    for step = -across, across, 2 * across do      -- a letter beside this square, across the line?
                      local o = i + step
                      if o >= 1 and o <= BOARD and (across == COLS or (o - 1) // COLS == (i - 1) // COLS) and g[o] ~= "" then joins = true end
                    end
                  end
                end
              end
              if joins and #gaps > 0 and subs[#gaps] then
                for lot in pairs(subs[#gaps]) do
                  local key = {}
                  for _, l in ipairs(fixed) do key[#key + 1] = l end
                  for l in lot:gmatch("%l") do key[#key + 1] = l end
                  table.sort(key)
                  local line = A[table.concat(key)]
                  for w in (line or ""):gmatch("(%l+):") do
                    local fits = true
                    for k = 0, e - s do
                      local l = g[at(s + k)]
                      if l ~= "" and l ~= w:sub(k + 1, k + 1) then fits = false break end
                    end
                    if fits then
                      local new = {}
                      for _, k in ipairs(gaps) do new[at(s + k)] = w:sub(k + 1, k + 1) end
                      local ok, words, score, books = judge(g, new)
                      if ok then list[#list + 1] = { new = new, words = words, score = score, books = books } end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  return list
end
-- The whole of a turn, with no server: my word judged, and the tablet's found (the answer the server would give).
function G.mind(s, level)
  if not W or s.turn ~= 2 then return nil end
  local g, new, r = {}, {}, { n = s.n }
  for i = 1, BOARD do g[i] = s.b[i] end
  if #s.put > 0 then
    for _, p in ipairs(s.put) do new[p[1]], g[p[1]] = g[p[1]], "" end
    local ok, words, score = judge(g, new)
    if not ok then r.you = { ok = false, why = words }; return { to = PLAY, reply = r } end
    r.you = { ok = true, words = words, score = score }
    for i, l in pairs(new) do g[i] = l end
  end
  local all, skill = plays(g, s.r2), (level and level.skill) or 3
  if #all > 0 then
    local from = {}
    for _, p in ipairs(all) do if p.books >= ENOUGH[skill] then from[#from + 1] = p end end
    local known = #from > 0
    if not known then from = all end
    table.sort(from, function(x, y) return x.score > y.score end)        -- best first
    local n, lo, hi = #from, 1, 1
    if not known and skill <= 2 then lo, hi = n, n         -- (nothing well known: its least)
    elseif skill >= 4 then lo, hi = 1, 1                   -- hard: its best
    elseif skill == 3 then lo, hi = 1, n // 4 + 1          -- medium: among its better ones
    elseif skill == 2 then lo, hi = n // 3 + 1, 2 * n // 3 + 1     -- easy: middling
    else lo, hi = n // 2 + 1, n end                        -- very easy: among its poorer ones
    local p = from[math.random(math.min(lo, n), math.min(hi, n))]
    local sq, put = {}, {}
    for i in pairs(p.new) do sq[#sq + 1] = i end
    table.sort(sq)
    for _, i in ipairs(sq) do put[#put + 1] = { i, p.new[i] } end
    r.me = { put = put, words = p.words, score = p.score }
  end
  return { to = PLAY, reply = r }
end
return G
