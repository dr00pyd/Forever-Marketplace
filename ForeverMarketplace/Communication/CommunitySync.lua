-- Forever Marketplace - addons talking to each other.
-- Reach is the player's guild, the current group, and the network channel (Network.lua): a hidden channel
-- that every player on the same side who runs the addon is in, whatever their guild.
--
-- Two things travel, each with its own setting:
--   * passing on (setting "relay"): public trade messages this addon read in chat go to the other addons,
--     so a player far from a city still sees the city's trade chat;
--   * sharing (setting "share"): the player's own listings that they created or confirmed.
-- What is never sent: whispers, guild, group or officer chat, or anything that was not a public trade
-- message.
--
-- How passing on stays free of circles and duplicates:
--   1. Nothing is passed on by itself twice. A line is passed on, unasked, only by an addon that heard it
--      in chat itself. A line that arrived from another addon is never passed on again on its own.
--      What an addon knows, however it came to know it, is told again only when a player asks "what is
--      listed?" (at login), and then under rules 2 to 4, no more than twenty lines, no more often than
--      every two minutes. So the listings stay in the network as long as any addon that has them is
--      logged in, and still there is nothing for a circle to be made of: nobody speaks unasked, and
--      whoever already has a line drops it.
--   2. One sender per line. Every addon that hears a line waits a random moment before passing it on,
--      and stays silent if another addon passed the same line on meanwhile (same key).
--   3. One repost per ten minutes. A line somebody repeats in chat every minute is passed on again only
--      when ten minutes have gone by, which is enough to keep its listing alive at the receivers.
--   4. The receiver decides. A line it heard itself, or already got, at about the same time or later, is
--      dropped before it reaches the listings, however many addons sent it and on however many paths.
local _, ns = ...
local C = ns.C
local U = ns.U
local DB = ns.DB
local Id = ns.Identity
local Store = ns.ListingStore
local Life = ns.ListingLifecycle
local M = ns.ListingModel
local Pr = ns.Protocol
local S = C.STATUS

local Sync = {}
ns.CommunitySync = Sync

-- Outgoing pace: well under the game's own limit (a burst of 10, then 1 per second, per prefix).
local BUCKET_MAX, REFILL_SECONDS = 4, 1.5
local QUEUE_MAX = 120
local SEEN_MAX = 600               -- message ids remembered, to drop repeats
local PEER_WINDOW = 15 * 60        -- a peer counts as present this long after it was last heard
local PER_SENDER_MAX, PER_SENDER_WINDOW = 40, 10   -- more than this from one sender is dropped
local REQUEST_COOLDOWN = 5 * 60
local HELLO_INTERVAL = 5 * 60      -- a hello this often keeps the player known to others
local ANSWER_COOLDOWN = 30
local ANSWER_MAX = 25
local ANSWER_DELAY_MIN, ANSWER_DELAY_MAX = 2, 9   -- a request is answered after a random wait
local RETRY_PAUSE = 4              -- after the game says "not now", nothing is sent for this long
local RELAY_DELAY_MIN, RELAY_DELAY_MAX = 1, 6      -- the random wait before a chat line is passed on
local RELAY_SPREAD_PER_PEER, RELAY_SPREAD_MAX = 0.5, 24
local RELAY_REPEAT = 10 * 60       -- the same line is passed on again no sooner than this
local RELAY_STALE = 90             -- a line that waited this long in the outgoing queue is not sent
local HEARD_KEEP = 15 * 60         -- a key is remembered at least this long
local NUDGE = 4                    -- own sending waits this much longer when a first part of the line arrives
local CATCHUP_COOLDOWN = 120       -- the newest lines are sent to newcomers no more often than this
local ASK_COOLDOWN = 5 * 60        -- one player's "what is listed" is answered with chat lines this often
local ASSEMBLY_PER_SENDER = 5
-- The channel is shared by everybody, so it gets its own, slower pace: one message a second at most,
-- and slower still for a minute each time the game says the channel is being sent to too fast.
local CHANNEL_GAP_MIN, CHANNEL_GAP_MAX, CHANNEL_GAP_STEP, CHANNEL_GAP_HOLD = 1, 4, 1, 60
local PONG_COOLDOWN = 5            -- one player's pings are answered this often
local CITY_SECONDS = 5 * 60        -- trade chat heard this recently: the player is in a city that has it
local CITY_HEAD_START = 5          -- how much longer an addon outside the cities waits, beyond the usual spread
local ROUND = 45                   -- answers to one request arrive within this time of each other
local RELAY_SAME = 30              -- two hearings of a line this close in time are the same hearing
local CATCHUP_MAX = 20             -- chat lines sent to a player who asks what is listed
local CATCHUP_DELAY_MAX = 10
local HEARD_MAX = 2000             -- chat line keys remembered
local PENDING_MAX = 200
local ASSEMBLY_SECONDS, ASSEMBLY_MAX = 30, 60

