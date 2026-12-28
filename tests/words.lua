-- Word Cross, for real: the rules through the games' host, against the live server (server/words.php).
--   lua5.4 tests/words.lua . <folder with dkjson.lua>          (needs the internet, and curl)
package.path = (arg[2] or "../vml-github/vml/lua") .. "/?.lua;" .. package.path
json = require("dkjson")
local ok, bad = 0, 0
local function check(name, cond) if cond then ok = ok + 1 else bad = bad + 1 print("FAIL " .. name) end end
local online = true
local function web(url) if not online then return "" end local p = io.popen("curl -s -m 8 '" .. url .. "'") local t = p:read("a") p:close() return t end
local store = {}
Keep = function(k, v) store[k] = tostring(v) end
Kept = function(k, d) local v = store[k] if v == nil or v == "" then return d end return v end
Say = function() end; Clock = function() end; Show = function() end; Status = function() end; Rest = function() end
Resting = function() return Host.Says() end
Tile = function(n, d) return { name = n, ask = d } end
Ticking, State, Shown, SCAN, DIRECT, Notice, Editing = false, "rest", "main", false, true, "", false
local carries = false                                    -- whether the app has its word list with it
Vml = function(what, url, body, handler)
  if what == "Carried" then
    local text = ""
    if carries then local f = io.open(arg[1] .. "/" .. url) text = f:read("a") f:close() end
    Host.Carried(text, text == "" and "not with the app" or "")
    return ""
  end
  if what ~= "Fetch" then return "" end
  local t = web(url)
  if handler == "GameRemote" then Host.Remote(t, t == "" and "no answer" or "") end
  return ""
