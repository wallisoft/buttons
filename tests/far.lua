-- A friend far away, for real: this is one player, through the games' host and the live server; the friend is played
-- by plain web requests. Joining by pressing together, moves each way, a move that is not legal, and leaving.
--   lua5.4 tests/far.lua . <folder with dkjson.lua>          (needs the internet, and curl)
package.path = (arg[2] or "../vml-github/vml/lua") .. "/?.lua;" .. package.path
json = require("dkjson")
local ok, bad = 0, 0
local function check(name, cond) if cond then ok = ok + 1 else bad = bad + 1 print("FAIL " .. name) end end
local function web(url) local p = io.popen("curl -s -m 8 '" .. url .. "'") local t = p:read("a") p:close() return t end
local store = {}
Keep = function(k, v) store[k] = tostring(v) end
Kept = function(k, d) local v = store[k] if v == nil or v == "" then return d end return v end
Say = function() end; Clock = function() end; Show = function() end; Status = function() end; Rest = function() end
Resting = function() return Host.Says() end
Tile = function(n, d) return { name = n, ask = d } end
Ticking, State, Shown, SCAN, DIRECT, Notice = false, "rest", "main", true, false, ""
Vml = function(what, url, body, handler)
  if what ~= "Fetch" then return "" end
  local t = web(url)
  if handler == "GameFar" then Host.Far(t, t == "" and "no answer" or "") end
  return ""
end
GAMESRC = {}
do local f = io.open(arg[1] .. "/games/four.lua") GAMESRC.four = f:read("a") f:close() end
dofile(arg[1] .. "/games/host.lua")
math.randomseed(os.time())
Current = { id = "four", game = "four", style = {} }
Host.Open(Current)
local function ticks(n) for _ = 1, n do Host.Tick() end end
local function friend(q) return json.decode(web(FAR .. "?" .. q)) or {} end

Host.Do("mode"); Host.Do("mode")
check("the third way to play is a friend far away", Host.mode == "far" and Host.far and Host.far.stage == "ready" and Host.Says():find("together") ~= nil)
check("nothing can be played before joining", Host.mine == false)

local B = friend("a=go&game=four").me                    -- my friend presses...
check("my friend's press is taken", type(B) == "string" and #B == 32)
check("a press here is the joining press", Host.Quick() == true and Host.far.stage == "waiting")   -- ...and so do I
ticks(12)
check("joined, and second to press is the second player", Host.far.stage == "playing" and Host.far.seat == 2 and Host.mine == false)
local fb = friend("a=who&me=" .. B)
check("my friend is joined too, with the same picture", fb.state == "joined" and fb.seat == 1 and Notice:find("You both have") ~= nil)
check("the status line waits for my friend", Host.Says():find("your friend") ~= nil)

check("my friend's move is taken by the server", friend("a=move&me=" .. B .. "&n=1&m=39").ok == true)
ticks(20)
check("and arrives on my board", Host.s.b[39] == 1 and Host.mine == true and Host.far.n == 1)
Host.Do("38")                                            -- my move: the bottom of the third column
check("my move is on my board", Host.s.b[38] == 2 and Host.mine == false)
ticks(3)
local seen = friend("a=moves&me=" .. B .. "&after=1")
check("and reaches my friend", seen.moves and seen.moves[1] and seen.moves[1].n == 2 and seen.moves[1].seat == 2 and seen.moves[1].m == "38")
Host.Do("oops")
check("no taking back with a friend far away", Host.s.b[38] == 2)

friend("a=move&me=" .. B .. "&n=3&m=1")                  -- not a legal move: the top of an empty column
ticks(20)
check("a move that cannot be made is not played, and the game is left", Host.s.b[1] == 0 and Host.far.stage == "ready" and (Host.far.why or ""):find("out of step") ~= nil)

-- again, and this time my friend leaves
B = friend("a=go&game=four").me
Host.Do("join")
ticks(12)
check("joined again", Host.far.stage == "playing")
friend("a=who&me=" .. B)
friend("a=leave&me=" .. B)
ticks(20)
check("my friend leaving is said", Host.far.stage == "ready" and (Host.far.why or ""):find("has left") ~= nil)
-- and pressing alone joins nobody (not waited out here: the server gives up after twenty-five seconds)
Host.Do("mode")
check("and back to the tablet", Host.mode == "tablet" and Host.far == nil and Host.mine == true)
print(ok .. " passed, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
