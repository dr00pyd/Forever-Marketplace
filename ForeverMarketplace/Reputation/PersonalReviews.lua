-- Forever Marketplace - the player's own notes about other players: 1-5 stars, a note, a favourite mark.
-- Personal and local. Nothing here is shared with anyone, and nothing is presented as a community rating.
-- No WoW API.
local _, ns = ...
local M = ns.ListingModel

local R = {}
ns.Reviews = R

R.MAX = 500
local players = {}        -- name key -> { name, stars, note, favorite, updated }

function R.attach(backing)
  players = backing
  for key, p in pairs(players) do
    if type(p) ~= "table" or type(p.name) ~= "string" then players[key] = nil end
  end
end

function R.get(name)
  return players[M.nameKey(name)]
end

local function entry(name, now)
  local key = M.nameKey(name)
  local p = players[key]
  if not p then
    local n = 0
    for _ in pairs(players) do n = n + 1 end
    if n >= R.MAX then
      -- make room: the oldest entry that is neither rated nor a favourite, else the oldest of all
      local oldestKey, oldest
      for k, e in pairs(players) do
        local weight = (e.updated or 0) + ((e.stars or e.favorite or e.ignored) and 1e12 or 0)
        if not oldest or weight < oldest then oldestKey, oldest = k, weight end
      end
      if oldestKey then players[oldestKey] = nil end
    end
    p = { name = name }
    players[key] = p
  end
  p.updated = now
  return p
end

local function forgetIfEmpty(name)
  local key = M.nameKey(name)
  local p = players[key]
  if p and not p.stars and not p.note and not p.favorite and not p.trades and not p.ignored then
    players[key] = nil
  end
end

-- stars: 1..5, or nil to remove the rating
function R.setStars(name, stars, now)
  if stars ~= nil and (type(stars) ~= "number" or stars < 1 or stars > 5) then return false end
  entry(name, now).stars = stars and math.floor(stars) or nil
  forgetIfEmpty(name)
  return true
end

function R.setNote(name, note, now)
  if type(note) == "string" then
    note = note:gsub("[%c|]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if note == "" then note = nil else note = ns.Normalizer.cut(note, 200) end
  else
    note = nil
  end
  entry(name, now).note = note
  forgetIfEmpty(name)
end

function R.toggleFavorite(name, now)
  local p = entry(name, now)
  p.favorite = (not p.favorite) or nil
  local result = p.favorite == true
  forgetIfEmpty(name)
  return result
end

-- Hides a player's listings from the lists and from watch notices. Only on this computer.
function R.setIgnored(name, ignored, now)
  entry(name, now).ignored = ignored and true or nil
  forgetIfEmpty(name)
end

function R.isIgnored(name)
  local p = players[M.nameKey(name)]
  return p ~= nil and p.ignored == true
end

function R.isFavorite(name)
  local p = players[M.nameKey(name)]
  return p ~= nil and p.favorite == true
end

function R.countTrade(name, now)
  local p = entry(name, now)
  p.trades = (p.trades or 0) + 1
end

-- Everyone the player has rated, noted, marked or traded with; favourites first, then the latest.
function R.list()
  local out = {}
  for _, p in pairs(players) do out[#out + 1] = p end
  table.sort(out, function(a, b)
    if (a.favorite or false) ~= (b.favorite or false) then return a.favorite or false end
    return (a.updated or 0) > (b.updated or 0)
  end)
  return out
end

-- "****-" for 4 stars, drawn with the game's own star texture.
function R.starText(stars)
  if not stars then return "" end
  local on = "|TInterface\\Common\\ReputationStar:12:12:0:0:32:32:0:16:0:16|t"
  local off = "|TInterface\\Common\\ReputationStar:12:12:0:0:32:32:16:32:0:16|t"
  return string.rep(on, stars) .. string.rep(off, 5 - stars)
end
