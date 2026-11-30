-- Forever Marketplace - game events, chat intake and slash commands.
-- Only public channels are read (the ones ticked in Settings), plus Say and Yell when the player turns
-- them on. Whispers, party, raid, guild and officer chat are never registered for.
local ADDON, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L
local DB = ns.DB
local Id = ns.Identity
local Store = ns.ListingStore
local Parser = ns.ChatParser
local Sync = ns.CommunitySync
local Watch = ns.Watchlist
local Reviews = ns.Reviews
local TradeLog = ns.TradeLog
local Prices = ns.PriceHistory

local E = {}
ns.Events = E

E.stats = { read = 0, ads = 0, secret = 0, skipped = 0, queueDropped = 0 }

local QUEUE_MAX = 200         -- chat lines waiting to be read
local PER_TICK = 6            -- lines read per tick: a burst of chat never costs a visible frame
local TICK_SECONDS = 0.1
local SWEEP_SECONDS = 20      -- how often lifetimes are checked

-- The queue is a ring of numbered slots: `head` is the next line to read, `tail` the last one added.
-- (The length operator is not used: it is undefined for a table with holes at the front.)
local queue = {}
local head, tail = 1, 0
local pendingChange = false
local pseudonyms, pseudonymCount = {}, 0

-- Zone channel ids of the built-in channels (the same in every language).
local ZONE_CHANNEL = { [1] = "general", [2] = "trade", [26] = "lfg", [42] = "trade" }

-- Which setting a chat line falls under, and the label shown as its source.
local function classify(event, channelBaseName, zoneChannelID)
  if event == "CHAT_MSG_SAY" then return "say", L.SOURCE_SAY end
  if event == "CHAT_MSG_YELL" then return "yell", L.SOURCE_YELL end
  local base = U.str(channelBaseName) or ""
  local kind = ZONE_CHANNEL[U.num(zoneChannelID) or 0]
  if not kind then
    local low = base:lower()
    if low == ns.Compose.MARKET_CHANNEL:lower() then kind = "market"
    elseif low:find("trade", 1, true) then kind = "trade"
    elseif low:find("general", 1, true) then kind = "general"
    elseif low:find("lookingforgroup", 1, true) then kind = "lfg" end
  end
  return kind, base ~= "" and base or (kind or "?")
end

local function onChat(event, text, sender, _, _, _, _, zoneChannelID, _, channelBaseName, _, _, guid)
  -- In instances and encounters the game hands addons secret values: nothing can be read, so nothing is.
  if U.isSecret(text) or U.isSecret(sender) then
    E.stats.secret = E.stats.secret + 1
    E.stats.secretAt = U.now()
    return
  end
  text, sender = U.str(text), U.str(sender)
  if not text or not sender or #sender > 64 then return end
  local kind, label = classify(event, channelBaseName, zoneChannelID)
  if kind == "trade" then Sync.noteTradeChat(U.now()) end      -- the player is where the trade chat is
  local config = DB.config()
  if not kind or not config.channels[kind] then
    E.stats.skipped = E.stats.skipped + 1
    return
  end
  guid = U.str(guid)
  if guid and not guid:find("^Player%-") then guid = nil end
  if tail - head + 1 >= QUEUE_MAX then
    queue[head] = nil                       -- full: the oldest unread line gives way
    head = head + 1
    E.stats.queueDropped = E.stats.queueDropped + 1
  end
  tail = tail + 1
  queue[tail] = { text = text, sender = sender, guid = guid, channel = label, kind = kind }
end

-- Developer tools: both are off unless the player turns them on, both stay on this computer, and neither
-- stores who wrote a message.
local function pseudonym(sender)
  local p = pseudonyms[sender]
  if not p then
    pseudonymCount = pseudonymCount + 1
    p = "P" .. pseudonymCount
    pseudonyms[sender] = p
  end
  return p
end

