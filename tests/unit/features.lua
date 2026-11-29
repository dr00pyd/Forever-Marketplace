-- Own listings, posting, addon-to-addon sharing (two simulated players), watches, personal reviews,
-- trade history and price statistics.
local T = {}
local link = FM.link

local ALICE = { first = "Alice", last = "Anders", guid = "Player-1-000000A1" }
local BOB = { first = "Bob", last = "Berg", guid = "Player-1-000000B2" }

local function boot(player)
  FM.player = player or { first = "Tester", last = "Testsson", guid = "Player-1-0000ABCD" }
  FM.now = 1800000000
  FM.tickers, FM.printed, FM.whispers, FM.posted = {}, {}, {}, {}
  FM.inGuild, FM.inGroup, FM.marketJoined = false, false, false
  ForeverMarketplaceFrame = nil
  local ns, frame = FM.boot(nil)
  ns.Compose.resetCooldown()
  return ns, frame
end

local function sellFields(over)
  local f = { listing_type = "SELL", item_id = 14046, item_name = "Runecloth Bag", quantity = 5,
    price_copper = 50000, price_type = "UNIT", negotiable = false }
  for k, v in pairs(over or {}) do f[k] = v end
  return f
end

-- ---------------------------------------------------------------------------------------------------
-- Own listings
-- ---------------------------------------------------------------------------------------------------
function T.create_edit_and_status_changes_keep_one_listing()
  local ns = boot()
  local Store = ns.ListingStore
  local l = assert(Store.createManual(sellFields(), ns.Events.ownMeta()))
  FM.eq(l.is_own, true, "own")
  FM.eq(l.origin, "MANUAL", "origin")
  FM.eq(l.owner_confirmed, true, "confirmed")
  FM.eq(l.expires_at - FM.now, 24 * 3600, "a hand-written listing lives 24 hours")
  local id = l.listing_id
  FM.eq(select(2, Store.createManual(sellFields(), ns.Events.ownMeta())), "DUPLICATE", "no second copy")

  FM.now = FM.now + 60
  assert(Store.edit(id, sellFields({ price_copper = 45000 }), FM.now))
  FM.eq(Store.get(id).price_copper, 45000, "edited price")
  FM.eq(Store.get(id).revision, 2, "an edit is a new revision of the same listing")
  FM.eq(#Store.own(), 1, "still one listing")

  FM.eq(Store.setStatus(id, "RESERVED", FM.now), true, "reserve")
  FM.eq(#Store.query({}, "newest", FM.now), 1, "a reserved listing is still shown")
  FM.eq(Store.setStatus(id, "PAUSED", FM.now), true, "pause")
  FM.eq(#Store.query({}, "newest", FM.now), 0, "a paused listing is not shown")
  FM.now = FM.now + 30 * 24 * 3600
  Store.tick(FM.now)
  FM.eq(Store.get(id).status, "PAUSED", "a paused listing does not expire or get purged")
  FM.eq(Store.setStatus(id, "ACTIVE", FM.now), true, "resume")
  FM.eq(Store.setStatus(id, "SOLD", FM.now), true, "sold")
  FM.eq(select(2, Store.setStatus(id, "RESERVED", FM.now)), "NOT_ALLOWED", "a sold listing cannot be reserved")
  FM.eq(Store.get(id).status, "SOLD", "kept in the archive")
  FM.eq(Store.setStatus(id, "DELETED", FM.now), true, "delete")
  FM.eq(Store.get(id), nil, "gone")
  FM.ok(Store.tombstone(id), "a tombstone remains")
end

function T.bad_input_is_refused_with_a_reason()
  local ns = boot()
  local Store, meta = ns.ListingStore, ns.Events.ownMeta()
  FM.eq(select(2, Store.createManual(sellFields({ item_name = "  " }), meta)), "ITEM", "no item")
  FM.eq(select(2, Store.createManual(sellFields({ price_copper = -1 }), meta)), "PRICE", "negative price")
  FM.eq(select(2, Store.createManual(sellFields({ price_copper = 1.5 }), meta)), "PRICE", "fraction of a copper")
  FM.eq(select(2, Store.createManual(sellFields({ quantity = 0 }), meta)), "QUANTITY", "zero quantity")
  FM.eq(select(2, Store.createManual({ listing_type = "SERVICE_OFFER" }, meta)), "SERVICE", "empty service")
  FM.eq(select(2, Store.createManual(sellFields({ listing_type = "NOPE" }), meta)), "TYPE", "type")
  local l = assert(Store.createManual(sellFields({ item_name = "Bag|cffff0000|Hx|h", description = string.rep("x", 500) }), meta))
  FM.eq(l.item_name:find("|", 1, true), nil, "escape codes cannot be typed into a name")
  FM.ok(#l.description <= ns.C.MAX_DESCRIPTION_LEN, "description is capped")
end

function T.own_chat_post_is_recognised_and_can_be_confirmed()
  local ns, frame = boot()
  local Store = ns.ListingStore
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Tester Testsson", { guid = FM.player.guid })
  FM.tick(1)
  local l = Store.own()[1]
  FM.ok(l, "own listing found by itself")
  FM.eq(l.owner_confirmed, false, "detected, not yet confirmed")
  FM.eq(l.expires_at - FM.now, 3600, "detected listings are short-lived")
  Store.confirm(l.listing_id, FM.now)
  FM.eq(l.owner_confirmed, true, "confirmed")
  FM.eq(l.expires_at - FM.now, 24 * 3600, "confirmed listings live 24 hours")
  -- posting the same thing again in chat renews it and does not overwrite what the owner confirmed
  assert(Store.edit(l.listing_id, sellFields({ price_copper = 60000, quantity = 3 }), FM.now))
  FM.now = FM.now + 100
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Tester Testsson", { guid = FM.player.guid })
  FM.tick(1)
  FM.eq(#Store.own(), 1, "still one")
  FM.eq(Store.own()[1].price_copper, 60000, "the owner's own edit is kept")
end

function T.others_cannot_be_edited_and_clear_keeps_own()
  local ns, frame = boot()
  local Store = ns.ListingStore
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "Somebody Else", { guid = "Player-1-0000FFFF" })
  FM.tick(1)
  local other = Store.all()[1]
  FM.eq(select(2, Store.edit(other.listing_id, sellFields(), FM.now)), "NOT_OWN", "edit refused")
  FM.eq(select(2, Store.setStatus(other.listing_id, "SOLD", FM.now)), "NOT_OWN", "status refused")
  assert(Store.createManual(sellFields(), ns.Events.ownMeta()))
  Store.clear()
  FM.eq(Store.count(), 1, "clearing removes what was read from chat")
  FM.eq(Store.all()[1].is_own, true, "and keeps the player's own listings")
end

-- ---------------------------------------------------------------------------------------------------
-- Posting
-- ---------------------------------------------------------------------------------------------------
function T.generated_messages_read_naturally_and_parse_back()
  local ns = boot()
  local Compose, parse = ns.Compose, ns.ChatParser.parse
  FM.itemNames = { [14046] = "Runecloth Bag" }
  local sell = ns.ListingModel.fromFields(sellFields(), ns.Events.ownMeta())
  local text = Compose.text(sell)
  FM.ok(text:find("^WTS 5x "), "starts with WTS and the amount: " .. text)
  FM.ok(text:find("|Hitem:14046", 1, true), "a real item link")
  FM.ok(text:find("5g each", 1, true), "price")
  local back = parse(text).listings[1]
  FM.eq(back.type, "SELL", "parses back: type")
  FM.eq(back.item_id, 14046, "parses back: item")
  FM.eq(back.price_copper, 50000, "parses back: price")
  FM.eq(back.quantity, 5, "parses back: quantity")
  FM.itemNames = nil
  FM.ok(Compose.text(sell):find("%[Runecloth Bag%]"), "without a link from the game, the name in brackets")

  local svc = ns.ListingModel.fromFields({ listing_type = "SERVICE_OFFER", profession = "Enchanting",
    service = "Crusader", materials_requirement = "CUSTOMER", price_copper = 100000, price_type = "FEE" },
    ns.Events.ownMeta())
  local s = Compose.text(svc)
  FM.eq(s, "LFW Enchanting - Crusader. Your mats + 10g fee. /w me!", "service message")
  local sb = parse(s).listings[1]
  FM.eq(sb.profession, "Enchanting", "service parses back")
  FM.eq(sb.price_copper, 100000, "fee parses back")
  FM.eq(sb.materials, "CUSTOMER", "materials parse back")
end

-- Both directions: whatever the addon writes for a listing, the addon reads back as the same listing.
-- This is what makes a chat post reach every other player's board intact.
function T.every_generated_message_reads_back_as_the_same_listing()
  local ns = boot()
  local Compose, parse, M = ns.Compose, ns.ChatParser.parse, ns.ListingModel
  FM.itemNames = { [14046] = "Runecloth Bag", [12359] = "Thorium Bar" }
  local cases = {
    { listing_type = "SELL", item_id = 14046, item_name = "Runecloth Bag", price_copper = 50000, price_type = "UNIT" },
    { listing_type = "SELL", item_id = 14046, item_name = "Runecloth Bag", quantity = 5, price_copper = 45050, price_type = "UNIT", negotiable = true },
    { listing_type = "SELL", item_id = 12359, item_name = "Thorium Bar", quantity = 20, price_copper = 120000, price_type = "STACK" },
    { listing_type = "SELL", item_id = 12359, item_name = "Thorium Bar", quantity = 40, price_copper = 2500000, price_type = "TOTAL" },
    { listing_type = "SELL", item_id = 14046, item_name = "Runecloth Bag" },
    { listing_type = "SELL", item_name = "Some Unknown Trinket", price_copper = 99, price_type = "UNIT" },
    { listing_type = "BUY", item_id = 12359, item_name = "Thorium Bar", quantity = 100, price_copper = 7000, price_type = "UNIT" },
    { listing_type = "BUY", item_id = 14046, item_name = "Runecloth Bag" },
    { listing_type = "TRADE", item_id = 14046, item_name = "Runecloth Bag", want_name = "Mooncloth" },
    { listing_type = "SERVICE_OFFER", profession = "Enchanting", service = "Crusader", materials_requirement = "CUSTOMER", price_copper = 100000, price_type = "FEE" },
    { listing_type = "SERVICE_OFFER", profession = "Portal", service = "Darnassus", price_copper = 20000, price_type = "FEE" },
    { listing_type = "SERVICE_OFFER", profession = "Blacksmithing", materials_requirement = "CRAFTER" },
    { listing_type = "SERVICE_REQUEST", profession = "Enchanting", service = "Fiery Weapon", materials_requirement = "CUSTOMER", price_copper = 50000, price_type = "FEE" },
    { listing_type = "SERVICE_REQUEST", profession = "Lockpicking" },
    { listing_type = "SERVICE_REQUEST", profession = "Summon", price_copper = 30000, price_type = "FEE" },
  }
  for i, fields in ipairs(cases) do
    local l = M.fromFields(fields, ns.Events.ownMeta())
    local text = Compose.text(l)
    local result = parse(text)
    local what = "case " .. i .. " [" .. text:gsub("|", "/") .. "]"
    FM.eq(#result.listings, 1, what .. ": one listing")
    local back = result.listings[1]
    FM.eq(back.type, l.listing_type, what .. ": type")
    FM.eq(back.price_copper, l.price_copper, what .. ": price")
    if l.price_copper and l.price_type ~= "FEE" then FM.eq(back.price_type, l.price_type, what .. ": price type") end
    FM.eq(back.quantity, l.quantity, what .. ": quantity")
    FM.eq(back.negotiable, l.negotiable, what .. ": negotiable")
    if M.isService(l) then
      FM.eq(back.profession, l.profession, what .. ": profession")
      FM.eq(back.materials, l.materials_requirement or "UNKNOWN", what .. ": materials")
    else
      FM.eq(back.item_id, l.item_id, what .. ": item id")
      if not l.item_id then FM.eq(back.item_name:lower(), l.item_name:lower(), what .. ": item name") end
      FM.eq(back.want_name, l.want_name, what .. ": wanted in return")
    end
  end
end

function T.posting_is_one_click_one_message_with_limits()
  local ns = boot()
  local Compose = ns.Compose
  local channels = Compose.channels()
  FM.ok(channels[1].name:find("Trade"), "Trade is offered first")
  FM.eq(select(2, Compose.post("", channels[1], FM.now)), "EMPTY", "empty")
  FM.eq(select(2, Compose.post(string.rep("x", 256), channels[1], FM.now)), "TOO_LONG", "too long")
  FM.eq(select(2, Compose.post("WTS x", nil, FM.now)), "NO_CHANNEL", "no channel")
  FM.eq(Compose.post("WTS " .. link(1, "A") .. " 5g", channels[1], FM.now), true, "posted")
  FM.eq(#FM.posted, 1, "exactly one message")
  FM.eq(FM.posted[1].chatType, "CHANNEL", "to the channel")
  FM.eq(FM.posted[1].target, 2, "the chosen channel")
  FM.eq(select(2, Compose.post("WTS again", channels[1], FM.now + 5)), "WAIT", "not twice in a row")
  FM.eq(#FM.posted, 1, "still one")
  FM.eq(Compose.post("WTS again", channels[1], FM.now + 21), true, "after the pause")
  local long = "WTS " .. link(1, string.rep("N", 40)) .. string.rep(" x", 100)
  FM.ok(Compose.visibleLength(long) < #long, "a link counts as its visible text")
end

function T.market_channel_can_be_joined_and_is_read()
  local ns, frame = boot()
  FM.eq(ns.Compose.marketChannelId(), nil, "not joined")
  FM.eq(ns.Compose.joinMarketChannel(), true, "joined")
  FM.eq(ns.Compose.marketChannelId(), 5, "channel id")
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "Somebody", { zoneChannelID = 0, channel = "ForeverMarket" })
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 1, "listings in the market channel are read")
  ns.Compose.leaveMarketChannel()
  FM.eq(ns.Compose.marketChannelId(), nil, "left")
end

-- ---------------------------------------------------------------------------------------------------
-- Addon-to-addon sharing, two players
-- ---------------------------------------------------------------------------------------------------
-- The id under which B keeps a listing that Alice announced.
local function rid(who, id)
  return who.ns.ListingModel.remoteId("Alice Anders", id)
end

local function pair()
  local a = { player = ALICE }
  a.ns, a.frame = boot(ALICE)
  a.db = ForeverMarketplaceDB
  local b = { player = BOB }
  FM.tickers = {}
  b.ns, b.frame = FM.boot(nil)
  b.db = ForeverMarketplaceDB
  local wire = { log = {}, lossy = false }
  local function connect(from, to)
    from.ns.CommunitySync.transport = {
      distributions = function() return { "GUILD" } end,
      register = function() end,
      send = function(line, dist)
        wire.log[#wire.log + 1] = { from = from.player.first, line = line }
        if wire.lossy then return true end           -- "sent", but nobody receives it
        local saved = FM.player
        FM.player = to.player
        to.ns.CommunitySync.receive("FMKT", line, dist, from.player.first .. " " .. from.player.last, FM.now)
        FM.player = saved
        return true
      end,
    }
  end
  connect(a, b)
  connect(b, a)
  local clock = 0
  local function pumpAll()
    for _ = 1, 3 do
      for _, who in ipairs({ a, b }) do
        clock = clock + 100                      -- time passes, so the outgoing pace never holds a test up
        FM.player = who.player
        who.ns.CommunitySync.pump(FM.now + clock)
      end
    end
  end
  local function as(who, fn)
    FM.player = who.player
    local r = fn(who.ns)
    pumpAll()
    FM.player = who.player
    return r
  end
  local function enable(who)
    as(who, function(ns)
      who.db.config.share = true
      ns.CommunitySync.apply(FM.now)
    end)
  end
  return a, b, wire, as, enable
end

function T.sharing_is_off_until_turned_on()
  local a, b, wire, as = pair()
  as(a, function(ns) assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())) end)
  FM.eq(#wire.log, 0, "nothing is sent while sharing is off")
  FM.eq(b.ns.ListingStore.count(), 0, "nothing arrives")
  FM.eq(a.ns.CommunitySync.mode(FM.now), "LOCAL", "mode")
end

function T.own_listing_reaches_the_other_player_and_follows_changes()
  local a, b, wire, as, enable = pair()
  enable(a)
  enable(b)
  FM.eq(a.ns.CommunitySync.mode(FM.now), "COMMUNITY", "A has heard B")
  FM.eq(b.ns.CommunitySync.mode(FM.now), "COMMUNITY", "B has heard A")

  local id = as(a, function(ns)
    return assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())).listing_id
  end)
  local got = b.ns.ListingStore.get(rid(b, id))
  FM.ok(got, "B has A's listing")
  FM.eq(got.origin, "SYNC", "marked as received from the owner's addon")
  FM.eq(got.seller_character_name, "Alice Anders", "the poster is the sender the game reported")
  FM.eq(got.price_copper, 50000, "price")
  FM.eq(got.item_id, 14046, "item")
  FM.eq(got.is_own, false, "not B's own")

  as(a, function(ns) assert(ns.ListingStore.edit(id, sellFields({ price_copper = 45000 }), FM.now)) end)
  FM.eq(b.ns.ListingStore.get(rid(b, id)).price_copper, 45000, "the update arrives")
  FM.eq(b.ns.ListingStore.get(rid(b, id)).revision, 2, "with its revision")

  as(a, function(ns) ns.ListingStore.setStatus(id, "RESERVED", FM.now) end)
  FM.eq(b.ns.ListingStore.get(rid(b, id)).status, "RESERVED", "status change arrives")

  as(a, function(ns) ns.ListingStore.setStatus(id, "SOLD", FM.now) end)
  FM.eq(b.ns.ListingStore.get(rid(b, id)), nil, "a sold listing is removed for others")
  FM.ok(b.ns.ListingStore.tombstone(rid(b, id)), "and cannot return from old data")
end

function T.deleted_listing_does_not_come_back_from_an_old_message()
  local a, b, wire, as, enable = pair()
  enable(a)
  enable(b)
  local id = as(a, function(ns)
    return assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())).listing_id
  end)
  local oldLine
  for _, m in ipairs(wire.log) do
    if m.from == "Alice" and m.line:find("^1%^L%^") then oldLine = m.line end
  end
  FM.ok(oldLine, "the create message was seen on the wire")
  as(a, function(ns) ns.ListingStore.setStatus(id, "DELETED", FM.now) end)
  FM.eq(b.ns.ListingStore.get(rid(b, id)), nil, "deleted at B")
  -- the old create message arrives again, late, under a new message id
  FM.player = BOB
  local replay = oldLine:gsub("^1%^L%^[%w]+", "1^L^zz99")
  b.ns.CommunitySync.receive("FMKT", replay, "GUILD", "Alice Anders", FM.now + 5)
  FM.eq(b.ns.ListingStore.get(rid(b, id)), nil, "it stays deleted")
end

function T.nobody_can_change_somebody_elses_listing()
  local a, b, wire, as, enable = pair()
  enable(a)
  enable(b)
  local id = as(a, function(ns)
    return assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())).listing_id
  end)
  FM.player = BOB
  local Pr, Sync, Store = b.ns.Protocol, b.ns.CommunitySync, b.ns.ListingStore
  local forged = { listing_id = id, revision = 9, listing_type = "SELL", status = "ACTIVE", item_name = "Runecloth Bag",
    item_id = 14046, price_copper = 1, price_type = "UNIT", expires_at = FM.now + 600 }
  Sync.receive("FMKT", Pr.listing("evil1", forged, FM.now), "GUILD", "Mallory Mean", FM.now)
  FM.eq(Store.get(rid(b, id)).price_copper, 50000, "a third player's update is ignored")
  Sync.receive("FMKT", Pr.delete("evil2", id, 99), "GUILD", "Mallory Mean", FM.now)
  FM.ok(Store.get(rid(b, id)), "a third player's delete is ignored")
  FM.eq(Store.get(rid(b, id)).seller_character_name, "Alice Anders", "her listing is still hers")
  -- the same id from another player was that player's own, separate listing, and their delete removed only it
  FM.eq(Store.count(), 1, "only her listing is left")
  FM.eq(Store.tombstone(rid(b, id)), nil, "and no tombstone was planted on hers")
  Sync.receive("FMKT", Pr.listing("x1", forged, FM.now), "WHISPER", "Alice Anders", FM.now)
  FM.eq(Store.get(rid(b, id)).price_copper, 50000, "messages from unexpected distributions are ignored")
