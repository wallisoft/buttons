-- TP-Link Tapo plugs and bulbs (P100, P110, L510, L530...), over the home Wi-Fi. The owner must have switched on
-- Third-Party Compatibility in the Tapo app. The account (its email and password) is checked by the device itself:
-- it never leaves the network. TP-Link doesn't support this way in, and a firmware update can close it.
local T = { name = "tapo", about = "TP-Link Tapo plugs and bulbs" }
local sessions = {}                                    -- host -> what a handshake agreed

local function sha256(hex) return Lan.hash("sha256", hex) end
local function clamp(n, low, high) return math.max(low, math.min(high, math.floor(tonumber(n) or low))) end
local function post(host, path, body, cookie, done)
  Lan.request("POST", "http://" .. host .. path, "Content-Type: application/octet-stream" .. (cookie and ("\nCookie: " .. cookie) or ""), body, done)
end

-- The handshake: both ends show they know the account, and agree a key. done(session) or done(nil, why not):
-- "not yours" if the device doesn't know that account.
local function handshake(host, account, done)
  local mine = Lan.hash("random", "16")
  post(host, "/app/handshake1", mine, nil, function(status, body, headers, problem)
    if problem ~= "" then return done(nil, problem) end
    if status ~= "200" or #body ~= 96 then return done(nil, "That isn't a Tapo device.") end
    local theirs, shown = body:sub(1, 32), body:sub(33)
    local cookie = ("\n" .. headers):match("\nset%-cookie: ([^;\n]+)")
    local user, pass = Lan.hex(account.user), Lan.hex(account.pass)
    -- how the account is hashed: the way newer devices do, then the way older ones did
    local newer = sha256(Lan.hash("sha1", user) .. Lan.hash("sha1", pass))
    local older = Lan.hash("md5", Lan.hash("md5", user) .. Lan.hash("md5", pass))
    local known, proof
    if sha256(mine .. theirs .. newer) == shown then known, proof = newer, sha256(theirs .. mine .. newer)
    elseif sha256(mine .. older) == shown then known, proof = older, sha256(theirs .. older)
    else return done(nil, "not yours") end
    post(host, "/app/handshake2", proof, cookie, function(status2, _, _, problem2)
      if problem2 ~= "" then return done(nil, problem2) end
      if status2 ~= "200" then return done(nil, "The device said " .. status2 .. ".") end
      local iv = sha256(Lan.hex("iv") .. mine .. theirs .. known)
      local seq = tonumber(iv:sub(57, 64), 16)
      if seq > 0x7fffffff then seq = seq - 0x100000000 end
      done({ cookie = cookie, seq = seq, iv = iv:sub(1, 24),
             key = sha256(Lan.hex("lsk") .. mine .. theirs .. known):sub(1, 32),
             sig = sha256(Lan.hex("ldk") .. mine .. theirs .. known):sub(1, 56) })
    end)
  end)
end

-- One request, encrypted, and its answer: done(the result) or done(nil, why not, whether a new handshake might help).
local function ask(host, s, text, done)
  s.seq = s.seq + 1
  if s.seq > 0x7fffffff then s.seq = s.seq - 0x100000000 end
  local seq = string.format("%08x", s.seq & 0xffffffff)
  local iv = s.iv .. seq
  local secret = Vml("Crypt", "aes-cbc-encrypt", s.key, iv, Lan.hex(text))
  post(host, "/app/request?seq=" .. math.tointeger(s.seq), sha256(s.sig .. seq .. secret) .. secret, s.cookie, function(status, body, _, problem)
    if problem ~= "" then return done(nil, problem, true) end
    if status ~= "200" or #body <= 64 then return done(nil, "The device's answer couldn't be read.", true) end
    local got = json.decode(Lan.text(Vml("Crypt", "aes-cbc-decrypt", s.key, iv, body:sub(65))))
    if type(got) ~= "table" then return done(nil, "The device's answer couldn't be read.", true) end
    if (tonumber(got.error_code) or 0) ~= 0 then return done(nil, "The device refused (" .. tostring(got.error_code) .. ").") end
    done(type(got.result) == "table" and got.result or {})
  end)
end

-- (once more with a new handshake: a session only lasts so long)
local function request(host, account, text, done, again)
  local function go(s)
    ask(host, s, text, function(got, problem, lost)
      if lost and not again then
        sessions[host] = nil
        return request(host, account, text, done, true)
      end
      done(got, problem or "")
    end)
  end
  if sessions[host] then return go(sessions[host]) end
  handshake(host, account, function(s, problem)
    if not s then return done(nil, problem) end
    sessions[host] = s
    go(s)
  end)
end

-- Ask the device at host. what: "on", "off", "toggle", "state"; and for a bulb (each of these turns it on)
-- "bright:60" (1 to 100), "up", "down" (a fifth brighter or dimmer), "colour:240:100" (hue 0 to 359, then how
-- strong, 0 to 100), "white:2700" (2500 warm to 6500 cool). done("on" or "off") or done(nil, why not).
function T.ask(host, what, account, done)
  local function info(next)
    request(host, account, '{"method":"get_device_info"}', function(d, problem)
      if not d then return done(nil, problem) end
      next(d)
    end)
  end
  local function set(on, more)
    request(host, account, '{"method":"set_device_info","params":{"device_on":' .. tostring(on) .. (more or "") .. '}}', function(got, problem)
      if not got then return done(nil, problem) end
      done(on and "on" or "off", "")
    end)
  end
  local word, a, b = what:match("^(%a+):?(%d*):?(%d*)$")
  if what == "state" then info(function(d) done(d.device_on and "on" or "off", "") end)
  elseif what == "toggle" then info(function(d) set(not d.device_on) end)
  elseif what == "on" or what == "off" then set(what == "on")
  elseif what == "up" or what == "down" then
    info(function(d)
      if d.brightness == nil then return done(nil, "That one can't be dimmed.") end
      local now = tonumber(d.brightness) or 100
      if d.device_on then now = now + (what == "up" and 20 or -20) end   -- (one that is off comes on as bright as it was)
      set(true, ',"brightness":' .. clamp(now, 5, 100))
    end)
  elseif word == "bright" and a ~= "" then set(true, ',"brightness":' .. clamp(a, 1, 100))
  elseif word == "colour" and a ~= "" and b ~= "" then set(true, ',"hue":' .. clamp(a, 0, 359) .. ',"saturation":' .. clamp(b, 0, 100) .. ',"color_temp":0')
  elseif word == "white" and a ~= "" then set(true, ',"color_temp":' .. clamp(a, 2500, 6500))
  else done(nil, "A plug or a bulb can't do that: " .. what) end
end

-- The owner's Tapo devices on this network: done(a list of { host, name, model, on }, what went wrong or "").
function T.find(account, done)
  Lan.scan("80", function(found, problem)
    if problem ~= "" then return done({}, problem) end
    local list, left, others = {}, #found, 0
    if left == 0 then return done(list, "") end
    for _, one in ipairs(found) do
      request(one.host, account, '{"method":"get_device_info"}', function(d, why)
        if d then
          list[#list + 1] = { host = one.host, name = Lan.unbase64(d.nickname or ""), model = tostring(d.model or ""), on = d.device_on == true }
        elseif why == "not yours" then
          others = others + 1
        end
        left = left - 1
        if left == 0 then
          table.sort(list, function(x, y) return x.host < y.host end)
          done(list, (#list == 0 and others > 0) and "A Tapo device answered, but not to this email and password." or "")
        end
      end)
    end
  end)
end

return T
