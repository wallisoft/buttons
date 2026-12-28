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
function Host.busy()
  return Host.think ~= nil or Host.wait ~= nil or (Host.on() and Host.G.tick ~= nil and Host.phase ~= "over")
         or (Host.far ~= nil and Host.far.stage ~= "ready" and Host.on()) or Host.Listening()
end
function Host.on() return Shown == "main" and Current ~= nil and Host.G ~= nil and Current.game == Host.G.id end

-- ---- a friend far away. Two tablets are joined by both pressing at the same moment (server/play.php: within five
-- seconds, and only if exactly two pressed), with no names and no accounts. All that then passes between them is
-- moves, each checked here against the rules before it is played, so nothing but a legal move can arrive. Both are
-- shown the same picture, to tell a friend on the phone from a stranger who happened to press just then.
FAR = "https://api.tiny-web.uk/play.php"
CANFAR = { draughts = true, four = true, reversi = true, noughts = true, chess = true }
local PICTURES = { { "🐶", "dog" }, { "🐱", "cat" }, { "🐸", "frog" }, { "🐧", "penguin" }, { "🐝", "bee" }, { "🐙", "octopus" },
                   { "🍎", "apple" }, { "🍌", "banana" }, { "⭐", "star" }, { "🚗", "car" }, { "🌈", "rainbow" }, { "🌻", "sunflower" } }
local function ask(url)
  Host.far.busy, Host.far.quiet = true, 0
  Vml("Fetch", url, "", "GameFar")
