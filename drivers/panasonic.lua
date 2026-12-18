-- Panasonic Viera televisions, over the home network: the way Panasonic's own "TV Remote" phone app talks to them.
-- The set listens on port 55000 and takes one key at a time, by name. On the TV, Menu > Network > TV Remote App
-- Settings: "TV Remote" must be On (and "Powered On by Apps" On, if it is to be woken from standby).
-- Sets from about 2018 want a PIN typed once and encrypt what they are sent: this finds those and says so, but
-- can't drive them yet. Written from how the sets are known to behave; see recipes/panasonic.json for what it has met.
local P = { name = "panasonic", about = "Panasonic Viera TVs" }
local URN = "urn:panasonic-com:service:p00NetworkControl:1"

-- What Buttons calls a key, and the set's name for it (sent as NRC_<name>-ONOFF). Power is one key: it turns the
-- set on if it is off and off if it is on, and the set doesn't say which it is.
local KEYS = {
  power = "POWER", on = "POWER", off = "POWER", toggle = "POWER",
  mute = "MUTE", volume_up = "VOLUP", volume_down = "VOLDOWN", channel_up = "CH_UP", channel_down = "CH_DOWN",
  up = "UP", down = "DOWN", left = "LEFT", right = "RIGHT", ok = "ENTER", back = "RETURN", exit = "CANCEL",
  home = "HOME", menu = "MENU", guide = "EPG", info = "INFO", tv = "TV", input = "CHG_INPUT", apps = "APPS",
  text = "TEXT", subtitles = "STTL", play = "PLAY", pause = "PAUSE", stop = "STOP",
  red = "RED", green = "GREEN", yellow = "YELLOW", blue = "BLUE",
}

local function at(host) return tostring(host):find(":", 1, true) and tostring(host) or (tostring(host) .. ":55000") end
local function inside(xml, tag) return (xml:match("<" .. tag .. "[^>]*>%s*(.-)%s*</" .. tag .. ">") or "") end

-- One key. done("sent") or done(nil, why not).
local function send(host, name, done)
  local body = '<?xml version="1.0" encoding="utf-8"?>'
    .. '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
    .. '<s:Body><u:X_SendKey xmlns:u="' .. URN .. '"><X_KeyEvent>NRC_' .. name .. '-ONOFF</X_KeyEvent></u:X_SendKey></s:Body></s:Envelope>'
  local headers = 'Content-Type: text/xml; charset="utf-8"\nSOAPACTION: "' .. URN .. '#X_SendKey"'
  Lan.request("POST", "http://" .. at(host) .. "/nrc/control_0", headers, Lan.hex(body), function(status, _, _, problem)
    if problem ~= "" then return done(nil, "The TV couldn't be reached. Is it on?") end
    if status == "200" then return done("sent", "") end
    done(nil, "The TV wouldn't take that (it answered " .. status .. "). Is TV Remote on in its Network settings? A newer Panasonic wants a PIN, which Buttons can't do yet.")
  end)
end

-- What the set says it is. done({ host, name, model, pin }) or done(nil, why not). pin: it wants the PIN pairing.
function P.about(host, done)
  Lan.request("GET", "http://" .. at(host) .. "/nrc/ddd.xml", "", "", function(status, body, _, problem)
    if problem ~= "" or status ~= "200" then return done(nil, problem ~= "" and problem or "That isn't a Panasonic TV.") end
    local xml = Lan.text(body)
    if not (xml:find("p00NetworkControl", 1, true) or inside(xml, "manufacturer"):lower():find("panasonic", 1, true)) then
      return done(nil, "That isn't a Panasonic TV.")
    end
    local tv = { host = tostring(host), name = inside(xml, "friendlyName"), model = inside(xml, "modelNumber"), pin = false }
    if tv.model == "" then tv.model = inside(xml, "modelName") end
    Lan.request("GET", "http://" .. at(host) .. "/nrc/sdd_0.xml", "", "", function(s, b)
      tv.pin = s == "200" and Lan.text(b):find("X_GetEncryptSessionId", 1, true) ~= nil
      done(tv, "")
    end)
  end)
end

-- Ask the set for something: a key by Buttons' name for it (volume_up, mute, ok...), digits:105 (a channel number,
-- a digit at a time, in order), or about (what it is). done(answer) or done(nil, why not). (account: not used.)
function P.ask(host, what, account, done)
  what = tostring(what)
  if what == "about" then
    return P.about(host, function(tv, problem)
      if not tv then return done(nil, problem) end
      done((tv.model ~= "" and tv.model or tv.name) .. (tv.pin and " (wants a PIN)" or ""), "")
    end)
  end
  local digits = what:match("^digits:(%d+)$")
  if digits then
    local i = 0
    local function nextDigit(_, problem)
      if problem and problem ~= "" then return done(nil, problem) end
      i = i + 1
      if i > #digits then return done("sent", "") end
      send(host, "D" .. digits:sub(i, i), nextDigit)
    end
    return nextDigit()
  end
  if not KEYS[what] then return done(nil, "A Panasonic TV can't do that: " .. what) end
  send(host, KEYS[what], done)
end

-- The Panasonic sets on this network: done(a list of { host, name, model, pin }, what went wrong or "").
function P.find(done, port)
  port = tostring(port or "55000")
  Lan.scan(port, function(found, problem)
    if problem ~= "" then return done({}, problem) end
    local list, left = {}, #found
    if left == 0 then return done(list, "") end
    for _, one in ipairs(found) do
      P.about(port == "55000" and one.host or (one.host .. ":" .. port), function(tv)
        if tv then list[#list + 1] = tv end
        left = left - 1
        if left == 0 then
          table.sort(list, function(x, y) return x.host < y.host end)
          done(list, "")
        end
      end)
    end
  end)
end

return P
