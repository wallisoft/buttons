-- Lan: what every driver of a device needs. A driver is Lua, fetched from the repo like the boards are, so a new
-- kind of device is a file here and not a new build of the app. The app gives it three things and no more:
--   Vml("LanRequest", ...)   one web request to a device on the local network (bytes as hex)
--   Vml("LanScan", ...)      what on the network has a port open
--   Vml("Crypt", ...)        hashes, AES and random bytes (hex)
-- and this wraps them so that a driver can say what to do next as a function.
Lan = {}
local waiting, asked = {}, 0

local function later(done)
  asked = asked + 1
  waiting[tostring(asked)] = done
  return tostring(asked)
end

-- (The app runs this, by name, with each answer: the tag says whose it is.)
function LanBack(tag, a, b, c, d)
  local done = waiting[tostring(tag)]
  waiting[tostring(tag)] = nil
  if done then done(a or "", b or "", c or "", d or "") end
end

function Lan.hex(text) return (tostring(text):gsub(".", function(ch) return string.format("%02x", ch:byte()) end)) end
function Lan.text(hex) return (tostring(hex):gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end)) end
function Lan.hash(how, hex) return Vml("Crypt", how, hex) end
function Lan.works() return Vml("Crypt", "random", "1") ~= "" end   -- (an older app hasn't these: it has its own way)

-- done(status, body as hex, the answer's headers as lines, what went wrong or "")
function Lan.request(method, url, headers, body, done)
  Vml("LanRequest", method, url, headers or "", body or "", "LanBack", later(done))
end

-- done(a list of { host = "192.168.1.60", port = 80 }, what went wrong or "")
function Lan.scan(ports, done)
  Vml("LanScan", ports, "LanBack", later(function(found, problem)
    local list = found ~= "" and json.decode(found) or nil
    done(type(list) == "table" and list or {}, problem)
  end))
end

-- done(a list of { host = "192.168.1.60", name = "Living Room TV", maker = "...", model = "...", server = "..." },
-- what went wrong or ""): what on the network says what it is, in its own words (TVs, speakers, routers, printers)
function Lan.discover(done)
  Vml("LanDiscover", "LanBack", later(function(found, problem)
    local list = found ~= "" and json.decode(found) or nil
    done(type(list) == "table" and list or {}, problem)
  end))
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
function Lan.unbase64(text)
  local bits, out = "", {}
  for ch in tostring(text):gsub("[^%w%+/]", ""):gmatch(".") do
    local n = B64:find(ch, 1, true) - 1
    for i = 5, 0, -1 do bits = bits .. ((n >> i) & 1) end
  end
  for byte in bits:gmatch("%d%d%d%d%d%d%d%d") do out[#out + 1] = string.char(tonumber(byte, 2)) end
  return table.concat(out)
end
