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
  if what == "PromptDialog" then return "Steve <b>" end   -- (what someone types for a name: more than is allowed)
  if what ~= "Fetch" then return "" end
  local t = web(url)
  if handler == "GameFar" then Host.Far(t, t == "" and "no answer" or "") end
  if handler == "GameAsked" then Host.Asked(t, t == "" and "no answer" or "") end
  return ""
end
Editing = false
Tidy = function(d) return d end
DoStep = function(step)                                  -- (go:BOARD is all a game asks of Buttons here)
  local id = step:match("^go:(.+)$")
  if id then Current = { id = id, game = GAMESRC[id] and id or nil, style = {} }; if Current.game then Host.Open(Current) end end
  return 0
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
-- ---- friends: joined once more, both say keep, and from then on one can ask the other
Host.Do("friends"); Host.Do("name"); DoStep("go:four")
check("a typed name is cut to letters, digits and spaces", Host.Me().name == "Steve b" and Host.Me().avatar >= 1)
local BD = friend("a=hello").dev                         -- my friend's tablet has a secret of its own
B = friend("a=go&game=four&name=Sue&avatar=4&dev=" .. BD).me
Host.Do("join")
ticks(14)
check("joined, and told who it is: a name and a picture", Host.far.stage == "playing" and Host.far.them.name == "Sue" and Host.far.them.avatar == 4 and Notice:find("Sue") ~= nil)
check("my tablet has its own secret now", #Host.Me().dev == 32)
friend("a=who&me=" .. B)
Host.Do("keep")
ticks(20)
check("one saying keep does not make a friend", #Host.Friends() == 0 and Host.far.kept == true)
friend("a=keep&me=" .. B)
ticks(20)
local fr = Host.Friends()[1]
check("both saying keep does", fr ~= nil and fr.name == "Sue" and fr.avatar == 4 and #fr.fid == 24 and Host.far.fid == fr.fid)
Host.Do("leave")
-- my friend asks me, while I am looking at the list of games
DoStep("go:games")
check("on the games, a friend's asking is listened for", Host.Listening() == true and Host.busy() == true)
local B2 = friend("a=ask&game=four&name=Sue&avatar=4&dev=" .. BD .. "&fid=" .. fr.fid).me
ticks(2)
check("the asking arrives, by my name for them", Host.invite ~= nil and Host.invite.game == "four" and Notice:find("Sue asks") ~= nil)
check("a press is yes", Host.Quick() == true)
ticks(6)
check("and I am in the game, joined, second to move", Current.id == "four" and Host.far and Host.far.stage == "playing" and Host.far.seat == 2 and Host.far.fid == fr.fid)
check("my friend is joined too", friend("a=who&me=" .. B2).state == "joined")
Host.Do("leave")
-- I ask my friend
Host.Do("ask:" .. fr.fid)
check("asking a friend waits for them", Host.far.stage == "waiting" and Host.far.asking == fr.fid)
local asked = friend("a=asked&dev=" .. BD).asks
check("my friend sees it", asked and asked[1] and asked[1].fid == fr.fid and asked[1].game == "four")
local B3 = friend("a=accept&name=Sue&avatar=4&dev=" .. BD .. "&ask=" .. asked[1].ask).me
ticks(10)
check("and their yes joins us, me first", Host.far.stage == "playing" and Host.far.seat == 1 and Host.mine == true)
Host.Do("leave")
-- forgetting ends it for both
Host.Do("forget:" .. fr.fid); DoStep("go:four")
check("forgotten here", #Host.Friends() == 0)
check("and there: they can no longer ask", friend("a=ask&game=four&dev=" .. BD .. "&fid=" .. fr.fid).ok == false)
-- and pressing alone joins nobody (not waited out here: the server gives up after twenty-five seconds)
Host.Do("mode")
check("and back to the tablet", Host.mode == "tablet" and Host.far == nil and Host.mine == true)
print(ok .. " passed, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