local function newStats()
  return { sent = 0, received = 0, applied = 0, rejected = 0, dropped = 0, failed = 0, reasons = {},
    relaySent = 0, relayHeld = 0, relayApplied = 0, relayKnown = 0 }
end
Sync.stats = newStats()
Sync.peers = {}                    -- name key -> { name, t, version, via = { distribution -> time } }

-- Chat lines: what is known about each key, what waits to be passed on, and parts waiting for the rest.
local heard, heardCount = {}, 0    -- key -> { t, localAt, gotAt, relayed = { distribution -> time } }
local pendingRelay, pendingCount = {}, 0   -- key -> { due, dists = { distribution -> true }, line = {...} }
local assembling, assemblingCount = {}, 0  -- sender .. key -> { t, n, got = {} }

-- Two lines of outgoing messages. Hellos, requests and own listings go first; chat lines being passed on
-- wait behind them and are the first to be dropped when there are too many.
local function newQueue() return { items = {}, head = 1, tail = 0 } end
local control, relayQueue = newQueue(), newQueue()
local tokens, lastRefill = BUCKET_MAX, 0
local seen, seenOrder = {}, {}
local perSender = {}
local lastRequest, lastAnswer, lastHello = {}, {}, {}
local knownDist = {}               -- the ways the addon could be heard at the last hello
local greetAgain = {}              -- distribution -> true when its hello or request did not go out
local answerDue = {}               -- distribution -> time at which the pending answer goes out
local catchUpWanted = {}           -- distribution -> true when that answer is for a player who just arrived
local lastCatchUp = {}             -- distribution -> when the newest lines were last sent there
local lastAsked = {}               -- sender -> when their request was last answered with chat lines
local channelGap, channelGapUntil, lastChannelSend = CHANNEL_GAP_MIN, 0, -CHANNEL_GAP_MAX
local lastTradeChat = nil          -- when a line last arrived in this player's own Trade channel
local pings = {}                   -- own ping id -> { t, dist }
local lastPong = {}                -- sender -> when their ping was last answered

-- Every message sent and received is noted through this hook (set by Events.lua, which keeps the latest
-- few hundred in the saved file): direction "out" or "in", distribution, kind (H L D Q C P A), other player.
Sync.onTraffic = nil
local function note(direction, dist, kind, who)
  if Sync.onTraffic then pcall(Sync.onTraffic, direction, dist, kind, who) end
end
local pausedUntil = 0
local counter = 0
-- Every id this client sends starts with this, which is also how it recognises its own echo.
local session = string.format("%04x%04x", math.random(0, 0xffff), math.random(0, 0xffff))

local function reject(reason)
  Sync.stats.rejected = Sync.stats.rejected + 1
  Sync.stats.reasons[reason] = (Sync.stats.reasons[reason] or 0) + 1
end

local function nextId()
  counter = counter + 1
  return session .. string.format("%x", counter)
end