end
-- Who I am to a friend: a picture (one of PICTURES, given at random until chosen) and, if someone has typed one, a
-- name. And this tablet's own secret, which the server gives it once (a=hello) and is what a friendship hangs on.
function Host.Me()
  local av = tonumber(keptg("avatar", ""))
  if not av or not PICTURES[av] then av = math.random(#PICTURES); keepg("avatar", av) end
  return { avatar = av, name = keptg("name", ""), dev = keptg("dev", "") }
end
local function called(name, avatar)                      -- a person, as shown: their picture and their name (or its word)
  local pic = PICTURES[tonumber(avatar) or 0]
  local word = (name or "") ~= "" and name or (pic and (pic[2]:sub(1, 1):upper() .. pic[2]:sub(2)) or "a friend")
  return (pic and (pic[1] .. " ") or "") .. word
end
local function mine()                                    -- (what is sent of me with a press, an asking or a yes)
  local me = Host.Me()
  return (me.dev ~= "" and ("&dev=" .. me.dev) or "") .. "&avatar=" .. me.avatar .. "&name=" .. me.name:gsub("[^%w]", function(ch) return string.format("%%%02X", ch:byte()) end)
end
function Host.Friends() return json.decode(keptg("friends", "")) or {} end
local function friend(fid) for _, f in ipairs(Host.Friends()) do if f.fid == fid then return f end end end
local function befriend(fid)                             -- the friend I am playing is kept (both of us said so)
  local far = Host.far
  if not fid or not far or far.fid == fid then return end
  far.fid = fid
  local list, them = Host.Friends(), far.them or {}
  local had = false
  for _, f in ipairs(list) do if f.fid == fid then f.name, f.avatar, had = them.name or f.name, them.avatar or f.avatar, true end end
  if not had then
    list[#list + 1] = { fid = fid, name = them.name or "", avatar = them.avatar or 0 }
    Notice = called(them.name, them.avatar) .. " is now a friend"
    Say(Notice)
  end
  keepg("friends", json.encode(list))
end
function Host.FarGo(fid)                                 -- I have pressed (or, with a friend named, asked them)
  local far = Host.far
  if not far or far.stage ~= "ready" or far.busy then return end
  far.why, far.fails, far.asking = nil, 0, fid
  if Host.Me().dev == "" and not far.nodev then far.stage = "hello"; ask(FAR .. "?a=hello")     -- (first time: this tablet's own secret)
  else
    far.stage = "pressing"
    ask(FAR .. (fid and ("?a=ask&fid=" .. fid) or "?a=go") .. "&game=" .. Host.G.id .. mine())
  end
  Clock(Ticking)
end
function Host.FarLeave(why)                              -- back to waiting to join (and my friend is told, if I was playing)
  local far = Host.far
  if not far then return end
  if far.stage == "playing" and far.me then Vml("Fetch", FAR .. "?a=leave&me=" .. far.me, "", "") end
  Host.far = { stage = "ready", out = {}, why = why and (why .. " Press together to join up again") or nil }
  Host.Turn()
end
function Host.FarTick()                                  -- ten times a second: what is waiting to be sent, or asked
  local far = Host.far
  if far.busy then                                       -- (an answer that never comes is given up on after ten seconds)
    far.quiet = far.quiet + 100
    if far.quiet > 10000 then far.busy = false; Host.Far("", "no answer") end
    return
  end
  if far.stage == "playing" and #far.out > 0 then return ask(table.remove(far.out, 1)) end
  far.poll = (far.poll or 0) - 100
  if far.poll > 0 then return end
  if far.stage == "waiting" then far.poll = 700; ask(FAR .. "?a=who&me=" .. far.me)
  elseif far.stage == "playing" then far.poll = 1500; ask(FAR .. "?a=moves&me=" .. far.me .. "&after=" .. far.n) end
end
local function theirs(m)                                 -- a move from my friend, as one of the moves that can be made here
  local a, b = tostring(m):match("^(%d+)-(%d+)$")
  local from, to = tonumber(a), tonumber(b or m)
  if not to then return nil end
  local best
  for _, mv in ipairs(Host.moves or {}) do
    if mv.from == from and mv.to == to and (not best or #(mv.takes or {}) > #(best.takes or {})) then best = mv end
  end
  return best
end
function Host.Far(answer, problem)                       -- the server's answer
  local far = Host.far
  if not far or far.stage == "ready" then return end
  far.busy = false
  local got = (problem or "") == "" and json.decode(answer or "") or nil
  if type(got) ~= "table" then
    far.fails = (far.fails or 0) + 1
    if far.fails >= 5 or far.stage ~= "playing" then Host.FarLeave("No connection."); Host.Refresh() end
    return
  end
  far.fails = 0
  if far.stage == "hello" then                           -- this tablet's own secret has come: now the press itself
    if type(got.dev) == "string" and #got.dev == 32 then keepg("dev", got.dev) else far.nodev = true end   -- (none given: played without, and no friends kept)
    far.stage = "ready"
    return Host.FarGo(far.asking)
  end
  if far.stage == "pressing" then
    if far.asking and not got.me then Host.FarLeave(got.error == "not a friend" and "They are no longer a friend." or "That did not work."); return Host.Refresh() end
    if not got.me then Host.FarLeave(got.error == "busy" and "Too many presses: wait a minute." or "That did not work."); return Host.Refresh() end
    far.me, far.stage, far.poll = got.me, "waiting", 500
  elseif far.stage == "waiting" then
    if got.state == "joined" and PICTURES[got.picture or 0] then
      local pic = PICTURES[got.picture]
      far.stage, far.seat, far.n, far.poll = "playing", got.seat == 2 and 2 or 1, 0, 1500
      far.them = type(got.them) == "table" and { name = tostring(got.them.name or ""):gsub("[^%w ]", ""):sub(1, 12), avatar = tonumber(got.them.avatar) or 0 } or {}
      Host.New()
      local who = far.asking and friend(far.asking) or (type(got.fid) == "string" and friend(got.fid)) or nil
      if type(got.fid) == "string" then far.fid = got.fid end
      -- (a friend already: no need of the picture. Otherwise the picture both have, and who it is)
      Notice = who and ("Joined with " .. called(who.name, who.avatar) .. ". You are " .. Host.G.players[far.seat])
               or ("Joined with " .. called(far.them.name, far.them.avatar) .. ". You both have " .. pic[1] .. " " .. pic[2])
      Say(who and ("Joined with " .. ((who.name ~= "" and who.name) or "your friend") .. ". You are " .. Host.G.players[far.seat] .. ".")
          or ("Joined up. You both have the " .. pic[2] .. ". You are " .. Host.G.players[far.seat] .. "."))
      Host.Refresh()
    elseif got.state == "crowded" then Host.FarLeave("Too many pressed at once."); Host.Refresh()
    elseif got.state == "expired" then Host.FarLeave(far.asking and "Your friend did not answer." or "Nobody else pressed."); Host.Refresh() end
  elseif far.stage == "playing" then
    if got.ok == false then Host.FarLeave("The two boards fell out of step."); return Host.Refresh() end
    local changed = false
    if type(got.fid) == "string" and got.fid ~= far.fid then befriend(got.fid); changed = true end
    for _, mv in ipairs(type(got.moves) == "table" and got.moves or {}) do
      if mv.n == far.n + 1 then
        far.n = mv.n
        if mv.seat ~= far.seat then
          if mv.m == "new" then Host.New(); Say("Your friend has started a new game.")
          else
            local m = Host.s.turn ~= far.seat and Host.phase ~= "over" and theirs(mv.m) or nil
            if not m then Host.FarLeave("The two boards fell out of step."); return Host.Refresh() end
            Host.Play(m)
          end
          changed = true
        end
      end
    end
    if got.gone then Host.FarLeave("Your friend has left."); changed = true end
    if changed and Host.on() then
      Show(Current)
      if State == "rest" then Status(Resting()) else Rest() end
    end
  end
end

-- ---- friends: the list, and being asked. Only a friend can ask (the server will carry an asking from nobody else),
-- and it is listened for only while the games are on show and nothing is being played with anyone.
function Host.FriendsBoard()                             -- a board of its own: each friend to ask, then my picture and name
  local G, me, tiles = Host.G, Host.Me(), {}
  for _, f in ipairs(Host.Friends()) do
    if #tiles < 11 then
      tiles[#tiles + 1] = Host.forgetting and { name = "Forget " .. called(f.name, f.avatar), ["do"] = "game:forget:" .. f.fid, style = { bg = "#7F1D1D" } }
                          or { name = "Ask " .. called(f.name, f.avatar), ["do"] = "game:ask:" .. f.fid }
    end
  end
  if #tiles == 0 then tiles[1] = { name = "No friends yet: join up, then Keep as friend", ["do"] = "wait:0.1", style = { size = 15 } } end
  tiles[#tiles + 1] = { name = "My picture: " .. PICTURES[me.avatar][1], ["do"] = "game:picture" }
  tiles[#tiles + 1] = { name = "My name: " .. (me.name ~= "" and me.name or "(none)"), ["do"] = "game:name" }
  if #Host.Friends() > 0 then tiles[#tiles + 1] = { name = Host.forgetting and "Done" or "Forget a friend...", ["do"] = "game:forgetting" } end
  Show(Tidy({ id = "friends", name = "Friends", big = #tiles <= 6, style = { size = 18 }, bar = { name = G.name, ["do"] = "go:" .. G.id }, tiles = tiles }))
  if State == "rest" then Status(Resting()) end
  return 300
end
function Host.Listening()
  if Shown ~= "main" or not Current or Editing then return false end
  if not (Current.id == "games" or (Host.on() and Host.far and Host.far.stage == "ready")) then return false end
  return keptg("dev", "") ~= "" and keptg("friends", "") ~= "" and #Host.Friends() > 0
end
function Host.Listen()                                   -- every five seconds: has a friend asked?
  Host.lis = Host.lis or { poll = 0 }
  local lis = Host.lis
  if Host.invite then                                    -- (an asking lasts a minute)
    Host.invite.left = Host.invite.left - 100
    if Host.invite.left <= 0 then Host.invite, Notice = nil, ""; if State == "rest" then Status(Resting()) end end
  end
  if lis.busy then lis.quiet = (lis.quiet or 0) + 100; if lis.quiet > 10000 then lis.busy = false end return end
  lis.poll = lis.poll - 100
  if lis.poll > 0 then return end
  lis.poll, lis.busy, lis.quiet = 5000, true, 0
  Vml("Fetch", FAR .. "?a=asked&dev=" .. keptg("dev", ""), "", "GameAsked")
end
function Host.Asked(answer, problem)                     -- who has asked; or, after a yes, the game to join
  if Host.lis then Host.lis.busy = false end
  local got = (problem or "") == "" and json.decode(answer or "") or nil
  if type(got) ~= "table" then return end
  if got.me and got.game and CANFAR[got.game] then       -- my yes was taken: to that game, joined
    DoStep("go:" .. got.game)
    if not Host.G or Host.G.id ~= got.game then return end
    Host.mode = "far"
    keepg("mode", "far")
    Host.far = { stage = "waiting", me = got.me, out = {}, poll = 200, fails = 0 }
    Host.New()
    Clock(Ticking)
    return Host.Refresh()
  end
  if got.ok == false then Notice = "They have stopped asking"; if State == "rest" then Status(Resting()) end return end
  if Host.invite or type(got.asks) ~= "table" then return end
  for _, k in ipairs(got.asks) do
    local f = type(k.fid) == "string" and friend(k.fid)
    local g = CANFAR[k.game] and Host.Load(k.game)
    if f and g then
      Host.invite = { ask = k.ask, fid = k.fid, game = k.game, left = 55000 }
      Notice = called(f.name, f.avatar) .. " asks: " .. g.name .. "? " .. ((DIRECT and not SCAN) and "Touch here for yes" or "Press for yes")
      Say(((f.name ~= "" and f.name) or "A friend") .. " asks you to play " .. g.name .. ". Press for yes.")
      if State == "rest" then Status(Resting()) end
      return
    end
  end
end

-- ---- whose turn, and what they may do
local function choices()
  Host.from, Host.cands = nil, {}
  local two = false                                      -- (some games mix the two: a piece to pick up, or a square that is a move by itself)
  for _, m in ipairs(Host.moves) do if m.from then two = true end end
  Host.phase = two and "piece" or "to"
  local seen = {}
  for _, m in ipairs(Host.moves) do
    local i = two and (m.from or m.to) or m.to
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
  if Host.far then Host.mine = Host.far.stage == "playing" and s.turn == Host.far.seat end   -- (a friend far away: only my own side)
  choices()
  if not Host.mine and not Host.far then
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
  local far = Host.far
  if far and far.stage == "playing" and before.turn == far.seat then   -- mine: told to my friend
    far.n = far.n + 1
    far.out[#far.out + 1] = FAR .. "?a=move&me=" .. far.me .. "&n=" .. far.n .. "&m=" .. (m.from and (m.from .. "-" .. m.to) or tostring(m.to))
  end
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
  if G.tablet then Host.mode = "tablet" end              -- (a game only ever played against the tablet)
  Host.hist, Host.past, Host.think, Host.wait, Host.fell = {}, {}, nil, nil, nil
  Host.far = nil
  if Host.mode == "far" then
    if CANFAR[G.id] and not G.alone then Host.far = { stage = "ready", out = {} }; return Host.New() end
    Host.mode = "tablet"                                   -- (a game that cannot be played far apart: against the tablet)
  end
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
      for _, m in ipairs(Host.moves) do if not m.from and m.to == i then return Host.Play(m) end end   -- (a move by itself)
      pick(i)
      if #Host.cands == 1 and SCAN and not DIRECT then go(Host.cands[1]) end   -- (one press, one place to go: no need to ask)
    end
  elseif Host.from and i == Host.from then choices()                          -- (put back)
  elseif has(Host.cands, i) then go(i)
  elseif Host.from then
    for _, m in ipairs(Host.moves) do if not m.from and m.to == i then return Host.Play(m) end end
    for _, m in ipairs(Host.moves) do if m.from == i then return pick(i) end end
  end
end

-- Oops: the last move taken back. Against the tablet that is the player's own last move and the tablet's answer to it.
function Host.Oops()
  local G = Host.G
  if G.hidden or #Host.past == 0 or Host.far then return end   -- (not with a friend far away: their board would not follow)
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
  if what == "join" then Host.FarGo()
  elseif what == "keep" then                             -- I would like to keep this friend (it takes both of us)
    local far = Host.far
    if far and far.stage == "playing" and not far.kept then
      far.kept = true
      far.out[#far.out + 1] = FAR .. "?a=keep&me=" .. far.me
      Notice = "Asked. If " .. called(far.them and far.them.name, far.them and far.them.avatar) .. " says keep too, you are friends"
    end
  elseif what == "friends" then Host.forgetting = false; return Host.FriendsBoard()
  elseif what == "picture" then                          -- my picture: the next one
    keepg("avatar", Host.Me().avatar % #PICTURES + 1)
    return Host.FriendsBoard()
  elseif what == "name" then                             -- my name: typed (by me, or by someone for me)
    local typed = Vml("PromptDialog", "Your name", "The name a friend you join will see (twelve letters at most), or leave it empty", Host.Me().name)
    keepg("name", (tostring(typed or ""):gsub("[^%w ]", ""):sub(1, 12)))
    return Host.FriendsBoard()
  elseif what:match("^ask:") then                        -- ask this friend to play the game I was on
    local fid = what:sub(5)
    DoStep("go:" .. G.id)
    if Host.far and Host.far.stage == "ready" then Host.FarGo(fid) end
  elseif what == "forgetting" then                       -- (the list turns to who to forget, and back)
    Host.forgetting = not Host.forgetting
    return Host.FriendsBoard()
  elseif what:match("^forget:") then
    local fid, list = what:sub(8), {}
    for _, f in ipairs(Host.Friends()) do if f.fid ~= fid then list[#list + 1] = f end end
    keepg("friends", json.encode(list))
    if Host.Me().dev ~= "" then Vml("Fetch", FAR .. "?a=forget&dev=" .. Host.Me().dev .. "&fid=" .. fid, "", "") end
    return Host.FriendsBoard()
  elseif what == "leave" then Host.FarLeave("You have left.")
  elseif what == "new" and Host.far then
    if Host.far.stage == "playing" then                    -- both boards start again
      Host.far.n = Host.far.n + 1
      Host.far.out[#Host.far.out + 1] = FAR .. "?a=move&me=" .. Host.far.me .. "&n=" .. Host.far.n .. "&m=new"
      Host.New(); Say("New game of " .. G.name .. ".")
    end
  elseif what == "new" then Host.New(); Say("New game of " .. G.name .. ".")
  elseif what == "oops" then Host.Oops()
  elseif what == "size" then Host.Size()
  elseif what == "mode" then
    if Host.far then Host.FarLeave() end
    local order = (CANFAR[G.id] and not G.alone) and { tablet = "friend", friend = "far", far = "tablet" } or { tablet = "friend", friend = "tablet", far = "tablet" }
    Host.mode = order[Host.mode] or "tablet"
    keepg("mode", Host.mode)
    Host.far = nil
    if Host.mode == "far" then
      Host.far = { stage = "ready", out = {} }
      Host.New()
      Say("A friend far away. Press together to join up.")
      if keptg("named", "") == "" and not SCAN then          -- the first time, for someone who can type: their name
        keepg("named", "1")                                  -- (with one press on it is not asked: the picture will do, and Friends has the name)
        Host.Do("name")
        DoStep("go:" .. G.id)
      end
    elseif G.alone then Host.New()
    else Host.think, Host.wait = nil, nil; Host.Turn() end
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
  local far = Host.far
  if far and far.stage == "ready" then return far.why or "Press together with your friend to join up" end
  if far and (far.stage == "pressing" or far.stage == "waiting") then return "Pressed. Waiting for your friend to press..." end
  if Host.phase == "over" then return Host.overText end
  if far and not Host.mine then return G.players[s.turn] .. " (your friend) to move" end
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

-- A file a game carries with the app (G.carries: too big to be in its rules), asked for once and given to it.
function Host.Carried(text, problem)
  local G = Host.carrying and Host.Load(Host.carrying)
  Host.carrying = nil
  if G and G.carried and (problem or "") == "" and (text or "") ~= "" then G.carried(text) end
end
-- ---- the board's tiles, from the game as it stands: called by Show for a board with a game
function Host.Open(dev)
  local G = Host.Load(dev.game)
  if not G then return end
  Host.fetched = Host.fetched or {}
  if G.carries and not Host.fetched[G.id] and not Host.carrying then
    Host.fetched[G.id], Host.carrying = true, G.id
    Vml("Carried", G.carries, "GameCarried")
  end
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
    local mark, whose, small = G.piece(s, i)             -- (small: a label on a square, not a piece)
    local own = G.tile and G.tile(s, i)
    local bg = own or (G.dark(i) and C.dark or C.light)
    if s.last and has(s.last, i) and not own then bg = C.last end
    if cands[i] and not own then bg = Host.phase == "piece" and C.can or C.to end
    if Host.from == i then bg = C.chosen end
    local won = Host.won and has(Host.won, i)
    if won and not own then bg = C.chosen end
    if won and own and not mark then mark = "★" end        -- (a counter that is its square's colour: marked, in the line that won)
    local can = cands[i] or Host.from == i or touchAll
    local t = Tile(mark or " ", can and ("game:" .. i) or "", nil, nil, { bg = bg, fg = (won and own) and "#111827" or C.marks[whose or 1], size = small and math.floor(size * 0.6) or size }, false, false, true)
    local r, c = math.floor((i - 1) / cols) + 1, (i - 1) % cols + 1
    t.say = (G.sweep == "columns") and ("column " .. c) or ("row " .. r .. ", " .. c)
    tiles[i] = t
  end
  local level = Host.Lv()
  local under = { Tile("New game", "game:new") }
  local far = Host.far
  if far and far.stage == "playing" then under[#under + 1] = Tile("Leave", "game:leave")
  elseif far then under = { Tile("Join up", "game:join"), Tile("Friends", "game:friends") }
  elseif not G.hidden then under[#under + 1] = Tile("Oops", "game:oops") end
  if not G.solo and not G.tablet then
    under[#under + 1] = Tile(G.alone and (Host.mode == "tablet" and "Players: one" or "Players: two")
                             or (far and "Friend far away" or (Host.mode == "tablet" and "Against: the tablet" or "Against: a friend")), "game:mode")
  end
  if far then                                            -- (how strong the tablet plays is nothing to do with a friend)
    if far.stage == "playing" and not far.fid and Host.Me().dev ~= "" then
      under[#under + 1] = Tile(far.kept and "Asked to keep" or "Keep as friend", far.kept and "" or "game:keep")
    end
  elseif level then under[#under + 1] = Tile(level.name .. ((Host.fell and level.skill) and ": offline" or ""), "game:size")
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
  if Host.invite then                                    -- a friend has asked: a press is yes
    local inv, me = Host.invite, Host.Me()
    Host.invite, Notice = nil, "Joining..."
    Host.lis.busy = true
    Vml("Fetch", FAR .. "?a=accept&ask=" .. inv.ask .. mine(), "", "GameAsked")
    return true
  end
  if Host.on() and Host.far and Host.far.stage == "ready" then Host.FarGo(); Host.Refresh(); return true end   -- joining up: any press is the press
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
  if Host.Listening() then Host.Listen() end
  if not G then return end
  if Host.far then Host.FarTick() end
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
    local own = G.mind and G.mind(Host.s, lv)              -- (a game that judges and answers by itself, from what it carries)
    local url = not own and lv and G.remote and G.remote(Host.s, lv)
    if own then Host.fell = nil; moved(own)
    elseif url then                                            -- a stronger player than the tablet: asked, and waited for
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
