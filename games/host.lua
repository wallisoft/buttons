-- The games' host: a board that names a game ("game": "four") is played on by that game's rules file (games/four.lua:
-- start, moves, play, over, and how to draw and say things: it knows nothing of screens or of pressing). The host is
-- the go-between. It turns the game as it stands into the board's tiles, a square each, and Buttons does what it does
-- for any board: lays them out, steps the highlight through the ones that can be chosen, takes a press, a touch, a
-- sound or the head pointer. A square chosen comes back here as the step game:N; the tiles beneath as game:new,
-- game:oops, game:mode and game:size. The host keeps whose turn it is, plays the other side when asked to, takes a
-- move back, and keeps each game for next time. Rules files come with the app, from the repo: never from fetched tiles.
--
-- A move is { to = square } or { from = square, to = square } (the piece is chosen first, then where it goes).
Host = { mods = {} }
local COL0 = { light = "#D6D3D1", dark = "#57534E", chosen = "#22C55E", can = "#0F766E", to = "#14B8A6", last = "#78716C",
               marks = { "#FAFAF9", "#1C1917" } }
local function has(list, i) for _, v in ipairs(list or {}) do if v == i then return true end end return false end
local function keepg(k, v) Keep("game_" .. k, v) end
local function keptg(k, d) return Kept("game_" .. k, d) end

function Host.Load(id)                                   -- a game's rules, made ready once
  if Host.mods[id] == nil then
    local src = GAMESRC and GAMESRC[id]
    local fn = src and load(src, "=" .. tostring(id), "t")
    local ok, g = false, nil
    if fn then ok, g = pcall(fn) end
    Host.mods[id] = (ok and type(g) == "table") and g or false
  end
  return Host.mods[id] or nil
end
-- (busy: the clock is wanted. The tablet thinking, an answer awaited, or a game with a clock of its own on show)
function Host.busy() return Host.think ~= nil or Host.wait ~= nil or (Host.on() and Host.G.tick ~= nil and Host.phase ~= "over") end
function Host.on() return Shown == "main" and Current ~= nil and Host.G ~= nil and Current.game == Host.G.id end