-- ---------------------------------------------------------------------------------------------------
-- Transport: the only place that touches the game's addon message API. Replaced in the offline tests.
-- ---------------------------------------------------------------------------------------------------
Sync.transport = {
  -- Where the player can be heard right now.
  distributions = function()
    local out = {}
    if U.try(rawget(_G, "IsInGuild")) then out[#out + 1] = "GUILD" end
    if U.try(rawget(_G, "IsInRaid")) then
      out[#out + 1] = "RAID"
    elseif U.try(rawget(_G, "IsInGroup")) then
      out[#out + 1] = "PARTY"
    end
    -- the network channel reaches every addon user on the same side, whatever their guild
    if ns.Network.channelId() then out[#out + 1] = "CHANNEL" end
    return out
  end,
  -- Returns true when the game accepted the message for sending (that is not proof that anyone got it),
  -- "retry" when the game said "not now" (its own throttle, or messaging locked in an instance), and
  -- false when the message can never be sent this way.
  -- `logged`: the message carries text another player wrote. The game has a separate call for that, which
  -- lets a receiver report it; used when the client has it.
  send = function(line, distribution, logged)
    local chat = rawget(_G, "C_ChatInfo")
    if type(chat) ~= "table" or type(chat.SendAddonMessage) ~= "function" then return false end
    local target
    if distribution == "CHANNEL" then
      target = ns.Network.channelId()
      if not target then return false end
    end
    local call = chat.SendAddonMessage
    if logged and type(chat.SendAddonMessageLogged) == "function" then call = chat.SendAddonMessageLogged end
    local ok, result = pcall(call, Pr.PREFIX, line, distribution, target)
    if not ok then return false end
    if result == true or result == 0 or result == nil then return true end
    if result == 3 or result == 8 or result == 11 then return "retry", result end   -- throttles and lockdown
    return false
  end,
  register = function()
    local chat = rawget(_G, "C_ChatInfo")
    if type(chat) == "table" and type(chat.RegisterAddonMessagePrefix) == "function" then
      pcall(chat.RegisterAddonMessagePrefix, Pr.PREFIX)
    end
  end,
}

-- Called for every line that arrives in the player's own Trade channel, listing or not.
function Sync.noteTradeChat(now)
  lastTradeChat = now
end

-- Is this player where the trade chat is? Trade chat exists only in the cities, so whoever heard it a
-- moment ago is standing in one, and knows first-hand what is on offer.
function Sync.inTradeCity(now)
  return lastTradeChat ~= nil and now - lastTradeChat <= CITY_SECONDS
end

-- Passing on trade chat between addons.
function Sync.relaying()
  return DB.db ~= nil and DB.config().relay == true
end

-- Announcing the player's own listings.
function Sync.sharing()
  return DB.db ~= nil and DB.config().share == true
end

-- Is anything sent or received at all?
function Sync.enabled()
  return Sync.relaying() or Sync.sharing()
end

-- `line` is the text, or a function(now) that writes it when it is its turn (so a lifetime is counted from
-- the moment of sending, not from the moment of queueing).
local function enqueue(line, distribution, logged)
  if not line then return end
  local q = logged and relayQueue or control
  if q.tail - q.head + 1 >= QUEUE_MAX then
    q.items[q.head] = nil
    q.head = q.head + 1
    Sync.stats.dropped = Sync.stats.dropped + 1
  end
  q.tail = q.tail + 1
  q.items[q.tail] = { line = line, dist = distribution, logged = logged }
end

local function broadcast(makeLine)
  for _, dist in ipairs(Sync.transport.distributions()) do
    enqueue(makeLine(), dist)
  end
end

-- Sends what the pace allows. Called a few times a second.
function Sync.pump(now)
  if lastRefill == 0 then lastRefill = now end
  local gained = math.floor((now - lastRefill) / REFILL_SECONDS)
  if gained > 0 then
    tokens = math.min(BUCKET_MAX, tokens + gained)
    lastRefill = lastRefill + gained * REFILL_SECONDS
  end
  -- answers to "send me your listings" go out when their random wait is over
  for dist, due in pairs(answerDue) do
    if now >= due then
      answerDue[dist] = nil
      Sync.answerNow(dist, now)
    end
  end
  Sync.passOnDue(now)
  while tokens > 0 and now >= pausedUntil do
    local q = (control.head <= control.tail) and control or relayQueue
    if q.head > q.tail then break end
    local msg = q.items[q.head]
    local line = msg.line
    if type(line) == "function" then line = line(now) end
    if line == nil then
      -- withdrawn (somebody else passed the line on, or it waited too long): costs nothing
      q.items[q.head] = nil
      q.head = q.head + 1
    else
      if msg.dist == "CHANNEL" then
        if channelGap > CHANNEL_GAP_MIN and now >= channelGapUntil then
          channelGap = math.max(CHANNEL_GAP_MIN, channelGap - CHANNEL_GAP_STEP)
          channelGapUntil = now + CHANNEL_GAP_HOLD
        end
        if now - lastChannelSend < channelGap then
          msg.line = line
          break                               -- too soon after the last one on the channel
        end
      end
      local result, code = Sync.transport.send(line, msg.dist, msg.logged)
      if result == "retry" then
        msg.line = line                       -- the message stays first in line, as it was written
        pausedUntil = now + RETRY_PAUSE
        if code == 8 then                     -- the game: this channel is being sent to too fast
          channelGap = math.min(CHANNEL_GAP_MAX, channelGap + CHANNEL_GAP_STEP)
          channelGapUntil = now + CHANNEL_GAP_HOLD
          Sync.stats.channelSlowed = (Sync.stats.channelSlowed or 0) + 1
        end
        break
      end
      if msg.dist == "CHANNEL" then lastChannelSend = now end
      q.items[q.head] = nil
      q.head = q.head + 1
      tokens = tokens - 1
      if result then
        Sync.stats.sent = Sync.stats.sent + 1
        note("out", msg.dist, line:match("^%d+%^(%u)") or "?", nil)
      else
        local kind = line:match("^%d+%^(%u)") or "?"
        note("fail", msg.dist, kind, nil)
        Sync.stats.failed = Sync.stats.failed + 1
        -- Seen in the game: the first hello on the network channel, right after joining it, did not go out,
        -- and the next one came only five minutes later. A greeting that failed is tried again.
        if kind == "H" or kind == "Q" then
          greetAgain[msg.dist] = true
          if kind == "Q" then lastRequest[msg.dist] = nil end
        end
      end
    end
  end
  if control.head > control.tail and control.head > 1 then control = newQueue() end
  if relayQueue.head > relayQueue.tail and relayQueue.head > 1 then relayQueue = newQueue() end
end

function Sync.pending()
  return (control.tail - control.head + 1) + (relayQueue.tail - relayQueue.head + 1)
end

-- ---------------------------------------------------------------------------------------------------
-- Outgoing
-- ---------------------------------------------------------------------------------------------------

-- Only what the owner stands behind is announced: listings written in the addon or confirmed there, and
-- only this character's (the saved file is shared by every character on the account).
local function announceable(l)
  return l.is_own and (l.origin == C.ORIGIN.MANUAL or l.owner_confirmed)
    and Id.isSelf(l.seller_character_name, l.seller_character_guid)
end

function Sync.announce(l, now)
  if not Sync.sharing() or not announceable(l) then return end
  if l.status == S.DELETED then
    broadcast(function() return Pr.delete(nextId(), l.listing_id, l.revision or 1) end)
  elseif l.status == S.PAUSED or l.status == S.EXPIRED then
    -- no longer on offer: others drop it; it comes back as a new revision when resumed
    broadcast(function() return Pr.delete(nextId(), l.listing_id, l.revision or 1) end)
  else
    if #Sync.transport.distributions() > 0 then l.sync_status = C.SYNC.SHARED end
    broadcast(function() return function(at) return Pr.listing(nextId(), l, at) end end)
  end
end

-- Says hello, and asks for listings where that has not been done lately. Called at login, when joining a
-- group, and every few minutes, so a player who joins a guild or logs in before the guild is known is
-- still heard. `only` limits it to one distribution.
function Sync.hello(now, force, only)
  if not Sync.enabled() then return end
  local current = {}
  for _, dist in ipairs(Sync.transport.distributions()) do
    current[dist] = true
    -- A way that has just opened (the network channel is joined some seconds after login) is greeted as at
    -- login: a hello, and a question for what the others know. Without the question a player far away
    -- would hear nothing on the channel until somebody's next line.
    local fresh = not knownDist[dist] or greetAgain[dist]
    if only and dist ~= only then
      -- not this one
    elseif force or fresh then
      -- login, joining a group, a new way: say hello and ask once for what is listed
      if now - (lastHello[dist] or 0) >= 30 then
        lastHello[dist] = now
        greetAgain[dist] = nil
        enqueue(Pr.hello(nextId(), ns.VERSION, Sync.inTradeCity(now)), dist)
      end
      if now - (lastRequest[dist] or 0) >= REQUEST_COOLDOWN then
        lastRequest[dist] = now
        enqueue(Pr.request(nextId()), dist)
      end
    elseif now - (lastHello[dist] or 0) >= HELLO_INTERVAL then
      -- every few minutes: a hello, and the player's own listings again. That keeps them alive at the others
      -- without anybody asking, so traffic grows with the number of listings, not with the number of players
      -- squared.
      lastHello[dist] = now
      enqueue(Pr.hello(nextId(), ns.VERSION, Sync.inTradeCity(now)), dist)
      Sync.reannounce(dist, now)
    end
  end
  knownDist = current
end

-- A request is answered after a random wait, so a guild of addon users does not answer in one burst.
-- `asker` is given when the player asked for what is listed: then the answer also carries the newest chat
-- lines. A hello alone never does, and one player's asking counts once in five minutes.
local function answer(dist, now, asker)
  if asker and now - (lastAsked[asker] or -ASK_COOLDOWN) >= ASK_COOLDOWN then
    lastAsked[asker] = now
    catchUpWanted[dist] = true
  end
  if answerDue[dist] then return end
  -- an answer went out a moment ago: this one waits its turn, it is not forgotten
  local earliest = math.max(now, (lastAnswer[dist] or 0) + ANSWER_COOLDOWN)
  answerDue[dist] = earliest + math.random(ANSWER_DELAY_MIN, ANSWER_DELAY_MAX)
end

function Sync.reannounce(dist, now)
  if answerDue[dist] or now - (lastAnswer[dist] or 0) < ANSWER_COOLDOWN then return end
  answerDue[dist] = now + math.random(ANSWER_DELAY_MIN, ANSWER_DELAY_MAX)
end

function Sync.answerNow(dist, now)
  lastAnswer[dist] = now
  -- a hello first: a player with nothing listed is still heard, and that is what makes the others' mode
  -- COMMUNITY. Not on the network channel: there everybody would say it at once, and the regular hello
  -- every few minutes is enough.
  if dist ~= "CHANNEL" or now - (lastHello[dist] or 0) >= HELLO_INTERVAL then
    lastHello[dist] = now
    enqueue(Pr.hello(nextId(), ns.VERSION, Sync.inTradeCity(now)), dist)
  end
  if Sync.sharing() then
    local n = 0
    for _, l in ipairs(Store.own()) do
      if n >= ANSWER_MAX then break end
      if announceable(l) and Life.isLive(l, now) then
        enqueue(function(at) return Pr.listing(nextId(), l, at) end, dist)
        n = n + 1
      end
    end
  end
  if catchUpWanted[dist] and now - (lastCatchUp[dist] or -CATCHUP_COOLDOWN) >= CATCHUP_COOLDOWN then
    catchUpWanted[dist] = nil
    lastCatchUp[dist] = now
    if Sync.relaying() then Sync.catchUp(dist, now) end
  elseif catchUpWanted[dist] and not answerDue[dist] then
    -- too soon after the last time: it waits its turn, it is not forgotten
    answerDue[dist] = (lastCatchUp[dist] or now) + CATCHUP_COOLDOWN + math.random(ANSWER_DELAY_MIN, ANSWER_DELAY_MAX)
  end
end

-- ---------------------------------------------------------------------------------------------------
-- Passing on chat lines
-- ---------------------------------------------------------------------------------------------------
local function known(key, now)
  local rec = heard[key]
  if not rec then
    if heardCount >= HEARD_MAX then
      -- forget what is older than the longest time a line matters
      for k, r in pairs(heard) do
        if now - r.t > HEARD_KEEP then heard[k] = nil; heardCount = heardCount - 1 end
      end
      if heardCount >= HEARD_MAX then heard, heardCount = {}, 0 end
    end
    rec = { t = now, relayed = {}, other = {} }
    heard[key] = rec
    heardCount = heardCount + 1
  end
  rec.t = now
  return rec
end

-- Is another addon listening on this distribution? Nothing is passed on into silence.
local function peersOn(dist, now)
  for _, p in pairs(Sync.peers) do
    if p.via and p.via[dist] and now - p.via[dist] <= PEER_WINDOW then return true end
  end
  return false
end

-- The distributions a chat line must go out on to reach every addon that was heard, and no more. The
-- network channel first: it reaches the most. A guild or group is used only for somebody who is not
-- also heard on a distribution already chosen (seen in the game: every line went out twice, on the
-- channel and in the guild, to the same player).
local ORDER = { CHANNEL = 1, GUILD = 2, RAID = 3, PARTY = 4 }
function Sync.reachFor(now, skip)
  local dists = {}
  for _, dist in ipairs(Sync.transport.distributions()) do
    if dist ~= skip then dists[#dists + 1] = dist end
  end
  table.sort(dists, function(a, b) return (ORDER[a] or 9) < (ORDER[b] or 9) end)
  local covered, out = {}, {}
  for _, dist in ipairs(dists) do
    local adds = false
    for key, p in pairs(Sync.peers) do
      if not covered[key] and p.via and p.via[dist] and now - p.via[dist] <= PEER_WINDOW then adds = true end
    end
    if adds then
      out[#out + 1] = dist
      for key, p in pairs(Sync.peers) do
        if p.via and p.via[dist] and now - p.via[dist] <= PEER_WINDOW then covered[key] = true end
      end
    end
  end
  return out
end

-- How many addons were heard on this distribution lately.
local function peerCountOn(dist, now)
  local n = 0
  for _, p in pairs(Sync.peers) do
    if p.via and p.via[dist] and now - p.via[dist] <= PEER_WINDOW then n = n + 1 end
  end
  return n
end

-- The longest a line waits before it is passed on. With more addons listening, more of them hear the same
-- line, so the wait is spread wider and one of them is clearly first. A listing lives for an hour: half a
-- minute costs nothing.
local function spread(dist, now, base)
  return base + math.min(RELAY_SPREAD_MAX, peerCountOn(dist, now) * RELAY_SPREAD_PER_PEER)
end

local function holdBack(key, dist)
  local p = pendingRelay[key]
  if not p or not p.dists[dist] then return end
  p.dists[dist] = nil
  Sync.stats.relayHeld = Sync.stats.relayHeld + 1
  if next(p.dists) == nil then
    pendingRelay[key] = nil
    pendingCount = pendingCount - 1
  end
end

local function schedule(key, dist, line, due)
  local p = pendingRelay[key]
  if not p then
    if pendingCount >= PENDING_MAX then return end
    p = { due = due, dists = {}, line = line }
    pendingRelay[key] = p
    pendingCount = pendingCount + 1
  end
  p.dists[dist] = true
end

-- Called for every trade message this addon read in chat itself. `kind` is the channel setting it came
-- under ("trade", "general", ...).
function Sync.heardInChat(sender, kind, text, now)
  if not Sync.relaying() or not Pr.CHAT_KINDS[kind] then return end
  local compacted = Pr.compact(text)
  if compacted == "" then return end
  local key = Pr.chatKey(sender, compacted)
  local rec = known(key, now)
  rec.localAt = now
  -- (a line written in the market channel is already seen by everybody in that channel)
  for _, dist in ipairs(Sync.reachFor(now, kind == "market" and "CHANNEL" or nil)) do
    if now - (rec.relayed[dist] or -RELAY_REPEAT) >= RELAY_REPEAT then
      schedule(key, dist, { sender = sender, kind = kind, text = compacted, at = now },
        now + RELAY_DELAY_MIN + math.random() * (spread(dist, now, RELAY_DELAY_MAX) - RELAY_DELAY_MIN))
    end
  end
end

local function sendLine(key, line, dist, now)
  local _, lines = Pr.chatLines(line.sender, line.kind, line.text)
  if not lines then return end
  local rec = known(key, now)
  rec.relayed[dist] = now
  local job = { started = false, withdrawn = false }
  for _, make in ipairs(lines) do
    enqueue(function(at)
      if not job.started then
        -- still nothing of it on the wire: withdrawn when it waited too long (an instance, a crowd), or
        -- when another addon passed the same line on while it waited
        local r = heard[key]
        if at - now > RELAY_STALE or (r and (r.other[dist] or -math.huge) >= now) then
          job.withdrawn = true
          Sync.stats.relayHeld = Sync.stats.relayHeld + 1
        else
          job.started = true
          Sync.stats.relaySent = Sync.stats.relaySent + 1
        end
      end
      if job.withdrawn then return nil end
      return make(nextId(), at - line.at)
    end, dist, true)
  end
end

-- Sends the lines whose wait is over and that nobody else passed on meanwhile.
function Sync.passOnDue(now)
  if pendingCount == 0 then return end
  for key, p in pairs(pendingRelay) do
    if now >= p.due then
      pendingRelay[key] = nil
      pendingCount = pendingCount - 1
      for dist in pairs(p.dists) do sendLine(key, p.line, dist, now) end
    end
  end
end

-- For a player who just arrived: the newest trade messages this addon knows, whether it heard them in chat
-- itself or got them from another addon. Each carries the time it stood in chat, however many addons it
-- has been through. They wait a random moment like any other line, so when several addons answer, each
-- line still goes out once; and everybody else in reach who missed a line gets it too.
function Sync.catchUp(dist, now)
  local rows, seenKey = {}, {}
  for _, l in ipairs(Store.all()) do
    if l.origin == C.ORIGIN.CHAT and not l.is_own and l.source_kind and l.original_message
        and Life.isLive(l, now) and now - (l.last_seen_at or 0) < Pr.CHAT_MAX_AGE
        and not (dist == "CHANNEL" and l.source_kind == "market") then
      local compacted = Pr.compact(l.original_message)
      local key = compacted ~= "" and Pr.chatKey(l.seller_character_name, compacted)
      -- a line that went out here a moment ago (another addon answering the same request) is not sent again
      local rec = key and heard[key]
      if key and not seenKey[key] and not (rec and now - (rec.relayed[dist] or -ROUND) < ROUND) then
        seenKey[key] = true
        rows[#rows + 1] = { key = key, at = l.last_seen_at,
          line = { sender = l.seller_character_name, kind = l.source_kind, text = compacted, at = l.last_seen_at } }
      end
    end
  end
  table.sort(rows, function(a, b) return a.at > b.at end)
  -- The cities answer first. An addon standing in a city with trade chat has the freshest and fullest
  -- picture, so it answers within the usual spread. An addon elsewhere, which knows the lines second-hand,
  -- waits until the cities have had their turn, and then tells only what none of them told.
  local window = spread(dist, now, CATCHUP_DELAY_MAX)
  local head = Sync.inTradeCity(now) and 0 or (window + CITY_HEAD_START)
  for i = 1, math.min(CATCHUP_MAX, #rows) do
    schedule(rows[i].key, dist, rows[i].line, now + head + 1 + math.random() * (window - 1))
  end
end

-- A complete line from another addon. Dropped when it tells nothing new; otherwise handed to
-- Sync.onChatLine, which reads it like a line from the chat window.
local function takeLine(key, body, age, peerName, distribution, now)
  local c = Pr.chatBody(body)
  if not c then return reject("LINE") end
  if Pr.chatKey(c.sender, c.text) ~= key then return reject("LINE_KEY") end
  -- Only now is it certain that another addon passed this very line on here: this addon does not need to.
  -- (Before the whole line is here and its key is checked, a message proves nothing.)
  local rec = known(key, now)
  rec.relayed[distribution] = now
  rec.other[distribution] = now
  holdBack(key, distribution)
  if Id.isSelf(c.sender) then return end                 -- nobody tells this player what they wrote
  local heardAt = now - age
  local latest = math.max(rec.localAt or -math.huge, rec.gotAt or -math.huge)
  if latest >= heardAt - RELAY_SAME then
    Sync.stats.relayKnown = Sync.stats.relayKnown + 1
    return
  end
  rec.gotAt = heardAt
  -- The listings have the last word: a line older than what is known from that player about the same
  -- thing, or as old as it, changes nothing (ListingStore.addFromMessage).
  if Sync.onChatLine and Sync.onChatLine(c, peerName, distribution, heardAt, RELAY_SAME) then
    Sync.stats.relayApplied = Sync.stats.relayApplied + 1
    ns.Bus.fire("LISTINGS_CHANGED")
  else
    Sync.stats.relayKnown = Sync.stats.relayKnown + 1
  end
end

local function takePart(msg, senderKey, peerName, distribution, now)
  if msg.parts == 1 then return takeLine(msg.key, msg.chunk, msg.age, peerName, distribution, now) end
  -- part of a longer line: the rest is on its way, so this addon's own sending of it waits a little
  -- longer, once (a part alone proves nothing, so nothing is cancelled yet)
  local p = pendingRelay[msg.key]
  if p and p.dists[distribution] and not p.nudged then
    p.nudged = true
    p.due = math.max(p.due, now + NUDGE)
  end
  local slot = senderKey .. "\0" .. msg.key
  local a = assembling[slot]
  if not a or a.n ~= msg.parts or now - a.t > ASSEMBLY_SECONDS then
    if not a then
      local mine = 0
      for k, v in pairs(assembling) do
        if now - v.t > ASSEMBLY_SECONDS then
          assembling[k] = nil
          assemblingCount = assemblingCount - 1
        elseif v.from == senderKey then
          mine = mine + 1
        end
      end
      if mine >= ASSEMBLY_PER_SENDER or assemblingCount >= ASSEMBLY_MAX then return reject("PARTS") end
      assemblingCount = assemblingCount + 1
    end
    a = { t = now, n = msg.parts, got = {}, from = senderKey }
    assembling[slot] = a
  end
  a.got[msg.part] = msg.chunk
  for i = 1, a.n do
    if not a.got[i] then return end
  end
  assembling[slot] = nil
  assemblingCount = assemblingCount - 1
  return takeLine(msg.key, table.concat(a.got), msg.age, peerName, distribution, now)
end

-- ---------------------------------------------------------------------------------------------------
-- Incoming
-- ---------------------------------------------------------------------------------------------------
local function remember(key)
  if seen[key] then return false end
  seen[key] = true
  seenOrder[#seenOrder + 1] = key
  if #seenOrder > SEEN_MAX then
    for i = 1, 100 do seen[seenOrder[i]] = nil end
    local rest = {}
    for i = 101, #seenOrder do rest[#rest + 1] = seenOrder[i] end
    seenOrder = rest
  end
  return true
end

local function tooMany(senderKey, now)
  local slot = perSender[senderKey]
  if not slot or now - slot.t >= PER_SENDER_WINDOW then
    perSender[senderKey] = { t = now, n = 1 }
    return false
  end
  slot.n = slot.n + 1
  return slot.n > PER_SENDER_MAX
end

-- Handles one addon message. `sender` is the character the game reports; it is the only identity used.
-- `channelName` is given for the distribution CHANNEL: only the market channel counts.
function Sync.receive(prefix, text, distribution, sender, now, channelName)
  if not Sync.enabled() then return end
  if U.isSecret(prefix) or U.isSecret(text) or U.isSecret(sender) then return end
  prefix, text, sender, distribution = U.str(prefix), U.str(text), U.str(sender), U.str(distribution)
  if prefix ~= Pr.PREFIX or not text or not sender or #sender > 64 then return end
  if distribution == "CHANNEL" then
    channelName = not U.isSecret(channelName) and U.str(channelName) or nil
    if channelName and channelName ~= ""
        and not ns.Network.isOurs(channelName)
        and not channelName:lower():find(ns.Compose.MARKET_CHANNEL:lower(), 1, true) then
      return reject("DISTRIBUTION")
    end
  elseif distribution ~= "GUILD" and distribution ~= "PARTY" and distribution ~= "RAID" then
    return reject("DISTRIBUTION")
  end
  if Id.isSelf(sender) then return end
  Sync.stats.received = Sync.stats.received + 1
  local senderKey = M.nameKey(sender)
  if tooMany(senderKey, now) then return reject("FLOOD") end
  local msg, reason = Pr.decode(text)
  if not msg then return reject(reason or "DECODE") end
  -- this client's own message, echoed back under another form of the player's name
  if msg.id:sub(1, #session) == session then return end
  if not remember(senderKey .. "\0" .. msg.id) then return reject("REPEAT") end
  note("in", distribution, msg.kind, sender)

  local peer = Sync.peers[senderKey]
  local firstTime = peer == nil
  local via = peer and peer.via or {}
  via[distribution] = now
  Sync.peers[senderKey] = { name = sender, t = now, version = (msg.addonVersion or (peer and peer.version)),
    capabilities = msg.capabilities or (peer and peer.capabilities), via = via,
    inCity = (msg.kind == "H") and msg.inCity or (peer and peer.inCity) or nil }
  -- an addon that passes on a line it heard in chat is, by that, in a city
  if msg.kind == "C" and (msg.age or 99) <= 30 then Sync.peers[senderKey].inCity = true end

  if msg.kind == "H" then
    -- a new player: answer once, after the usual random wait, with a hello and the own listings. Every
    -- client waits a different time and answers at most once per half minute, so a login is never met
    -- by everybody at the same instant.
    -- (On the network channel nobody answers a hello: with everybody in one channel that would be a
    -- crowd shouting back at every login.)
    if firstTime and distribution ~= "CHANNEL" then answer(distribution, now) end
  elseif msg.kind == "Q" then
    answer(distribution, now, senderKey)
  elseif msg.kind == "P" then
    if now - (lastPong[senderKey] or -PONG_COOLDOWN) >= PONG_COOLDOWN then
      lastPong[senderKey] = now
      enqueue(Pr.pong(nextId(), msg.id), distribution)
    end
  elseif msg.kind == "A" then
    local mine = pings[msg.pingId]
    if mine then ns.Bus.fire("NET_PONG", sender, distribution, now - mine.t) end
  elseif msg.kind == "C" then
    if Sync.relaying() then takePart(msg, senderKey, sender, distribution, now) end
  elseif msg.kind == "L" then
    local r = msg.record
    r.via = distribution
    local result = Store.applyRemote(r, sender, now)
    if result == "NEW" or result == "UPDATED" or result == "REMOVED" then
      Sync.stats.applied = Sync.stats.applied + 1
      ns.Bus.fire("LISTINGS_CHANGED")
    elseif result == "INVALID" then
      reject("NOT_OWNER")
    elseif result == "TOO_MANY" then
      reject("TOO_MANY")
    end
  elseif msg.kind == "D" then
    local result = Store.applyRemote({ listing_id = msg.listing_id, revision = msg.revision, status = S.DELETED },
      sender, now)
    if result == "REMOVED" then
      Sync.stats.applied = Sync.stats.applied + 1
      ns.Bus.fire("LISTINGS_CHANGED")
    elseif result == "INVALID" then
      reject("NOT_OWNER")
    end
  end
  ns.Bus.fire("SYNC_ACTIVITY")
end

-- Asks every addon within reach to answer. Returns the distributions asked. The answers arrive as
-- "NET_PONG" (name, distribution, seconds) on the bus.
function Sync.ping(now)
  local asked = {}
  if not Sync.enabled() then return asked end
  pings = {}
  for _, dist in ipairs(Sync.transport.distributions()) do
    local id = nextId()
    pings[id] = { t = now, dist = dist }
    enqueue(Pr.ping(id), dist)
    asked[#asked + 1] = dist
  end
  return asked
end

-- How many other players' addons were heard recently.
function Sync.peerCount(now)
  local n = 0
  for key, p in pairs(Sync.peers) do
    if now - p.t <= PEER_WINDOW then n = n + 1 else Sync.peers[key] = nil end
  end
  return n
end

-- How many other players' addons were heard recently, in all and by each way they were heard:
-- total, { GUILD = n, PARTY = n, RAID = n, CHANNEL = n, CITY = n }. A player heard two ways counts once in
-- the total. CITY: how many of them are in a city with trade chat.
function Sync.peerCounts(now)
  local total, by = 0, { CITY = 0 }
  for _, p in pairs(Sync.peers) do
    if now - p.t <= PEER_WINDOW then
      total = total + 1
      if p.inCity then by.CITY = by.CITY + 1 end
      for dist, at in pairs(p.via or {}) do
        if now - at <= PEER_WINDOW then by[dist] = (by[dist] or 0) + 1 end
      end
    end
  end
  return total, by
end

-- "LOCAL" or "COMMUNITY". Community only when sharing is on AND another addon has actually been heard.
function Sync.mode(now)
  if Sync.enabled() and Sync.peerCount(now) > 0 then return "COMMUNITY" end
  return "LOCAL"
end

-- Turns sharing on or off to match the setting.
function Sync.apply(now)
  local frame = ns.Events and ns.Events.frame
  if Sync.enabled() then
    Sync.transport.register()
    if frame then
      pcall(frame.RegisterEvent, frame, "CHAT_MSG_ADDON")
      pcall(frame.RegisterEvent, frame, "CHAT_MSG_ADDON_LOGGED")
      pcall(frame.RegisterEvent, frame, "GROUP_JOINED")
    end
    ns.Network.want(true, now)
    Sync.hello(now, true)
  else
    if frame then
      pcall(frame.UnregisterEvent, frame, "CHAT_MSG_ADDON")
      pcall(frame.UnregisterEvent, frame, "CHAT_MSG_ADDON_LOGGED")
      pcall(frame.UnregisterEvent, frame, "GROUP_JOINED")
    end
    ns.Network.want(false, now)
    control, relayQueue = newQueue(), newQueue()
    pendingRelay, pendingCount = {}, 0
    Sync.peers = {}
  end
  ns.Bus.fire("SYNC_ACTIVITY")
end

function Sync.reset()
  control, relayQueue = newQueue(), newQueue()
  tokens, lastRefill = BUCKET_MAX, 0
  seen, seenOrder, perSender = {}, {}, {}
  lastRequest, lastAnswer, lastHello = {}, {}, {}
  knownDist, greetAgain = {}, {}
  answerDue, pausedUntil = {}, 0
  catchUpWanted, lastCatchUp, lastAsked = {}, {}, {}
  pings, lastPong = {}, {}
  lastTradeChat = nil
  channelGap, channelGapUntil, lastChannelSend = CHANNEL_GAP_MIN, 0, -CHANNEL_GAP_MAX
  heard, heardCount = {}, 0
  pendingRelay, pendingCount = {}, 0
  assembling, assemblingCount = {}, 0
  Sync.peers = {}
  Sync.stats = newStats()
end