end
GAMESRC = {}
do local f = io.open(arg[1] .. "/games/words.lua") GAMESRC.words = f:read("a") f:close() end
dofile(arg[1] .. "/games/host.lua")
math.randomseed(os.time())
store.game_mode = "friend"                               -- (left so by another game: this one is against the tablet all the same)
store.game_level_words = "5"
Current = { id = "words", game = "words", style = {} }
Host.Open(Current)
local function ticks(n) for _ = 1, n do Host.Tick() end end
local function rack(letters)                             -- give me these letters (the test's own hand)
  for k = 1, 7 do Host.s.b[56 + k] = letters:sub(k, k) end
  Host.Turn()
end
local function lay(word, at, step)                       -- put a word down, a letter at a time: from my letters to the board
  for k = 1, #word do
    for i = 57, 63 do
      if Host.s.b[i] == word:sub(k, k) then Host.Touch(i); Host.Touch(at + (k - 1) * step) break end
    end
  end
end
local s = Host.s
check("a board of 64 squares, seven letters each, 38 in the bag", #s.b == 64 and #s.r2 == 7 and #s.bag == 38 and s.b[57] ~= "" and s.b[63] ~= "")
check("against the tablet whatever another game left", Host.mode == "tablet" and Host.mine == true)
check("the first choice is a letter or the play square", Host.phase == "piece" and #Host.cands == 8)
check("the level tile and no mode tile", #Current.tiles == 66 and Current.tiles[66].name == "Very hard")
-- a word that is not one comes back
rack("xqzvwkj")
lay("xqz", 26, 1)
check("three letters down, in a line", #Host.s.put == 3 and Host.s.b[26] == "x" and Host.s.b[28] == "z" and Host.s.b[57] == "")
check("the next may only go in that row", (function() for _, m in ipairs(Host.moves) do if m.from and m.from > 56 and (m.to - 1) // 8 ~= 3 then return false end end return true end)())
Host.Touch(64)
check("played: waiting to be checked", Host.s.turn == 2 and Host.mine == false)
ticks(12)
check("not a word: the letters are back and it is my turn", Host.s.turn == 1 and #Host.s.put == 0 and Host.s.b[26] == "" and Host.s.b[57] == "x" and Host.s.msg:find("XQZ is not in the word list") ~= nil)
-- a letter taken back
Host.Touch(57); Host.Touch(28); Host.Touch(28)
check("(nothing left picked up)", Host.phase == "piece" and Host.from == nil)
check("a letter put down and taken back", #Host.s.put == 0 and Host.s.b[57] == "x" and Host.s.b[28] == "")
-- a real word, off the star, then on it
rack("houseqz")
lay("house", 1, 1); Host.Touch(64); ticks(12)
check("the first word must cover the star", Host.s.turn == 1 and Host.s.sc[1] == 0 and Host.s.msg:find("star") ~= nil)
lay("house", 26, 1); Host.Touch(64); ticks(12)
s = Host.s
check("HOUSE scores (9, doubled on the star's square: 18)", s.sc[1] == 18 and s.b[26] == "h" and s.b[30] == "e")
check("my letters are made up to seven again", (function() for i = 57, 63 do if s.b[i] == "" then return false end end return true end)())
check("the tablet has answered with a word of its own, joined on", s.turn == 1 and s.n == 2 and #s.last >= 1 and s.sc[2] > 0 and #s.r2 == 7 and s.msg:find("Tablet: %u+ %+%d+") ~= nil)
check("the letters all came from the bag", #s.bag == 38 - 5 - #s.last)
print("  " .. Host.Says())
-- swapping
local before = #Host.s.bag
Host.Touch(64); ticks(12)
check("with nothing put down, the play square swaps my letters, and the tablet plays on", Host.s.n == 3 and Host.s.turn == 1 and #Host.s.bag <= before)
-- no internet
online = false
rack("catdogs"); 
local free
for i = 1, 56 do if Host.s.b[i] == "" then free = i break end end
Host.Touch(57); Host.Touch(free); Host.Touch(64); ticks(12)
check("with no internet the letter comes back and it says so", Host.s.turn == 1 and #Host.s.put == 0 and Host.s.b[57] == "c" and Host.s.msg:find("No internet") ~= nil and Host.fell == true)
online = true
-- kept, and found again
local kept = json.decode(store.game_state_words)
check("the game is kept as it stands", kept and #kept.s.b == 64 and kept.s.sc[1] == 18)
Host.G, Host.s = nil, nil
Host.Open(Current)
check("and is there when the board is opened again", Host.s.sc[1] == 18 and Host.s.b[26] == "h")
-- a whole game: the tablet's side played both ways until it ends (my turns: swap or pass)
for _ = 1, 40 do if Host.phase == "over" then break end Host.Touch(64); ticks(12) end
check("a game of passing ends, with a result", Host.phase == "over" and Host.overText ~= nil)
print("  " .. tostring(Host.overText))
-- ---- and again with the word list carried: no internet at all
online, carries = false, true
Host.fetched, Host.G, Host.s, store.game_state_words = nil, nil, nil, nil
Host.Open(Current)
check("a new game, with the list carried", Host.s.n == 1 and Host.s.sc[1] == 0)
rack("xqzvwkj"); lay("xqz", 26, 1); Host.Touch(64); ticks(12)
check("carried: not a word, said so with no internet", Host.s.turn == 1 and #Host.s.put == 0 and Host.s.msg:find("XQZ is not in the word list") ~= nil and not Host.fell)
rack("houseqz"); lay("house", 1, 1); Host.Touch(64); ticks(12)
check("carried: the first word must cover the star", Host.s.turn == 1 and Host.s.msg:find("star") ~= nil)
lay("house", 26, 1)
local t0 = os.clock()
Host.Touch(64); ticks(12)
local took = os.clock() - t0
s = Host.s
check("carried: HOUSE scores 18 and the tablet answers", s.sc[1] == 18 and s.turn == 1 and s.n == 2 and #s.last >= 1 and s.sc[2] > 0 and #s.r2 == 7)
print("  " .. Host.Says() .. "   [" .. math.floor(took * 1000) .. " ms]")
store.game_level_words = "1"
rack("gardenx"); 
local r, c
for i = 1, 56 do if Host.s.b[i] == "" then r = i end end
Host.Touch(64); ticks(12)                                 -- (swap: the tablet's turn at Very easy)
print("  very easy: " .. Host.Says())
for _ = 1, 60 do if Host.phase == "over" then break end Host.Touch(64); ticks(12) end
check("carried: a game played out offline ends with a result", Host.phase == "over" and Host.overText ~= nil)
print("  " .. tostring(Host.overText))
print(ok .. " passed, " .. bad .. " failed")