-- ---- whose turn, and what they may do
local function choices()
  Host.from, Host.cands = nil, {}
  local two = Host.moves[1] and Host.moves[1].from
  Host.phase = two and "piece" or "to"
  local seen = {}
  for _, m in ipairs(Host.moves) do
    local i = two and m.from or m.to
    if not seen[i] then seen[i] = true; Host.cands[#Host.cands + 1] = i end
  end
  table.sort(Host.cands)
end
function Host.Turn()
  local G, s = Host.G, Host.s
  keepg("state_" .. G.id, json.encode({ s = s, hist = Host.hist }))
  Host.moves = G.moves(s)
  Host.won, Host.overText = nil, nil
  local over = G.over(s, Host.moves)
  if over then
    Host.phase, Host.mine, Host.from, Host.cands = "over", false, nil, {}
    Host.won = over.line
    Host.overText = over.text or ((over.winner or 0) == 0 and ("A draw: " .. over.why .. ".") or (G.players[over.winner] .. " wins: " .. over.why .. "."))
    Say(Host.overText)
    return
  end
  Host.mine = G.alone or not (Host.mode == "tablet" and s.turn == 2)   -- (the tablet plays the second side)
  choices()
  if not Host.mine then
    Host.think = 700                                       -- (a moment, so the last move can be seen first)
    Clock(Ticking)
  end
end
function Host.Play(m)
  local G, before = Host.G, Host.s
  Host.past[#Host.past + 1] = { s = before, n = #Host.hist }
  Host.s = G.play(before, m)
  if G.note then Host.hist[#Host.hist + 1] = G.note(before, m, Host.s) end
  if G.say then Say(G.say(before, m, Host.s) or "") end
  Host.Turn()
end
function Host.New()
  local G = Host.G
  if #(Host.hist or {}) > 0 then keepg("last_" .. G.id, table.concat(Host.hist, " ")) end
  Host.s = G.start({ size = tonumber(keptg("size_" .. G.id, "")), two = Host.mode == "friend", level = Host.Lv() })
  Host.hist, Host.past, Host.think, Host.wait, Host.fell = {}, {}, nil, nil, nil
  Host.Turn()
end
function Host.Use(G)                                     -- this game: where it was left, or a new one
  Host.G, Host.mode = G, keptg("mode", "tablet")
  Host.hist, Host.past, Host.think, Host.wait, Host.fell = {}, {}, nil, nil, nil
  local saved = json.decode(keptg("state_" .. G.id, "")) or {}
  local s = saved.s
  local fits = type(s) == "table" and type(s.b) == "table"
  if fits then local c, r = 8, 8 if G.size then c, r = G.size(s) end fits = #s.b == c * r end
  if fits then
    Host.s, Host.hist = s, type(saved.hist) == "table" and saved.hist or {}
    Host.Turn()
  else
    Host.New()
  end
end

-- ---- choosing: a piece, then where it goes (or, in a game with no pieces to pick up, just where)
local function pick(i)
  Host.from, Host.phase, Host.cands = i, "to", {}
  local seen = {}
  for _, m in ipairs(Host.moves) do
    if m.from == i and not seen[m.to] then seen[m.to] = true; Host.cands[#Host.cands + 1] = m.to end
  end
  table.sort(Host.cands)
end
local function go(to)                                    -- to there (of several ways, the one that takes most)
  local best
  for _, m in ipairs(Host.moves) do
    if m.from == Host.from and m.to == to and (not best or #(m.takes or {}) > #(best.takes or {})) then best = m end
  end
  if best then Host.Play(best) end
end
function Host.Touch(i)
  local G = Host.G
  if Host.phase == "over" or not Host.mine then return end
  if G.aim then i = G.aim(Host.s, i) or i end
  if Host.phase == "piece" then
    if has(Host.cands, i) then
      pick(i)
      if #Host.cands == 1 and SCAN and not DIRECT then go(Host.cands[1]) end   -- (one press, one place to go: no need to ask)
    end
  elseif Host.from and i == Host.from then choices()                          -- (put back)
  elseif has(Host.cands, i) then go(i)
  elseif Host.from then
    for _, m in ipairs(Host.moves) do if m.from == i then return pick(i) end end
  end
end

-- Oops: the last move taken back. Against the tablet that is the player's own last move and the tablet's answer to it.
function Host.Oops()
  local G = Host.G
  if G.hidden or #Host.past == 0 then return end
  local was
  repeat was = table.remove(Host.past)
  until #Host.past == 0 or G.alone or Host.mode ~= "tablet" or was.s.turn ~= 2
  while #Host.hist > was.n do table.remove(Host.hist) end
  Host.s, Host.think, Host.wait = was.s, nil, nil
  Host.Turn()
end

-- ---- how strong, how big
function Host.Lv()
  local G = Host.G
  if not G.levels then return nil end
  return G.levels[tonumber(keptg("level_" .. G.id, "")) or 2] or G.levels[2] or G.levels[1]
end
local function sized()
  local G = Host.G
  return tonumber(keptg("size_" .. G.id, "")) or G.sizes[2] or G.sizes[1]
end
function Host.Size()
  local G = Host.G
  if G.levels then
    local at = 1
    for k, v in ipairs(G.levels) do if v == Host.Lv() then at = k end end
    keepg("level_" .. G.id, tostring(at % #G.levels + 1))
    Host.fell = nil
    Say(Host.Lv().name)
    if G.restart then Host.New() end                       -- (a game whose level is how it is set out: a new one)
  elseif G.sizes then
    local n, at = sized(), 1
    for k, v in ipairs(G.sizes) do if v == n then at = k end end
    keepg("size_" .. G.id, tostring(G.sizes[at % #G.sizes + 1]))
    Host.New()
  end
end

-- ---- a step from a tile: game:N (a square), game:new, game:oops, game:mode, game:size
function Host.Do(what)
  if not Host.G then return 0 end
  local G = Host.G
  if what == "new" then Host.New(); Say("New game of " .. G.name .. ".")
  elseif what == "oops" then Host.Oops()
  elseif what == "size" then Host.Size()
  elseif what == "mode" then
    Host.mode = Host.mode == "tablet" and "friend" or "tablet"
    keepg("mode", Host.mode)
    if G.alone then Host.New() else Host.think, Host.wait = nil, nil; Host.Turn() end
  elseif tonumber(what) then Host.Touch(tonumber(what)) end
  Host.Refresh()
  return 300
end
function Host.Refresh()                                  -- the board, as the game now stands
  if not Host.on() then return end
  Show(Current)
  if State == "rest" then Status(Resting()) end
end

-- ---- what the status line says when nothing is lit
function Host.Says()
  local G, s = Host.G, Host.s
  if Host.phase == "over" then return Host.overText end
  if G.status then return G.status(s) end                -- (a game that words its own)
  if not Host.mine then return G.players[s.turn] .. " (the tablet) is thinking..." end
  if Host.from then return "Now where it goes (or the piece again, to put it back)" end
  local what = Host.phase == "piece" and (G.words and G.words.piece or "a piece") or (G.words and G.words.to or "where it goes")
  local warn = G.alert and G.alert(s)
  local you = (Host.mode == "tablet" and not G.alone) and " (you)" or ""
  local who = (G.alone and not s.two) and "" or (G.players[s.turn] .. you .. ": ")
  local text = (warn and (warn .. " ") or "") .. who .. "choose " .. what
  return text:sub(1, 1):upper() .. text:sub(2)
end

-- ---- the board's tiles, from the game as it stands: called by Show for a board with a game
function Host.Open(dev)
  local G = Host.Load(dev.game)
  if not G then return end
  if Host.G ~= G or not Host.s then Host.Use(G) end
  local s, C = Host.s, {}
  for k, v in pairs(COL0) do C[k] = (G.look and G.look[k]) or v end
  local cols, rows = 8, 8
  if G.size then cols, rows = G.size(s) end
  local gap = math.max(cols, rows) >= 6 and 2 or 4
  local cell = math.floor((348 + gap) / math.max(cols, rows)) - gap
  local size = math.floor(cell * (G.scale or 0.6))
  local cands = {}
  if Host.mine then for _, i in ipairs(Host.cands) do cands[i] = true end end
  local touchAll = G.aim and Host.mine and DIRECT and not SCAN       -- (an ordinary touch: anywhere in a column will do)
  local tiles = {}
  for i = 1, cols * rows do
    local mark, whose = G.piece(s, i)
    local own = G.tile and G.tile(s, i)
    local bg = own or (G.dark(i) and C.dark or C.light)
    if s.last and has(s.last, i) and not own then bg = C.last end
    if cands[i] and not own then bg = Host.phase == "piece" and C.can or C.to end
    if Host.from == i then bg = C.chosen end
    local won = Host.won and has(Host.won, i)
    if won and not own then bg = C.chosen end
    if won and own and not mark then mark = "★" end        -- (a counter that is its square's colour: marked, in the line that won)
    local can = cands[i] or Host.from == i or touchAll
    local t = Tile(mark or " ", can and ("game:" .. i) or "", nil, nil, { bg = bg, fg = (won and own) and "#111827" or C.marks[whose or 1], size = size }, false, false, true)
    local r, c = math.floor((i - 1) / cols) + 1, (i - 1) % cols + 1
    t.say = (G.sweep == "columns") and ("column " .. c) or ("row " .. r .. ", " .. c)
    tiles[i] = t
  end
  local level = Host.Lv()
  local under = { Tile("New game", "game:new") }
  if not G.hidden then under[#under + 1] = Tile("Oops", "game:oops") end
  if not G.solo then
    under[#under + 1] = Tile(G.alone and (Host.mode == "tablet" and "Players: one" or "Players: two")
                             or (Host.mode == "tablet" and "Against: the tablet" or "Against: a friend"), "game:mode")
  end
  if level then under[#under + 1] = Tile(level.name .. ((Host.fell and level.skill) and ": offline" or ""), "game:size")
  elseif G.sizes then
    local n = sized()
    under[#under + 1] = Tile(((G.sizenames and G.sizenames[n]) and (G.sizenames[n] .. ": ") or "") .. n .. " by " .. n, "game:size")
  end
  for _, t in ipairs(under) do tiles[#tiles + 1] = t end
  dev.tiles, dev.grid, dev.round, dev.sweep = tiles, { cols, rows }, G.round == true, G.sweep
  dev.style.lit = G.look and G.look.lit or nil
  if G.tick then Clock(Ticking) end                      -- (a game with a clock: it starts with the board)
end

-- A game of speed: any press at all is its move (press(s) gives it), with no highlight to wait for. True if it was.
function Host.Quick()
  local G = Host.G
  if not (Host.on() and G.press) or Host.phase == "over" or not Host.mine then return false end
  local m = G.press(Host.s)
  if not m then return false end
  Host.Play(m)
  Host.Refresh()
  return true
end

-- ---- the tablet's own play: any game that can say how good a board is (score) can be played against
local function search(s, depth, a, b, me)
  local G = Host.G
  local moves = G.moves(s)
  local over = G.over(s, moves)
  if over then
    if (over.winner or 0) == 0 then return 0 end
    return over.winner == me and 100000 + depth or -100000 - depth   -- (sooner wins and later losses are better)
  end
  if depth == 0 then return G.score(s, me) end
  if s.turn == me then
    local best = -1e9
    for _, m in ipairs(moves) do
      best = math.max(best, search(G.play(s, m), depth - 1, a, b, me))
      a = math.max(a, best)
      if a >= b then break end
    end
    return best
  end
  local best = 1e9
  for _, m in ipairs(moves) do
    best = math.min(best, search(G.play(s, m), depth - 1, a, b, me))
    b = math.min(b, best)
    if a >= b then break end
  end
  return best
end
function Host.Best(s, level)
  local G = Host.G
  local moves, best, choice = G.moves(s), -1e9, {}
  for _, m in ipairs(moves) do
    local v = (level or 2) <= 0 and 0 or search(G.play(s, m), (level or 2) - 1, -1e9, 1e9, s.turn)
    if v > best then best, choice = v, { m } elseif v == best then choice[#choice + 1] = m end
  end
  return choice[math.random(#choice)]
end
local function moved(m)                                  -- the tablet's move is made: shown, and the highlight starts afresh
  if m then Host.Play(m) end
  if Host.on() then
    Show(Current)
    if State == "rest" then Status(Resting()) else Rest() end
  end
end
-- Ten times a second while the tablet is thinking, or waiting for a stronger player's answer.
function Host.Tick()
  local G = Host.G
  if G.tick and Host.on() and Host.phase ~= "over" and not Host.think and not Host.wait then
    local t, words = G.tick(Host.s, 100)                 -- the game's own clock: a new game back when something has happened
    if t then
      Host.s = t
      if words then Say(words) end
      Host.Turn()
      Show(Current)
      if State == "rest" then Status(Resting()) end
    end
  end
  if Host.think then
    Host.think = Host.think - 100
    if Host.think > 0 then return end
    Host.think = nil
    local lv = Host.Lv()
    local url = lv and G.remote and G.remote(Host.s, lv)
    if url then                                            -- a stronger player than the tablet: asked, and waited for
      Host.wait = 80                                       -- up to eight seconds
      Vml("Fetch", url, "", "GameRemote")
    else
      local slip = lv and lv.slip and math.random() < lv.slip    -- (an easy level: now and then, any move at all)
      moved(Host.Best(Host.s, slip and 0 or ((lv and lv.own) or G.level or 2)))
    end
    Clock(Ticking)
  elseif Host.wait then
    Host.wait = Host.wait - 1
    if Host.wait <= 0 then Host.Remote("", "no answer in time") end
  end
end
-- The stronger player's answer has come (or has not): its move, or failing that the tablet's own.
function Host.Remote(answer, problem)
  if not Host.wait then return end
  local G, m, why = Host.G, nil, nil
  if (problem or "") == "" then m, why = G.answer(Host.s, answer) end
  if why == "other" then return end                      -- (about a position since left)
  Host.wait = nil
  Host.fell = not m
  moved(m or Host.Best(Host.s, G.level or 2))
  Clock(Ticking)
end