end

function T.sent_without_reception_is_not_community_mode()
  local a, b, wire, as, enable = pair()
  wire.lossy = true
  enable(a)
  as(a, function(ns) assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())) end)
  FM.ok(a.ns.CommunitySync.stats.sent > 0, "the game accepted the messages")
  FM.eq(b.ns.ListingStore.count(), 0, "but nothing arrived")
  FM.eq(a.ns.CommunitySync.mode(FM.now), "LOCAL", "so the mode stays LOCAL: sending is not proof of anything")
end

function T.late_joiner_gets_the_live_listings_on_request()
  local a, b, wire, as, enable = pair()
  as(b, function(ns)                          -- B has everything between addons turned off
    b.db.config.relay = false
    ns.CommunitySync.apply(FM.now)
  end)
  enable(a)
  local id = as(a, function(ns)
    return assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())).listing_id
  end)
  FM.eq(b.ns.ListingStore.get(rid(b, id)), nil, "B was not listening yet")
  FM.now = FM.now + 400
  enable(b)                                   -- B says hello and asks
  as(a, function() end)                       -- A's answer goes out
  FM.ok(b.ns.ListingStore.get(rid(b, id)), "B received A's live listing")
end

function T.chat_copy_and_shared_copy_of_one_listing_become_one()
  local a, b, wire, as, enable = pair()
  enable(a)
  enable(b)
  FM.player = BOB
  FM.chat(b.frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Alice Anders", { guid = ALICE.guid })
  for _, t in ipairs(FM.tickers) do t.fn() end
  FM.eq(b.ns.ListingStore.count(), 1, "read from chat")
  as(a, function(ns) assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())) end)
  FM.eq(#b.ns.ListingStore.query({}, "newest", FM.now), 1, "one listing, not two")
  FM.eq(b.ns.ListingStore.query({}, "newest", FM.now)[1].origin, "SYNC", "the owner's own version wins")
end

function T.a_flood_and_garbage_are_dropped()
  local a, b, wire, as, enable = pair()
  enable(b)
  FM.player = BOB
  local Sync = b.ns.CommunitySync
  for i = 1, 200 do
    Sync.receive("FMKT", "1^H^f" .. i .. "^0.2.0", "GUILD", "Flood Fred", FM.now)
  end
  FM.ok((Sync.stats.reasons.FLOOD or 0) > 100, "most of a flood is dropped")
  local garbage = { "", "1", "1^L^a", "1^L^a^^^^", "9^L^a^b", "1^Z^a", string.rep("^", 250), "1^L^id^x^1^S^A^^^0^^^^0^^60^^^^^",
    "1^L^id^x^1^S^A^-5^^0^^^^0^^60^Name^^^^", "1^L^id^x^999999999999999^S^A^^^0^^^^0^^60^Name^^^^",
    "1^L^id^x^1^S^A^^^0^1e9^^U^0^^60^Name^^^^", "1^D^id^^", "1^L^id^%00%0A^1^S^A^^^0^^^^0^^60^N^^^^" }
  for i, line in ipairs(garbage) do
    Sync.receive("FMKT", line, "GUILD", "Garbage Gus " .. i, FM.now + 20)
  end
  FM.eq(b.ns.Log.count, 0, "no errors: " .. tostring(b.ns.Log.last[1]))
  for _, l in ipairs(b.ns.ListingStore.all()) do
    FM.ok(b.ns.ListingModel.validate(l), "anything stored is valid")
  end
end

function T.one_sender_cannot_fill_the_list()
  local a, b, wire, as, enable = pair()
  enable(b)
  FM.player = BOB
  local Pr, Sync, Store = b.ns.Protocol, b.ns.CommunitySync, b.ns.ListingStore
  for i = 1, 120 do
    local l = { listing_id = "spam-" .. i, revision = 1, listing_type = "SELL", status = "ACTIVE",
      item_name = "Spam " .. i, price_copper = 100, price_type = "UNIT", expires_at = FM.now + 600 }
    -- spread over time, so this is the per-player cap at work and not the flood limit
    Sync.receive("FMKT", Pr.listing("s" .. i, l, FM.now), "GUILD", "Spam Sam", FM.now + i * 20)
  end
  FM.eq(Store.count(), b.ns.C.MAX_SHARED_PER_PLAYER, "capped per player")
  FM.ok((Sync.stats.reasons.TOO_MANY or 0) > 0, "the rest is counted as rejected")
end

function T.protocol_round_trip_and_length()
  local ns = boot()
  local Pr, M = ns.Protocol, ns.ListingModel
  local l = M.fromFields({ listing_type = "SERVICE_OFFER", profession = "Enchanting", service = "Crusader ^ 100% | best",
    materials_requirement = "CUSTOMER", price_copper = 100000, price_type = "FEE", negotiable = true,
    description = "Weekends only" }, ns.Events.ownMeta())
  l.expires_at = FM.now + 500
  local line = Pr.listing("a1", l, FM.now)
  FM.ok(#line <= 255, "fits in one message")
  local msg = assert(Pr.decode(line))
  local r = msg.record
  FM.eq(r.listing_id, l.listing_id, "id")
  FM.eq(r.service, "Crusader ^ 100%   best", "text with separators survives; the pipe is removed")
  FM.eq(r.price_copper, 100000, "price")
  FM.eq(r.price_type, "FEE", "price type")
  FM.eq(r.materials_requirement, "CUSTOMER", "materials")
  FM.eq(r.negotiable, true, "negotiable")
  FM.eq(r.expires_in, 500, "lifetime as seconds from now")
  FM.eq(r.description, "Weekends only", "description")
  local long = M.fromFields(sellFields({ item_name = string.rep("N", 80), description = string.rep("d", 120),
    want_name = string.rep("w", 80) }), ns.Events.ownMeta())
  long.listing_type, long.service, long.profession = "TRADE", string.rep("s", 80), "Leatherworking"
  FM.ok(#Pr.listing("a2", long, FM.now) <= 255, "long texts are shortened to fit")
  FM.eq(select(2, Pr.decode("2^L^a^x")), "NEWER", "a newer protocol is ignored, not an error")
end

-- ---------------------------------------------------------------------------------------------------
-- Watches
-- ---------------------------------------------------------------------------------------------------
function T.watch_raises_one_notice_for_a_matching_listing()
  local ns, frame = boot()
  local W = ns.Watchlist
  local hits = {}
  ns.Bus.on("WATCH_HIT", function(l, watches, favorite) hits[#hits + 1] = { l = l, watches = watches, favorite = favorite } end)
  local w = assert(W.add({ kind = "item", item_id = 12363, name = "Arcane Crystal", types = "SELL", max_price = 150000 }, FM.now))
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " 18g", "Seller A")
  FM.tick(1)
  FM.eq(#hits, 0, "18g is above the limit")
  FM.chat(frame, "WTB " .. link(12363, "Arcane Crystal") .. " 10g", "Buyer B")
  FM.tick(1)
  FM.eq(#hits, 0, "a buy request does not match a watch for sellers")
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal"), "Seller C")
  FM.tick(1)
  FM.eq(#hits, 0, "no stated price cannot meet a price limit")
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " 14g", "Seller D")
  FM.tick(1)
  FM.eq(#hits, 1, "14g matches")
  FM.eq(hits[1].watches[1].id, w.id, "which watch")
  FM.now = FM.now + 10
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " 14g", "Seller D")
  FM.tick(1)
  FM.eq(#hits, 1, "a repost raises nothing")
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " 13g", "Seller E")
  FM.tick(1)
  FM.eq(#hits, 1, "a second match within the cooldown raises no second notice")
  FM.eq(w.hits, 2, "but it is counted")
  FM.now = FM.now + 61
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " 12g", "Seller F")
  FM.tick(1)
  FM.eq(#hits, 2, "after the cooldown, a notice again")
  FM.eq(#ns.ListingStore.query(W.filter(w), "newest", FM.now), 3, "the watch can be shown as a list")
  FM.eq(#FM.whispers, 0, "a watch never whispers anybody")
end

function T.watch_kinds_and_limits()
  local ns, frame = boot()
  local W = ns.Watchlist
  assert(W.add({ kind = "text", text = "lotus" }, FM.now))
  assert(W.add({ kind = "profession", text = "Enchanting", types = "SELL" }, FM.now))
  assert(W.add({ kind = "seller", text = "Good-Seller" }, FM.now))
  FM.eq(#W.all(), 3, "three watches")
  assert(W.add({ kind = "text", text = "LOTUS", max_price = 500000 }, FM.now))
  FM.eq(#W.all(), 3, "the same watch again only updates it")
  FM.eq(W.all()[1].max_price, 500000, "updated limit")
  FM.eq(select(2, W.add({ kind = "text", text = "   " }, FM.now)), "EMPTY", "empty")
  local hits = 0
  ns.Bus.on("WATCH_HIT", function() hits = hits + 1 end)
  FM.chat(frame, "LFW enchanting crusader your mats", "Chanter One")
  FM.chat(frame, "LF enchanter for crusader", "Needs One")
  FM.chat(frame, "WTS " .. link(5, "Thing") .. " 1g", "Good Seller")
  FM.tick(1)
  FM.eq(hits, 2, "the offered service and the watched seller; the request for an enchanter is not an offer")
  for i = 1, 100 do W.add({ kind = "text", text = "w" .. i }, FM.now) end
  FM.eq(#W.all(), W.MAX, "bounded")
  FM.eq(W.remove(W.all()[1].id), true, "remove")
end

-- ---------------------------------------------------------------------------------------------------
-- Personal reviews, favourites, trade history
-- ---------------------------------------------------------------------------------------------------
function T.reviews_are_personal_and_local()
  local ns, frame = boot()
  local R = ns.Reviews
  FM.eq(R.setStars("Good Seller", 5, FM.now), true, "rate")
  FM.eq(R.setStars("Good Seller", 9, FM.now), false, "out of range")
  R.setNote("Good Seller", "Fast and friendly.|cffff0000", FM.now)
  FM.eq(R.get("good-seller").stars, 5, "found whatever way the name is written")
  FM.eq(R.get("Good Seller").note:find("|", 1, true), nil, "no escape codes in a note")
  FM.eq(R.toggleFavorite("Good Seller", FM.now), true, "favourite on")
  local hits = {}
  ns.Bus.on("WATCH_HIT", function(l, watches, favorite) hits[#hits + 1] = favorite end)
  FM.chat(frame, "WTS " .. link(5, "Thing") .. " 1g", "Good Seller")
  FM.tick(1)
  FM.eq(hits[1], true, "a favourite seller's new listing raises a notice")
  R.setStars("Good Seller", nil, FM.now)
  R.setNote("Good Seller", "", FM.now)
  FM.eq(R.toggleFavorite("Good Seller", FM.now), false, "favourite off")
  FM.eq(R.get("Good Seller"), nil, "an entry with nothing in it is forgotten")
  FM.eq(#FM.posted, 0, "nothing about a review is ever sent anywhere")
end

function T.trade_is_recorded_only_when_the_game_says_complete()
  local ns, frame = boot()
  local Tr = ns.TradeLog
  local function ev(...) frame._scripts.OnEvent(frame, ...) end
  FM.tradePartner = "Trade Partner"
  FM.tradeGave, FM.tradeGot = { { "Runecloth Bag", 2 } }, {}
  FM.tradeGaveMoney, FM.tradeGotMoney = 0, 100000
  ev("TRADE_SHOW")
  ev("TRADE_ACCEPT_UPDATE", 1, 0)
  ev("TRADE_CLOSED")
  FM.eq(#Tr.all(), 0, "a closed window alone is not a trade")
  ev("TRADE_SHOW")
  ev("TRADE_MONEY_CHANGED")
  ev("TRADE_ACCEPT_UPDATE", 1, 1)
  ev("UI_INFO_MESSAGE", 1, "Something else happened.")
  FM.eq(#Tr.all(), 0, "another message is not a trade")
  ev("UI_INFO_MESSAGE", 1, ERR_TRADE_COMPLETE)
  FM.eq(#Tr.all(), 1, "recorded")
  local t = Tr.all()[1]
  FM.eq(t.partner, "Trade Partner", "partner")
  FM.eq(t.gave[1].name, "Runecloth Bag", "gave")
  FM.eq(t.gave[1].count, 2, "count")
  FM.eq(t.gotMoney, 100000, "got")
  FM.eq(ns.Reviews.get("Trade Partner").trades, 1, "counted for that player")
  FM.eq(Tr.describe(t, ns.Compose.money, ns.L), "Gave 2x Runecloth Bag. Got 10g.", "one line")
  ev("UI_INFO_MESSAGE", 1, ERR_TRADE_COMPLETE)
  FM.eq(#Tr.all(), 1, "a second 'complete' without a window records nothing")
end

-- ---------------------------------------------------------------------------------------------------
-- Price statistics
-- ---------------------------------------------------------------------------------------------------
-- What went on in trade chat, kept without who said it: one row a listing, a fixed set of keys.
function T.activity_rows_say_what_was_listed_and_never_by_whom()
  local ns, frame = boot()
  local A = ns.Activity
  local CRUSADER = "|cffffd000|Henchant:20034|h[Enchanting: Enchant Weapon - Crusader]|h|r"
  FM.chat(frame, "WTS 20x " .. link(12359, "Thorium Bar") .. " 12g/stack", "Seller One")
  FM.chat(frame, "WTB " .. link(12363, "Arcane Crystal") .. " 12g", "Buyer Two")
  FM.chat(frame, "LFW " .. CRUSADER .. " your mats, tips welcome", "Chanter Three")
  FM.chat(frame, "LF portal to Darnassus 1g", "Traveller Four")
  FM.chat(frame, "WTS some old junk i found", "Vague Five")
  FM.tick(2)
  local rows = ForeverMarketplaceDB.activity
  local allowed = { t = 1, y = 1, i = 1, q = 1, p = 1, u = 1, pr = 1, sp = 1, w = 1, m = 1, f = 1, r = 1 }
  local byKind = {}
  for _, row in ipairs(rows) do
    byKind[row.y] = row
    for key, value in pairs(row) do
      FM.ok(allowed[key], "only the listed keys in a row, found " .. tostring(key))
      FM.ok(type(value) == "number" or type(value) == "string", "plain values")
      if type(value) == "string" then
        for _, word in ipairs({ "Seller", "Buyer", "Chanter", "Traveller", "Vague", "Player-", "WTS", "Darnassus", "mats" }) do
          FM.ok(not value:find(word, 1, true), "no name, id or text of the message: " .. value)
        end
      end
    end
    FM.ok(row.f == "alliance" or row.f == "horde", "the side")
  end
  FM.eq(#rows, 4, "four rows: a line with nothing that has an id or a craft key writes none")
  FM.eq(byKind.S.i, 12359, "what is sold")
  FM.eq(byKind.S.p, 120000, "its price")
  FM.eq(byKind.S.u, "s", "per stack")
  FM.eq(byKind.B.i, 12363, "what is wanted")
  FM.eq(byKind.B.u, nil, "what the price is for was not said")
  FM.eq(byKind.O.pr, "Enchanting", "the craft offered, as its key")
  FM.eq(byKind.O.m, "c", "the customer's materials")
  FM.eq(byKind.O.p, nil, "tips are no price")
  FM.eq(byKind.R.pr, "Portal", "the service asked for")
  FM.eq(byKind.R.p, 10000, "and what is paid")
  -- the same poster, the same thing: no second row within half an hour, one after it
  FM.now = FM.now + 600
  FM.chat(frame, "WTB " .. link(12363, "Arcane Crystal") .. " 12g", "Buyer Two")
  FM.tick(2)
  FM.eq(#rows, 4, "said again ten minutes later: the same row")
  FM.chat(frame, "WTB " .. link(12363, "Arcane Crystal") .. " 14g", "Buyer Two")
  FM.tick(2)
  FM.eq(#rows, 5, "a new price is a new row")
  FM.now = FM.now + 1900
  FM.chat(frame, "WTB " .. link(12363, "Arcane Crystal") .. " 14g", "Buyer Two")
  FM.tick(2)
  FM.eq(#rows, 6, "and again after more than half an hour")
  -- passed on by another addon twenty minutes after it was said: the row is dated when it was said
  local before = #rows
  A.observe({ origin = "CHAT", parser_confidence = 1, listing_type = "SELL", item_id = 777, seller_key = "n:late",
    faction = "Alliance", relayed_by = "Somebody Else", last_seen_at = FM.now - 1200 }, FM.now)
  FM.eq(#rows, before + 1, "a passed-on line is a row")
  FM.eq(rows[#rows].t, FM.now - 1200, "dated when it was said")
  A.observe({ origin = "CHAT", parser_confidence = 1, listing_type = "SELL", item_id = 777, seller_key = "n:late",
    faction = "Alliance" }, FM.now)
  FM.eq(#rows, before + 1, "heard directly as well, within half an hour of that: the same row")
  A.observe({ origin = "CHAT", parser_confidence = 1, listing_type = "SELL", item_id = 778, seller_key = "n:late",
    faction = "Alliance", relayed_by = "Somebody Else", last_seen_at = FM.now - 9 * 3600 }, FM.now)
  FM.eq(rows[#rows].t, FM.now, "a time that far back is not believed")
  -- two recipes named: no recipe id, never the first of them
  local two = A.rowFor({ listing_type = "SERVICE_OFFER", profession = "Enchanting", spell_id = 20034 }, FM.now, false)
  FM.eq(two.sp, nil, "no pick between two recipes")
  rows[#rows], rows[#rows - 1] = nil, nil
  -- listings typed into the addon are not chat
  assert(ns.ListingStore.createManual({ listing_type = "SELL", item_name = "Mooncloth", item_id = 14342,
    price_copper = 200000, price_type = "UNIT" }, ns.Events.ownMeta()))
  FM.eq(#rows, 6, "a listing made in the addon writes no row")
  local c = A.counts(FM.now, 24 * 3600)
  FM.eq(c.B, 3, "counted by kind")
  -- a file somebody edited: other keys, unknown crafts and broken rows do not survive loading
  rows[1].name, rows[1].msg, rows[2].pr = "Seller One", "WTS ...", "Seller One's shop"
  rows[#rows + 1] = { t = FM.now, y = "X", i = 5 }
  rows[#rows + 1] = "junk"
  rows[#rows + 1] = { t = FM.now - 20 * 24 * 3600, y = "S", i = 5 }
  A.attach(rows, FM.now)
  FM.eq(#rows, 6, "a wrong kind, a broken row and one older than fourteen days are gone")
  for _, row in ipairs(rows) do
    FM.eq(row.name, nil, "no name")
    FM.eq(row.msg, nil, "no message")
    FM.ok(row.pr == nil or A.CRAFTS[row.pr], "only craft keys from the fixed list")
  end
  -- never more than the cap
  for n = 1, A.MAX_ROWS + 300 do
    A.observe({ origin = "CHAT", parser_confidence = 1, listing_type = "SELL", item_id = n, seller_key = "n:x" .. n,
      faction = "Alliance" }, FM.now)
  end
  FM.ok(#rows <= A.MAX_ROWS + 100, "the oldest rows make room, got " .. #rows)
end

-- The saved price rows are a format others may read for a long time: five keys, never who said it.
function T.a_price_row_holds_its_five_keys_and_nothing_about_players()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " 18g", "Seller One")
  FM.chat(frame, "WTB " .. link(12363, "Arcane Crystal") .. " 12g", "Buyer Two")
  FM.tick(2)
  local rows = ForeverMarketplaceDB.prices[12363]
  FM.eq(#rows, 2, "two rows")
  local allowed = { t = true, p = true, k = true, f = true, r = true }
  for _, row in ipairs(rows) do
    for key, value in pairs(row) do
      FM.ok(allowed[key], "only t, p, k, f, r in a row, found " .. tostring(key))
      FM.ok(type(value) ~= "table", "plain values")
      if type(value) == "string" then
        FM.ok(not value:find("Seller", 1, true) and not value:find("Buyer", 1, true) and not value:find("Player-", 1, true),
          "no name or player id")
      end
    end
    FM.ok(row.f == "alliance" or row.f == "horde", "the side of the character that heard it")
    FM.ok(row.r == nil or (type(row.r) == "string" and row.r ~= "unknown"), "the ruleset, or nothing when unknown")
    FM.eq(row.p % 1, 0, "whole copper")
  end
  -- a file somebody edited: extra keys are dropped when it is loaded
  rows[1].name, rows[1].msg = "Seller One", "WTS ..."
  ns.PriceHistory.attach(ForeverMarketplaceDB.prices)
  FM.eq(rows[1].name, nil, "a name in a row does not survive loading")
  FM.eq(rows[1].msg, nil, "nor a message")
  FM.eq(ns.PriceHistory.summary(12363, "S", FM.now).n, 1, "and the prices still count")
end

function T.asking_prices_are_collected_per_item()
  local ns, frame = boot()
  local H = ns.PriceHistory
  local prices = { 180000, 150000, 200000, 160000, 170000 }
  for i, p in ipairs(prices) do
    FM.now = FM.now + 3600
    FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " " .. (p / 10000) .. "g", "Seller " .. i)
    FM.tick(1)
  end
  FM.chat(frame, "WTB " .. link(12363, "Arcane Crystal") .. " 12g", "Buyer")
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " 300g/stack", "Stacker")
  FM.chat(frame, "WTS 5x " .. link(12363, "Arcane Crystal") .. " 80g", "Lot Seller")
  FM.chat(frame, "WTS " .. link(12363, "Arcane Crystal") .. " " .. link(1, "Other") .. " 9g", "Unclear")
  FM.tick(2)
  local s = H.summary(12363, "S", FM.now)
  FM.eq(s.n, 5, "five asking prices: per stack, for a lot of five and unclear ones are left out")
  FM.eq(s.median, 170000, "median")
  FM.eq(s.low, 150000, "lowest")
  FM.eq(s.high, 200000, "highest")
  FM.eq(H.summary(12363, "B", FM.now).n, 1, "offers by buyers are kept apart")
  FM.eq(H.summary(99, "S", FM.now), nil, "nothing known")
  local cheap = { item_id = 12363, price_copper = 120000, listing_type = "SELL" }
  FM.eq(H.compare(cheap, FM.now), "LOW", "clearly under what is usually asked")
  FM.eq(H.compare({ item_id = 12363, price_copper = 172000, listing_type = "SELL" }, FM.now), "TYPICAL", "typical")
  FM.eq(H.compare({ item_id = 12363, price_copper = 250000, listing_type = "SELL" }, FM.now), "HIGH", "high")
  FM.eq(H.compare({ item_id = 12363, price_copper = 100000, listing_type = "BUY" }, FM.now), nil, "too little to compare")
  FM.now = FM.now + 31 * 24 * 3600
  FM.eq(H.summary(12363, "S", FM.now), nil, "old prices are not counted")
end

function T.repeating_the_same_price_is_one_observation()
  local ns, frame = boot()
  for i = 1, 5 do
    FM.now = FM.now + 120
    FM.chat(frame, "WTS " .. link(7, "Spam Item") .. " 5g", "Seller " .. i)
    FM.tick(1)
  end
  FM.eq(ns.PriceHistory.summary(7, "S", FM.now).n, 1, "one price said five times in ten minutes is one observation")
end

-- ---------------------------------------------------------------------------------------------------
-- The rest of the plan: data model fields, cancel, sorting, price trend, whisper check
-- ---------------------------------------------------------------------------------------------------
function T.data_model_fields_from_the_plan_are_present()
  local ns, frame = boot()
  FM.chat(frame, "WTS 3x " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One", { guid = "Player-1-00000009" })
  FM.tick(1)
  local l = ns.ListingStore.all()[1]
  for _, field in ipairs({ "listing_id", "schema_version", "revision", "origin", "source_channel", "listing_type",
    "category", "ruleset", "faction", "seller_character_name", "seller_character_guid", "seller_identity_status",
    "item_id", "item_link", "item_name", "quantity", "price_copper", "price_type", "negotiable", "original_message",
    "created_at", "updated_at", "last_seen_at", "expires_at", "status", "parser_confidence", "owner_confirmed",
    "sync_status" }) do
    FM.ok(l[field] ~= nil, "field " .. field)
  end
  FM.eq(l.sync_status, "LOCAL", "sync status of a listing read from chat")
  FM.eq(type(l.price_copper) == "number" and l.price_copper % 1, 0, "prices are whole copper")
end

function T.cancel_goes_to_the_archive_and_is_withdrawn_for_others()
  local a, b, wire, as, enable = pair()
  enable(a)
  enable(b)
  local id = as(a, function(ns)
    return assert(ns.ListingStore.createManual(sellFields(), ns.Events.ownMeta())).listing_id
  end)
  FM.eq(a.ns.ListingStore.get(id).sync_status, "SHARED", "an announced own listing is marked as shared")
  FM.eq(b.ns.ListingStore.get(rid(b, id)).sync_status, "RECEIVED", "and as received at the other end")
  as(a, function(ns) FM.eq(ns.ListingStore.setStatus(id, "CANCELLED", FM.now), true, "cancel") end)
  FM.eq(a.ns.MyListings.groupOf(a.ns.ListingStore.get(id), FM.now), "archive", "kept in the owner's archive")
  FM.eq(b.ns.ListingStore.get(rid(b, id)), nil, "gone for others")
end

function T.sorting_by_relevance_and_by_own_rating()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(1, "Greater Arcane Elixir") .. " 9g", "Low Rated")
  FM.chat(frame, "WTS " .. link(2, "Arcane Crystal") .. " 18g", "Top Rated")
  FM.chat(frame, "WTS " .. link(3, "Arcane Crystal Shard"), "Nobody")
  FM.tick(1)
  local Store = ns.ListingStore
  local best = Store.query({ search = "arcane crystal" }, "relevance", FM.now)
  FM.eq(#best, 2, "both words must match")
  FM.eq(best[1].item_name, "Arcane Crystal", "the exact name comes first")
  ns.Reviews.setStars("Top Rated", 5, FM.now)
  ns.Reviews.setStars("Low Rated", 2, FM.now)
  local rate = function(name) local p = ns.Reviews.get(name) return p and p.stars or nil end
  local byRating = Store.query({ rate = rate }, "rating", FM.now)
  FM.eq(byRating[1].seller_character_name, "Top Rated", "best rated first")
  FM.eq(byRating[3].seller_character_name, "Nobody", "unrated last")
end

function T.price_summary_has_average_latest_and_trend()
  local ns, frame = boot()
  local H = ns.PriceHistory
  local day = 24 * 3600
  for i, g in ipairs({ 10, 10, 12, 10 }) do            -- older than a week
    H.observe({ item_id = 5, price_copper = g * 10000, price_type = "UNIT", listing_type = "SELL" }, FM.now + i * 3600)
  end
  FM.now = FM.now + 10 * day
  for i, g in ipairs({ 14, 15, 16 }) do                -- the last week: clearly higher
    H.observe({ item_id = 5, price_copper = g * 10000, price_type = "UNIT", listing_type = "SELL" }, FM.now + i * 3600)
  end
  FM.now = FM.now + day
  local s = H.summary(5, "S", FM.now)
  FM.eq(s.n, 7, "seven asking prices")
  FM.eq(s.average, math.floor((10 + 10 + 12 + 10 + 14 + 15 + 16) * 10000 / 7 + 0.5), "average")
  FM.eq(s.latestPrice, 160000, "latest")
  FM.eq(s.recentN, 3, "three in the last week")
  FM.eq(s.recentMedian, 150000, "middle of the last week")
  FM.ok(s.recentMedian > s.median * 1.1, "which is a rising price")
  local l = { item_id = 5, price_copper = 160000, price_type = "UNIT", listing_type = "SELL" }
  FM.ok(ns.ListingDetails.priceLine(l, FM.now):find("rising", 1, true), "and the details say so")
end

function T.details_show_total_and_per_item_price()
  local ns = boot()
  local function has(l, needle)
    for _, line in ipairs(ns.ListingDetails.lines(l, FM.now)) do
      if line[1]:find(needle, 1, true) then return true end
    end
    return false
  end
  local each = ns.ListingModel.fromFields(sellFields({ quantity = 5, price_copper = 50000, price_type = "UNIT" }), ns.Events.ownMeta())
  FM.ok(has(each, "All of it: 25"), "5 x 5g each = 25g for all of it")
  local lot = ns.ListingModel.fromFields(sellFields({ quantity = 4, price_copper = 100000, price_type = "TOTAL" }), ns.Events.ownMeta())
  FM.ok(has(lot, "Per item: 2"), "10g for 4 = 2g 50s per item")
  local stack = ns.ListingModel.fromFields(sellFields({ quantity = 4, price_copper = 100000, price_type = "STACK" }), ns.Events.ownMeta())
  FM.eq(has(stack, "All of it"), false, "a price per stack is not multiplied: the stack size is not known")
end

function T.whisper_check_reports_offline_and_wrong_faction()
  local ns, frame = boot()
  local asked
  C_ChatInfo.RequestCanLocalWhisperTarget = function(guid) asked = guid end
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "Away Player", { guid = "Player-1-00000077" })
  FM.tick(1)
  ns.ListingDetails.openWhisper(ns.ListingStore.all()[1])
  FM.eq(asked, "Player-1-00000077", "the game is asked about that player")
  frame._scripts.OnEvent(frame, "CAN_LOCAL_WHISPER_TARGET_RESPONSE", "Player-1-00000077", 2)
  FM.ok(table.concat(FM.printed, " "):find("Away Player is offline", 1, true), "offline is reported")
  FM.printed = {}
  frame._scripts.OnEvent(frame, "CAN_LOCAL_WHISPER_TARGET_RESPONSE", "Player-1-00000077", 2)
  FM.eq(#FM.printed, 0, "an answer nobody asked for is ignored")
  C_ChatInfo.RequestCanLocalWhisperTarget = nil
end

function T.hello_carries_capabilities()
  local ns = boot()
  local msg = assert(ns.Protocol.decode(ns.Protocol.hello("a1", "0.3.1")))
  FM.eq(msg.capabilities, "HLDQCPA", "capabilities")
  FM.eq(assert(ns.Protocol.decode("1^H^a2^0.2.0")).capabilities, "HLDQ", "an older hello without them is still read")
end

return T
