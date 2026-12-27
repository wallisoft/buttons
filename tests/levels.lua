-- Every game has its steps from Very easy to Very hard (or, where how hard is how big, its sizes named so), and the
-- ones that set the game out differently do so.   lua tests/levels.lua .
local ok, bad = 0, 0
local function check(name, cond) if cond then ok = ok + 1 else bad = bad + 1 print("FAIL " .. name) end end
math.randomseed(11)
local all = { "snap", "pairs", "noughts", "four", "slide", "battleships", "reversi", "draughts", "solitaire", "chess" }
for _, id in ipairs(all) do
  local G = dofile(arg[1] .. "/games/" .. id .. ".lua")
  if G.levels then
    check(id .. ": starts Very easy", G.levels[1].name == "Very easy")
    check(id .. ": five or six steps", #G.levels >= 5 and #G.levels <= 6 and (G.levels[5].name == "Very hard"))
    for _, lv in ipairs(G.levels) do
      local s = G.start({ level = lv })
      check(id .. " " .. lv.name .. ": a game that can be played", type(s) == "table" and (G.tick ~= nil or #G.moves(s) > 0))
    end
  else
    check(id .. ": sizes with names", G.sizes and G.sizenames and G.sizenames[G.sizes[1]] == "Very easy" and G.sizenames[G.sizes[#G.sizes]] == "Very hard")
    for _, n in ipairs(G.sizes or {}) do
      local s = G.start({ size = n })
      check(id .. " " .. n .. ": a game that can be played", #G.moves(s) > 0)
    end
  end
end
local S = dofile(arg[1] .. "/games/solitaire.lua")
local want = { 6, 9, 11, 16, 32 }
for k, lv in ipairs(S.levels) do
  local s, n = S.start({ level = lv }), 0
  for _, v in ipairs(s.b) do if v == 1 then n = n + 1 end end
  check("solitaire " .. lv.name .. ": " .. want[k] .. " pegs", n == want[k])
end
local B = dofile(arg[1] .. "/games/battleships.lua")
local sea = { 26, 19, 14, 7, 4 }
for k, lv in ipairs(B.levels) do
  local s, n = B.start({ level = lv }), 0
  for _, v in ipairs(s.b) do if v ~= 0 then n = n + 1 end end
  check("battleships " .. lv.name .. ": " .. sea[k] .. " squares of ship", n == sea[k])
end
print(ok .. " passed, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