local function record(listName, limit, entry)
  local db = DB.db
  if type(db[listName]) ~= "table" then db[listName] = {} end
  local list = db[listName]
  if #list >= limit then return false end
  list[#list + 1] = entry
  return true
end

local function process(msg, now)
  E.stats.read = E.stats.read + 1
  -- a recipe link in chat teaches the addon that recipe's number, whoever posted it and whatever they said
  if msg.text:find("|Henchant:", 1, true) then
    local _, _, links = ns.Normalizer.normalize(msg.text)
    ns.Recipes.learn(links)
  end
  local result = Parser.parse(msg.text)
  local config = DB.config()
  if config.collect then
    -- raw public trade lines for the test corpus: "time|channel|pseudonym|message"
    record("corpus", C.CORPUS_MAX, now .. "|" .. msg.kind .. "|" .. pseudonym(msg.sender) .. "|" .. msg.text)
  end
  if config.dev and Parser.needsReview(result) then
    record("review", C.REVIEW_MAX, (result.isAd and "unsure" or result.reason) .. "|" .. msg.text)
  end
  if not result.isAd then
    -- not trade: it may be someone looking for a group, or a group looking for players
    if ns.GroupStore.observe(msg, now, Id.isSelf(msg.sender, msg.guid)) then
      E.stats.groups = (E.stats.groups or 0) + 1
      ns.Bus.fire("GROUPS_CHANGED")
    end
    return false
  end
  E.stats.ads = E.stats.ads + 1
  -- other addons, far from this chat, get the line too
  Sync.heardInChat(msg.sender, msg.kind, msg.text, now)
  local changed = Store.addFromMessage(result.listings, {
    seller = msg.sender,
    guid = msg.guid,
    region = Id.region(),
    ruleset = Id.ruleset(),
    faction = Id.faction(),
    channel = msg.channel,
    kind = msg.kind,
    message = msg.text,
    now = now,
    nextSeq = DB.nextSeq,
    isOwn = Id.isSelf(msg.sender, msg.guid),
  })
  return changed > 0
end

-- A trade message another player's addon read in chat and passed on. It is read here exactly like a line
-- from the chat window, under the same channel settings. Returns true when a listing changed.
local SOURCE_OF = { trade = "SOURCE_TRADE", general = "SOURCE_GENERAL", lfg = "SOURCE_LFG",
  market = "SOURCE_MARKET", say = "SOURCE_SAY", yell = "SOURCE_YELL" }
local function onChatLine(c, peerName, _, heardAt, sameWithin)
  if not DB.config().channels[c.kind] then return false end
  if c.text:find("|Henchant:", 1, true) then
    local _, _, links = ns.Normalizer.normalize(c.text)
    ns.Recipes.learn(links)
  end
  local result = Parser.parse(c.text)
  if not result.isAd then return false end
  E.stats.passedOn = (E.stats.passedOn or 0) + 1
  local changed = Store.addFromMessage(result.listings, {
    seller = c.sender,
    region = Id.region(),
    ruleset = Id.ruleset(),
    faction = Id.faction(),
    channel = L[SOURCE_OF[c.kind]] or c.kind,
    kind = c.kind,
    relayedBy = peerName,
    sameWithin = sameWithin,
    message = c.text,
    now = heardAt,
    nextSeq = DB.nextSeq,
    isOwn = false,
  })
  return changed > 0
end

-- True while the game keeps chat from addons (instances, encounters): nothing can be read then.
function E.readingPaused()
  local chat = rawget(_G, "C_ChatInfo")
  if type(chat) == "table" and type(chat.InChatMessagingLockdown) == "function"
      and U.try(chat.InChatMessagingLockdown) == true then
    return true
  end
  return E.stats.secretAt ~= nil and U.now() - E.stats.secretAt < 60
end

-- Who and where the player is, for a listing they write themself.
function E.ownMeta()
  local names = Id.names()
  local fullName = rawget(_G, "UnitFullName")
  local first, second = U.try(fullName, "player")
  first, second = U.str(first), U.str(second)
  local name = (first and second) and (first .. " " .. second) or first
    or U.str(U.try(rawget(_G, "UnitName"), "player")) or next(names) or "?"
  return { seller = name, guid = Id.guid(), region = Id.region(), ruleset = Id.ruleset(),
    faction = Id.faction(), now = U.now(), nextSeq = DB.nextSeq }
end

local function tick()
  if head > tail then
    if head > 1 then queue, head, tail = {}, 1, 0 end
  else
    local now = U.now()
    local n = 0
    while head <= tail and n < PER_TICK do
      local msg = queue[head]
      queue[head] = nil
      head = head + 1
      n = n + 1
      local ok, changed = pcall(process, msg, now)
      if not ok then ns.Log.error("parse", changed) elseif changed then pendingChange = true end
    end
  end
  if pendingChange then
    pendingChange = false
    ns.Bus.fire("LISTINGS_CHANGED")
  end
  if Sync.enabled() then Sync.pump(U.now()) end
end

-- Everything that follows from a listing being added or changed, in one place.
local function onListingChange(l, what)
  local now = U.now()
  if what ~= "REPOST" and what ~= "STATUS" then Prices.observe(l, now) end
  if what ~= "STATUS" then
    -- the recipe, when the listing names exactly one (never a guess between two)
    local named = ns.Recipes.ofListing(l)
    ns.Activity.observe(l, now, (#named == 1 and named[1].id) or (#named > 1 and false) or nil)
  end
  if l.is_own then
    if what ~= "REPOST" then Sync.announce(l, now) end
  elseif not Reviews.isIgnored(l.seller_character_name) then
    local hits = Watch.check(l, what, now)
    local favorite = (what == "NEW") and DB.config().notifyFavorites and Reviews.isFavorite(l.seller_character_name)
    if #hits > 0 or favorite then ns.Bus.fire("WATCH_HIT", l, hits, favorite) end
  end
end

local function onOtherEvent(event, ...)
  if event == "CHAT_MSG_ADDON" or event == "CHAT_MSG_ADDON_LOGGED" then
    local prefix, text, distribution, sender, _, _, _, channelName = ...
    Sync.receive(prefix, text, distribution, sender, U.now(), channelName)
  elseif event == "CAN_LOCAL_WHISPER_TARGET_RESPONSE" then
    local guid, status = ...
    ns.Bus.fire("WHISPER_CHECK", U.str(guid), U.num(status))
  elseif event == "GROUP_JOINED" then
    Sync.hello(U.now(), true)
  elseif event == "TRADE_SHOW" then
    TradeLog.onShow()
  elseif event == "TRADE_CLOSED" or event == "TRADE_REQUEST_CANCEL" then
    TradeLog.onClosed()
  elseif event == "UI_INFO_MESSAGE" then
    local _, message = ...
    local complete = rawget(_G, "ERR_TRADE_COMPLETE")
    if complete and not U.isSecret(message) and message == complete then TradeLog.onComplete(U.now()) end
  elseif event:find("^TRADE_") then
    TradeLog.onChange()
  end
end

local CHAT_EVENTS = { CHAT_MSG_CHANNEL = true, CHAT_MSG_SAY = true, CHAT_MSG_YELL = true }
local TRADE_EVENTS = { "TRADE_SHOW", "TRADE_CLOSED", "TRADE_REQUEST_CANCEL", "TRADE_ACCEPT_UPDATE",
  "TRADE_MONEY_CHANGED", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "UI_INFO_MESSAGE" }

local function sweep()
  local now = U.now()
  if Store.tick(now) then ns.Bus.fire("LISTINGS_CHANGED") end
  ns.Activity.sweep(now)
  if ns.GroupStore.sweep(now) then ns.Bus.fire("GROUPS_CHANGED") end
  ns.Network.maintain(now)   -- joins the network channel when it is wanted, keeps it out of the chat windows
  Sync.hello(now)            -- no more often than every few minutes; keeps the player known to others
end

-- Registers for exactly the chat events the settings ask for.
function E.applyChannels()
  local frame = E.frame
  if not frame then return end
  local config = DB.config()
  local ch = config.channels
  local want = {
    CHAT_MSG_CHANNEL = ch.trade or ch.general or ch.lfg or ch.market,
    CHAT_MSG_SAY = ch.say,
    CHAT_MSG_YELL = ch.yell,
  }
  for event, on in pairs(want) do
    if on then
      pcall(frame.RegisterEvent, frame, event)
    else
      pcall(frame.UnregisterEvent, frame, event)
    end
  end
end

local function start()
  local db = DB.init()
  ns.Locale.apply(db.config.language)      -- before any window is built
  local now = U.now()
  Store.attach(db.listings, db.config, now, C.MAX_LISTINGS, db.tombstones)
  Store.onNew = ns.ItemInfo and ns.ItemInfo.fill or nil
  Store.onChange = onListingChange
  Sync.onChatLine = onChatLine
  -- the latest messages between addons, so it can be checked afterwards what was sent and what arrived:
  -- "time|out, in or fail|distribution|kind|other player"
  Sync.onTraffic = function(direction, dist, kind, who)
    local db = DB.db
    if type(db.netlog) ~= "table" then db.netlog = {} end
    local log = db.netlog
    log[#log + 1] = table.concat({ U.now(), direction, dist or "?", kind or "?", who or "" }, "|")
    if #log > C.NETLOG_MAX + 50 then
      local kept = {}
      for i = #log - C.NETLOG_MAX + 1, #log do kept[#kept + 1] = log[i] end
      db.netlog = kept
    end
  end
  ns.Bus.on("NET_PONG", function(name, dist, seconds)
    ns.Print(L.NET_PONG:format(name, (dist or "?"):lower(), seconds))
  end)
  Store.isMine = function(l) return Id.isSelf(l.seller_character_name, l.seller_character_guid) end
  Watch.attach(db.watches)
  Reviews.attach(db.players)
  TradeLog.attach(db.trades)
  Prices.attach(db.prices)
  ns.Activity.attach(db.activity, now)
  ns.Recipes.attach(db.recipes)
  E.applyChannels()
  for _, event in ipairs(TRADE_EVENTS) do pcall(E.frame.RegisterEvent, E.frame, event) end
  pcall(E.frame.RegisterEvent, E.frame, "CAN_LOCAL_WHISPER_TARGET_RESPONSE")
  Sync.apply(now)
  local timer = rawget(_G, "C_Timer")
  if timer and timer.NewTicker then
    E.ticker = timer.NewTicker(TICK_SECONDS, function() U.guard("tick", tick) end)
    E.sweeper = timer.NewTicker(SWEEP_SECONDS, function() U.guard("sweep", sweep) end)
  end
  ns.Bus.fire("READY")
end

-- ---------------------------------------------------------------------------------------------------
-- Slash commands
-- ---------------------------------------------------------------------------------------------------
local function describe(l)
  local M = ns.ListingModel
  local price = l.price_copper and (ns.Money and ns.Money.plain(l.price_copper) or tostring(l.price_copper))
    or L.PRICE_NOT_SPECIFIED
  local title = M.title({ listing_type = l.type, profession = l.profession, service = l.service,
    item_name = l.item_name })
  return title, price
end

local function slashTest(message)
  local result = Parser.parse(message)
  if not result.isAd then
    ns.Print(L.SLASH_TEST_NONE:format(result.reason))
    return
  end
  for i, l in ipairs(result.listings) do
    local title, price = describe(l)
    ns.Print(L.SLASH_TEST_ROW:format(i, l.type, title, price, math.floor(l.confidence * 100 + 0.5)))
  end
end

local function onOff(arg)
  if arg == "on" then return true end
  if arg == "off" then return false end
  return nil
end

local function slash(input)
  input = U.str(input) or ""
  local cmd, rest = input:match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  local config = DB.config()
  if cmd == "" then
    ns.Bus.fire("TOGGLE_WINDOW")
  elseif cmd == "test" and rest ~= "" then
    slashTest(rest)
  elseif (cmd == "w" or cmd == "whisper") and rest ~= "" then
    -- A name in two words cannot be typed after the game's own /w: the second word is taken as the
    -- message. Here the whole rest is the name, and the chat box opens addressed to it.
    ns.ListingDetails.openWhisperTo(rest, nil, "")
  elseif cmd == "status" then
    ns.Print(L.SLASH_STATUS:format(ns.VERSION, Store.liveCount(U.now()), E.stats.read, ns.Log.count))
    for _, line in ipairs(ns.Log.last) do ns.Print(line) end
  elseif cmd == "activity" then
    local c = ns.Activity.counts(U.now(), 24 * 60 * 60)
    ns.Print(L.SLASH_ACTIVITY:format(c.S, c.B, c.T, c.O, c.R))
  elseif cmd == "net" then
    local now = U.now()
    if not Sync.enabled() then
      ns.Print(L.NET_OFF)
    else
      local places = Sync.transport.distributions()
      local st = Sync.stats
      ns.Print(L.NET_REACH:format(#places > 0 and table.concat(places, ", "):lower() or L.SET_SHARE_NOWHERE))
      local n = 0
      for _, p in pairs(Sync.peers) do
        local via = {}
        for dist in pairs(p.via or {}) do via[#via + 1] = dist:lower() end
        table.sort(via)
        ns.Print(L.NET_PEER:format(p.name, p.version or "?", table.concat(via, ", "), now - p.t))
        n = n + 1
      end
      if n == 0 then ns.Print(L.NET_NO_PEERS) end
      local total, by = Sync.peerCounts(now)
      ns.Print(L.NET_ACTIVE:format(total, by.CITY or 0))
      ns.Print(L.NET_COUNTS:format(st.sent, st.failed, st.received, st.rejected))
      ns.Print(L.NET_LINES:format(st.relaySent, st.relayHeld, st.relayApplied, st.relayKnown))
      if rest:lower() == "ping" then
        local asked = Sync.ping(now)
        if #asked > 0 then
          ns.Print(L.NET_PING:format(table.concat(asked, ", "):lower()))
        else
          ns.Print(L.NET_PING_NOWHERE)
        end
      end
    end
  elseif cmd == "dev" then
    local v = onOff(rest:lower())
    if v ~= nil then config.dev = v end
    ns.Print(L.DEV_STATE:format(config.dev and L.ON or L.OFF, #(DB.db.review or {}), C.REVIEW_MAX))
    if config.dev then ns.Print(L.DEV_COLORS) end
    ns.Bus.fire("LISTINGS_CHANGED")           -- the board shows or hides the colours at once
  elseif cmd == "collect" then
    local arg = rest:lower()
    local v = onOff(arg)
    if v ~= nil then config.collect = v end
    if arg == "clear" then DB.db.corpus = {}; DB.db.review = {} end
    ns.Print(L.COLLECT_STATE:format(config.collect and L.ON or L.OFF, #(DB.db.corpus or {}), C.CORPUS_MAX))
    if config.collect then ns.Print(L.COLLECT_NOTE) end
  else
    ns.Print(L.SLASH_HELP)
  end
end

-- ---------------------------------------------------------------------------------------------------
-- Frame
-- ---------------------------------------------------------------------------------------------------
local createFrame = rawget(_G, "CreateFrame")
if createFrame then
  local frame = createFrame("Frame")
  E.frame = frame
  frame:RegisterEvent("ADDON_LOADED")
  frame:RegisterEvent("PLAYER_LOGIN")
  local loaded, started = false, false
  frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
      if ... == ADDON then loaded = true end
    elseif event == "PLAYER_LOGIN" then
      if loaded and not started then
        started = true
        U.guard("start", start)
      end
    elseif started then
      local ok, err
      if CHAT_EVENTS[event] then ok, err = pcall(onChat, event, ...) else ok, err = pcall(onOtherEvent, event, ...) end
      if not ok then ns.Log.error(event, err) end
    end
  end)

  _G.SLASH_FOREVERMARKETPLACE1 = "/fm"
  _G.SLASH_FOREVERMARKETPLACE2 = "/fmarket"
  _G.SLASH_FOREVERMARKETPLACE3 = "/forevermarketplace"
  local slashList = rawget(_G, "SlashCmdList")
  if type(slashList) == "table" then
    slashList.FOREVERMARKETPLACE = function(input) U.guard("slash", slash, input) end
  end
end

-- For the offline tests.
E._onChat, E._tick, E._start, E._slash, E._sweep = onChat, tick, start, slash, sweep
