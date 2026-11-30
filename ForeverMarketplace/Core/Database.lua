-- Forever Marketplace - saved variables.
-- ForeverMarketplaceDB holds settings and the listings collected from chat. Nothing else is stored: no
-- whispers, no party/guild chat, no chat lines that were not read as a listing.
-- Two parts hold no names at all: "prices" (asking prices per item) and "activity" (what kind of listing
-- was read, of what, for how much).
local _, ns = ...
local C = ns.C

local DB = {}
ns.DB = DB

local DEFAULT_CONFIG = {
  channels = { trade = true, market = true, general = true, lfg = true, say = false, yell = false },
  defaultsVersion = 3,
  share = false,           -- announce own listings to guild and group (addon-to-addon)
  relay = true,            -- pass trade chat on to other addons, and take what they pass on
  notifyToast = true,
  notifySound = true,
  notifyFavorites = true,
  ttlItem = C.TTL.item,
  ttlFast = C.TTL.portal,
  showUnsure = false,
  dev = false,
  collect = false,
  showOwn = true,
  language = "auto",       -- the language of the addon's own texts: "auto" (the game's), or one chosen in Settings
  minimap = { show = true, angle = 215 },
  window = { width = 980, height = 600 },
  ui = { tab = "browse", sort = "newest" },
}
DB.DEFAULT_CONFIG = DEFAULT_CONFIG

local function fill(target, defaults)
  for k, v in pairs(defaults) do
    if type(v) == "table" then
      if type(target[k]) ~= "table" then target[k] = {} end
      fill(target[k], v)
    elseif type(target[k]) ~= type(v) then
      target[k] = v
    end
  end
end

-- Called once the saved variables are loaded. Repairs anything that is not the shape we expect: the file
-- on disk can have been edited or written by an older version.
function DB.init()
  local db = rawget(_G, "ForeverMarketplaceDB")
  if type(db) ~= "table" then db = {} end
  if type(db.schema_version) ~= "number" or db.schema_version > ns.SCHEMA_VERSION then
    -- unknown or newer layout: keep the settings we understand, drop the data we do not
    db = { config = type(db.config) == "table" and db.config or {} }
  end
  db.schema_version = ns.SCHEMA_VERSION
  if type(db.config) ~= "table" then db.config = {} end
  -- read before the defaults are filled in: a file from an older version has no number here
  local savedDefaults = type(db.config.defaultsVersion) == "number" and db.config.defaultsVersion or 1
  local fresh = next(db.config) == nil
  fill(db.config, DEFAULT_CONFIG)
  -- Settings saved by an older version: players trade in General too (seen in every large city), so it is
  -- read from now on. Done once; turning it off afterwards in Settings is respected.
  if not fresh and savedDefaults < 2 then db.config.channels.general = true end
  -- The Groups tab reads who is looking for a group, and most of that is said in Looking For Group.
  if not fresh and savedDefaults < 3 then db.config.channels.lfg = true end
  db.config.defaultsVersion = 3
  for _, name in ipairs({ "listings", "tombstones", "watches", "players", "trades", "prices", "recipes", "activity" }) do
    if type(db[name]) ~= "table" then db[name] = {} end
  end
  if type(db.seq) ~= "number" then db.seq = 0 end
  _G.ForeverMarketplaceDB = db
  DB.db = db
  return db
end

function DB.config()
  return DB.db and DB.db.config or DEFAULT_CONFIG
end

-- Next number for a locally created listing id.
function DB.nextSeq()
  local db = DB.db
  db.seq = (db.seq or 0) + 1
  if db.seq > 2000000000 then db.seq = 1 end
  return db.seq
end
