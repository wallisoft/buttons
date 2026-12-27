local S = dofile(arg[1] .. "/games/snap.lua")
math.randomseed(7)
local ok, bad = 0, 0
local function check(name, cond) if cond then ok = ok + 1 else bad = bad + 1 print("FAIL " .. name) end end
local s = S.start({ level = S.levels[3] })              -- (Medium: a card every 1.7 seconds)
check("thirty cards, none down", #s.deck == 30 and #S.moves(s) == 0 and S.press(s) == nil)
local turned, said = 0, {}
local function run(ms) local n = 0 while n < ms do local t, w = S.tick(s, 100) if t then s = t if w then said[#said + 1] = w end end n = n + 100 end end
run(1700); check("a card after 1.7 seconds", s.b[2] ~= 0 and s.b[1] == 0 and s.pile == 1 and #S.moves(s) == 2)
run(1700); check("then another beside it", s.b[1] ~= 0 and s.pile == 2)
-- a wrong snap gives the pile away; a right one takes it
s.b = { 1, 2 }; s.pile = 4
local t = S.play(s, { to = 1 }); check("wrong snap: the tablet takes the pile", t.score[2] == 4 and t.pile == 0 and t.b[2] == 0)
s.b = { 3, 3 }; s.pile = 5; s.t = 0; s.react = 1200
t = S.play(s, { to = 2 }); check("right snap: yours", t.score[1] == 5 and S.say(s, {}, t):find("Snap") ~= nil)
local u, w = S.tick(s, 100); check("the tablet has not seen it yet", u == nil)
s.t = 1150; u, w = S.tick(s, 100); check("then it has", u and u.score[2] == 5 and w:find("tablet") ~= nil)
-- a whole game, nobody snapping but the tablet: it ends, and every card is accounted for or left on the table
s = S.start({ level = S.levels[5] }); local guard = 0
while not S.over(s) and guard < 2000 do run(100) guard = guard + 1 end
local o = S.over(s)
check("a game ends", o ~= nil and s.score[1] == 0 and s.score[1] + s.score[2] + s.pile == 30)
print(ok .. " passed, " .. bad .. " failed")
