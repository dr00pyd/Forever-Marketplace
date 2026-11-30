-- Forever Marketplace - the searches for a group heard in chat. Kept in memory only: such a line is news
-- for a quarter of an hour and is not written to the saved variables.
-- One row per player: what they said last is what they are looking for.
local _, ns = ...
local N = ns.Normalizer
local Parser = ns.GroupParser

local Store = {}
ns.GroupStore = Store

Store.TTL = 15 * 60
Store.MAX = 300

local rows = {}        -- by the poster's name in lower case
local count = 0

local function key(name)
  return N.lower(name)
end

-- Reads a chat line; returns true when it was a search for a group (the list has changed).
--   msg = { text, sender, guid, channel, kind }
function Store.observe(msg, now, isOwn)
  local parsed = Parser.parse(msg.text)
  if not parsed then return false end
  local k = key(msg.sender)
  local old = rows[k]
  if not old then count = count + 1 end
  parsed.name = msg.sender
  parsed.guid = msg.guid
  parsed.channel = msg.channel
  parsed.own = isOwn and true or false
  parsed.last = now
  parsed.first = (old and old.shown == parsed.shown) and old.first or now
  parsed.times = (old and old.shown == parsed.shown) and (old.times + 1) or 1
  parsed.search = N.lower(parsed.shown .. " " .. (parsed.title or "") .. " " .. msg.sender)
  rows[k] = parsed
  if count > Store.MAX then Store.sweep(now, true) end
  return true
end

-- Drops what has run out; with `oldestToo`, also the oldest row when the list is full.
-- Returns true when something was removed.
function Store.sweep(now, oldestToo)
  local removed = false
  local oldestKey, oldest
  for k, row in pairs(rows) do
    if now - row.last >= Store.TTL then
      rows[k] = nil
      count = count - 1
      removed = true
    elseif not oldest or row.last < oldest then
      oldestKey, oldest = k, row.last
    end
  end
  if oldestToo and count > Store.MAX and oldestKey then
    rows[oldestKey] = nil
    count = count - 1
    removed = true
  end
  return removed
end

-- filter = { kind = "LFM" | "LFG", category = ..., role = "tank" | "healer" | "dps", text = lower case words }
function Store.query(filter, now)
  filter = filter or {}
  local out = {}
  local ignored = ns.Reviews and ns.Reviews.isIgnored
  for _, row in pairs(rows) do
    if now - row.last < Store.TTL
        and (not filter.kind or row.kind == filter.kind)
        and (not filter.category or row.category == filter.category)
        and (not filter.role or row.roles[filter.role])
        and (not filter.text or filter.text == "" or row.search:find(filter.text, 1, true))
        and not (ignored and ignored(row.name)) then
      out[#out + 1] = row
    end
  end
  table.sort(out, function(a, b)
    if a.last ~= b.last then return a.last > b.last end
    return a.name < b.name
  end)
  return out
end

function Store.count(now)
  local n = 0
  for _, row in pairs(rows) do
    if now - row.last < Store.TTL then n = n + 1 end
  end
  return n
end

function Store.clear()
  rows, count = {}, 0
end
