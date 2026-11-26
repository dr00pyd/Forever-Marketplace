-- Forever Marketplace - how long a listing lives, and which status changes are allowed.
-- A listing detected in chat is only a claim that was true when it was posted, so it expires on its own.
-- Posting it again renews it. A listing its owner has confirmed or created by hand lives longer.
-- Pure Lua, no WoW API (the clock is passed in).
local _, ns = ...
local C = ns.C
local M = ns.ListingModel
local S = C.STATUS

local Life = {}
ns.ListingLifecycle = Life

-- Lifetime in seconds for a listing, from the player's settings.
function Life.ttl(l, config)
  if M.isShortLived(l) then
    return (config and config.ttlFast) or C.TTL.portal
  end
  if l.owner_confirmed then
    return M.isService(l) and C.TTL.confirmedService or C.TTL.confirmed
  end
  return (config and config.ttlItem) or C.TTL.item
end

function Life.start(l, now, config)
  l.status = S.ACTIVE
  l.expires_at = now + Life.ttl(l, config)
end

-- A repost or an update from the poster makes the listing current again. A paused, reserved, sold or
-- cancelled listing keeps its status: only its owner changes that.
function Life.renew(l, now, config)
  if l.status == S.EXPIRED or l.status == S.ACTIVE or l.status == S.PENDING then
    l.status = S.ACTIVE
    l.expires_at = now + Life.ttl(l, config)
  elseif l.status == S.RESERVED then
    l.expires_at = now + Life.ttl(l, config)
  end
end

-- Shown to everyone: active or reserved, and not past its time.
function Life.isLive(l, now)
  return (l.status == S.ACTIVE or l.status == S.RESERVED) and (l.expires_at == nil or l.expires_at > now)
end

-- Can still be renewed by a repost, so it keeps its place in the index.
function Life.isOpen(l)
  return l.status == S.ACTIVE or l.status == S.EXPIRED or l.status == S.RESERVED or l.status == S.PAUSED
    or l.status == S.PENDING
end

-- Status changes an owner can make. from -> { to = true }
local ALLOWED = {
  [S.PENDING] = { [S.ACTIVE] = true, [S.CANCELLED] = true, [S.DELETED] = true },
  [S.ACTIVE] = { [S.RESERVED] = true, [S.PAUSED] = true, [S.SOLD] = true, [S.CANCELLED] = true, [S.DELETED] = true },
  [S.RESERVED] = { [S.ACTIVE] = true, [S.SOLD] = true, [S.CANCELLED] = true, [S.DELETED] = true, [S.PAUSED] = true },
  [S.PAUSED] = { [S.ACTIVE] = true, [S.CANCELLED] = true, [S.DELETED] = true, [S.SOLD] = true },
  [S.EXPIRED] = { [S.ACTIVE] = true, [S.SOLD] = true, [S.CANCELLED] = true, [S.DELETED] = true },
  [S.SOLD] = { [S.DELETED] = true, [S.ACTIVE] = true },
  [S.CANCELLED] = { [S.DELETED] = true, [S.ACTIVE] = true },
}

function Life.canChange(l, to)
  local from = ALLOWED[l.status]
  return from ~= nil and from[to] == true
end

-- Marks listings whose time has run out. Returns how many changed. Paused listings do not run out.
function Life.sweep(listings, now)
  local changed = 0
  for _, l in ipairs(listings) do
    if (l.status == S.ACTIVE or l.status == S.RESERVED) and l.expires_at and l.expires_at <= now then
      l.status = S.EXPIRED
      changed = changed + 1
    end
  end
  return changed
end

-- True when an ended listing is old enough to be forgotten. The owner's own listings are kept longer, so
-- there is an archive to look back at; paused and reserved ones are never forgotten.
function Life.isPurgeable(l, now)
  if l.status == S.DELETED then return true end
  if l.status == S.ACTIVE or l.status == S.RESERVED or l.status == S.PAUSED or l.status == S.PENDING then
    return false
  end
  local ended = math.max(l.expires_at or 0, l.updated_at or 0, l.last_seen_at or 0)
  local keep = l.is_own and C.OWN_KEEP or C.PURGE_AFTER
  if not l.is_own and l.expires_at then ended = l.expires_at end
  return now - ended >= keep
end

function Life.remaining(l, now)
  if not l.expires_at then return nil end
  return l.expires_at - now
end
