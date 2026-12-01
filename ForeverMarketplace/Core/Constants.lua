-- Forever Marketplace - constants shared by every module.
-- No WoW API calls in this file: it is loaded by the offline test harness too.
local ADDON, ns = ...

ns.ADDON = ADDON or "ForeverMarketplace"
ns.VERSION = "0.5.12"
ns.SCHEMA_VERSION = 1

local C = {}
ns.C = C

-- Listing types (data model: listing_type)
C.TYPE = {
  SELL = "SELL",
  BUY = "BUY",
  TRADE = "TRADE",
  SERVICE_OFFER = "SERVICE_OFFER",
  SERVICE_REQUEST = "SERVICE_REQUEST",
}

-- Price types (data model: price_type)
C.PRICE = {
  UNIT = "UNIT",          -- per item
  STACK = "STACK",        -- per stack
  TOTAL = "TOTAL",        -- for everything in the listing
  FEE = "FEE",            -- service fee
  UNSPECIFIED = "UNSPECIFIED", -- a price was given without saying per what
}

-- Who brings the materials for a crafting service
C.MATS = {
  CUSTOMER = "CUSTOMER",  -- the customer provides the materials
  CRAFTER = "CRAFTER",    -- the crafter provides the materials
  UNKNOWN = "UNKNOWN",
}

-- Listing status (lifecycle)
C.STATUS = {
  PENDING = "PENDING_CONFIRMATION",
  ACTIVE = "ACTIVE",
  RESERVED = "RESERVED",
  PAUSED = "PAUSED",
  SOLD = "SOLD",
  CANCELLED = "CANCELLED",
  EXPIRED = "EXPIRED",
  DELETED = "DELETED",
}

-- Where a listing came from (data model: origin)
C.ORIGIN = {
  CHAT = "CHAT",          -- detected in a public chat channel
  MANUAL = "MANUAL",      -- created by the player in the addon
  SYNC = "SYNC",          -- announced by its owner's addon
}

-- How sure we are about who posted it (data model: seller_identity_status)
C.IDENTITY = {
  GUID = "GUID",          -- the chat event carried a player GUID
  NAME = "NAME",          -- only the character name is known
}

-- Where a listing stands with regard to sharing (data model: sync_status)
C.SYNC = {
  LOCAL = "LOCAL",        -- only on this computer
  SHARED = "SHARED",      -- an own listing that is announced to others
  RECEIVED = "RECEIVED",  -- announced by its owner's addon
}

C.COPPER_PER_SILVER = 100
C.COPPER_PER_GOLD = 10000

-- Hard limits for untrusted input
C.MAX_RAW_LEN = 4000          -- bytes of a raw chat line (with hyperlinks) we look at
C.MAX_MESSAGE_LEN = 300       -- characters of the visible text we look at
C.MAX_NAME_LEN = 80           -- item or service name
C.MAX_LISTINGS_PER_MESSAGE = 8
C.MAX_PRICE_COPPER = 999999 * 10000 -- above the gold cap is never a real price
C.MAX_QUANTITY = 100000

-- Default lifetimes in seconds (all configurable in Settings)
C.TTL = {
  item = 60 * 60,      -- automatically detected buy/sell/trade listing
  service = 60 * 60,   -- automatically detected crafting service
  portal = 15 * 60,
  summon = 15 * 60,
  confirmed = 24 * 60 * 60,            -- a listing its owner confirmed or wrote by hand
  confirmedService = 7 * 24 * 60 * 60, -- a crafting service its owner confirmed
}

C.MAX_LISTINGS = 2000         -- listings kept in memory and on disk
C.UNSURE_BELOW = 0.45         -- listings below this confidence are hidden unless the player asks for them
C.NETLOG_MAX = 300            -- latest messages between addons kept for checking that they arrive
C.CORPUS_MAX = 6000           -- developer tool: raw public trade lines kept for the test corpus
C.REVIEW_MAX = 500            -- developer tool: lines the parser could not read in full
C.PURGE_AFTER = 24 * 60 * 60  -- expired listings are dropped after this long
C.OWN_KEEP = 7 * 24 * 60 * 60 -- the player's own ended listings stay this long (the archive)
C.TOMBSTONE_KEEP = 7 * 24 * 60 * 60
C.TOMBSTONE_MAX = 500
C.MAX_SHARED_PER_PLAYER = 40   -- open listings one other player can have here through sharing
C.MAX_DESCRIPTION_LEN = 120
