-- Forever Marketplace - safe helpers and the internal message bus.
-- Forever runs the Mainline client with "secret values": some values handed to addons cannot be compared or
-- used in string operations. Every value that comes from the game passes clean()/str()/num() first, and
-- every game call goes through try().
local _, ns = ...

local U = {}
ns.U = U

local function pass(ok, ...)
  if ok then return ... end
  return nil
end

-- Calls fn(...) protected; returns its results, or nil when it failed or does not exist.
function U.try(fn, ...)
  if type(fn) ~= "function" then return nil end
  return pass(pcall(fn, ...))
end

-- Returns v unless it is a secret value (or the check itself fails).
function U.clean(v)
  if type(v) == "nil" then return nil end      -- type() is safe on a secret value; == may not be
  local check = rawget(_G, "issecretvalue")
  if check then
    local ok, secret = pcall(check, v)
    if not ok or secret then return nil end
  end
  return v
end

function U.isSecret(v)
  local check = rawget(_G, "issecretvalue")
  if not check or type(v) == "nil" then return false end
  local ok, secret = pcall(check, v)
  return (not ok) or secret == true
end

function U.str(v)
  v = U.clean(v)
  if type(v) == "string" and v ~= "" then return v end
  return nil
end

function U.num(v)
  v = U.clean(v)
  if type(v) == "number" and v == v and v > -math.huge and v < math.huge then return v end
  return nil
end

-- Seconds since the epoch. The server's clock when the game offers it, so two players agree on "now".
function U.now()
  local t = U.num(U.try(rawget(_G, "GetServerTime")))
  if t and t > 0 then return t end
  local os_time = rawget(_G, "time")
  return U.num(U.try(os_time)) or 0
end

function U.copy(t)
  local out = {}
  for k, v in pairs(t) do
    if type(v) == "table" then out[k] = U.copy(v) else out[k] = v end
  end
  return out
end

-- ---------------------------------------------------------------------------------------------------
-- Message bus: modules talk to each other through named messages, never through each other's frames.
-- ---------------------------------------------------------------------------------------------------
local Bus = { handlers = {} }
ns.Bus = Bus

function Bus.on(message, fn)
  local list = Bus.handlers[message]
  if not list then list = {}; Bus.handlers[message] = list end
  list[#list + 1] = fn
end

function Bus.fire(message, ...)
  local list = Bus.handlers[message]
  if not list then return end
  for i = 1, #list do
    local ok, err = pcall(list[i], ...)
    if not ok then ns.Log.error(message, err) end
  end
end

-- ---------------------------------------------------------------------------------------------------
-- Error log: errors are counted and the last few kept (file paths removed), shown by /fm status.
-- ---------------------------------------------------------------------------------------------------
local Log = { count = 0, last = {} }
ns.Log = Log

function Log.error(where, err)
  Log.count = Log.count + 1
  local text = tostring(where) .. ": " .. tostring(err):gsub("^.-[/\\]ForeverMarketplace[/\\]", "")
  if #text > 240 then text = text:sub(1, 240) end
  Log.last[#Log.last + 1] = text
  if #Log.last > 5 then table.remove(Log.last, 1) end
end

-- Runs fn protected and logs a failure under `where`.
function U.guard(where, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then Log.error(where, err) end
  return ok
end

function ns.Print(text)
  local line = "|cffe6b422Forever Marketplace|r: " .. tostring(text)
  local frame = rawget(_G, "DEFAULT_CHAT_FRAME")
  if frame and frame.AddMessage and pcall(frame.AddMessage, frame, line) then return end
  local p = rawget(_G, "print")
  if p then pcall(p, line) end
end
