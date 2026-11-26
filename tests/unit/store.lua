-- Listing store, lifecycle and duplicate handling.
local T = {}
local link = FM.link

local function boot()
  FM.now = 1800000000
  FM.tickers = {}
  local ns, frame = FM.boot(nil)
  return ns, frame
end

local function say(frame, text, sender, opts)
  FM.chat(frame, text, sender or "Seller One", opts)
  FM.tick(1)
end

local function live(ns, filter, sort)
  return ns.ListingStore.query(filter or {}, sort or "newest", FM.now)
end

function T.new_listing_is_stored_with_copper_price()
  local ns, frame = boot()
  say(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each")
  local l = live(ns)[1]
  FM.ok(l, "listing")
  FM.eq(l.price_copper, 50000, "price")
  FM.eq(l.price_type, "UNIT", "price type")
  FM.eq(l.item_id, 14046, "item id")
  FM.eq(l.seller_character_name, "Seller One", "seller")
  FM.eq(l.status, "ACTIVE", "status")
  FM.eq(l.original_message:find("Runecloth Bag", 1, true) ~= nil, true, "original kept")
  FM.eq(l.ruleset, "PvE", "ruleset")
  FM.eq(l.faction, "Alliance", "faction")
end

function T.same_message_in_two_channels_is_one_listing()
  local ns, frame = boot()
  local msg = "WTS " .. link(14046, "Runecloth Bag") .. " 5g each"
  say(frame, msg)
  FM.now = FM.now + 1
  say(frame, msg)
  FM.eq(#live(ns), 1, "listings")
  FM.eq(live(ns)[1].seen_count, 1, "a duplicate within moments is not a repost")
end

function T.repost_renews_and_counts()
  local ns, frame = boot()
  local msg = "WTS " .. link(14046, "Runecloth Bag") .. " 5g each"
  say(frame, msg)
  local first = live(ns)[1].expires_at
  FM.now = FM.now + 600
  say(frame, msg)
  local l = live(ns)[1]
  FM.eq(#live(ns), 1, "listings")
  FM.eq(l.seen_count, 2, "seen count")
  FM.eq(l.revision, 1, "revision unchanged on repost")
  FM.ok(l.expires_at > first, "lifetime renewed")
end

function T.price_change_updates_the_same_listing()
  local ns, frame = boot()
  say(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each")
  local id = live(ns)[1].listing_id
  FM.now = FM.now + 120
  say(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 4g50s each")
  local all = live(ns)
  FM.eq(#all, 1, "listings")
  FM.eq(all[1].listing_id, id, "same listing")
  FM.eq(all[1].price_copper, 45000, "new price")
  FM.eq(all[1].revision, 2, "revision")
end

function T.quantity_change_updates_the_same_listing()
  local ns, frame = boot()
  say(frame, "WTS 20x " .. link(12359, "Thorium Bar") .. " 12g stack")
  FM.now = FM.now + 60
  say(frame, "WTS 10x " .. link(12359, "Thorium Bar") .. " 12g stack")
  local all = live(ns)
  FM.eq(#all, 1, "listings")
  FM.eq(all[1].quantity, 10, "quantity")
  FM.eq(all[1].revision, 2, "revision")
end

function T.one_seller_can_have_several_listings()
  local ns, frame = boot()
  say(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g, " .. link(14155, "Mooncloth Bag") .. " 30g")
  say(frame, "WTB " .. link(14046, "Runecloth Bag") .. " 3g")
  FM.eq(#live(ns), 3, "two sell listings and one buy listing for the same item")
end

function T.same_item_from_two_sellers_stays_apart()
  local ns, frame = boot()
  local msg = "WTS " .. link(14046, "Runecloth Bag") .. " 5g each"
  say(frame, msg, "Seller One")
  say(frame, msg, "Seller Two")
  FM.eq(#live(ns), 2, "listings")
end

function T.guid_identifies_the_seller_when_present()
  local ns, frame = boot()
  local msg = "WTS " .. link(14046, "Runecloth Bag") .. " 5g each"
  say(frame, msg, "Same Name", { guid = "Player-1-00000001" })
  FM.now = FM.now + 30
  say(frame, msg, "Same Name", { guid = "Player-1-00000002" })
  FM.eq(#live(ns), 2, "two characters with one name are two sellers")
  FM.eq(live(ns)[1].seller_identity_status, "GUID", "identity status")
end

function T.listing_expires_and_a_repost_brings_it_back()
  local ns, frame = boot()
  local msg = "WTS " .. link(14046, "Runecloth Bag") .. " 5g each"
  say(frame, msg)
  local id = live(ns)[1].listing_id
  FM.now = FM.now + 3601
  FM.eq(#live(ns), 0, "expired listings are not shown")
  ns.ListingStore.tick(FM.now)
  FM.eq(ns.ListingStore.get(id).status, "EXPIRED", "status")
  say(frame, msg)
  FM.eq(#live(ns), 1, "back after a repost")
  FM.eq(live(ns)[1].listing_id, id, "the same listing, renewed")
end

function T.portals_use_the_short_lifetime()
  local ns, frame = boot()
  say(frame, "WTS portals 2g")
  local l = live(ns)[1]
  FM.eq(l.profession, "Portal", "profession")
  FM.eq(l.expires_at - FM.now, 15 * 60, "lifetime")
end

function T.dismissed_listing_leaves_and_returns_only_on_a_new_post()
  local ns, frame = boot()
  local msg = "WTS " .. link(14046, "Runecloth Bag") .. " 5g each"
  say(frame, msg)
  local id = live(ns)[1].listing_id
  ns.ListingStore.dismiss(id, FM.now)
  FM.eq(#live(ns), 0, "gone")
  FM.now = FM.now + 200
  say(frame, msg)
  FM.eq(#live(ns), 1, "new post, new listing")
  FM.ok(live(ns)[1].listing_id ~= id, "a different listing")
end

function T.old_ended_listings_are_purged()
  local ns, frame = boot()
  say(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each")
  FM.now = FM.now + 3601 + 24 * 3600 + 1
  ns.ListingStore.tick(FM.now)
  FM.eq(ns.ListingStore.count(), 0, "store is empty")
end

function T.store_is_bounded()
  local ns = boot()
  local Store, Parser = ns.ListingStore, ns.ChatParser
  Store.attach({}, ns.DB.config(), FM.now, 100)
  local seq = 0
  for i = 1, 400 do
    local parsed = Parser.parse("WTS " .. link(1000 + i, "Item " .. i) .. " " .. i .. "g").listings
    Store.addFromMessage(parsed, { seller = "S" .. i, now = FM.now + i, channel = "Trade",
      message = "m" .. i, nextSeq = function() seq = seq + 1 return seq end })
  end
  FM.ok(Store.count() <= 150, "store stays near its limit, has " .. Store.count())
  Store.purge(FM.now + 400)
  FM.eq(Store.count(), 100, "exactly the limit after a purge")
  FM.eq(Store.query({}, "newest", FM.now + 400)[1].seller_character_name, "S400", "newest kept")
end

function T.broken_saved_listings_are_dropped_on_load()
  FM.now = 1800000000
  FM.tickers = {}
  local good = { listing_id = "a-1", listing_type = "SELL", status = "ACTIVE", seller_character_name = "A",
    seller_key = "n:a", subject_key = "SELL|t:x", created_at = FM.now, last_seen_at = FM.now,
    expires_at = FM.now + 100, item_name = "x", price_copper = 100 }
  local saved = { schema_version = 1, config = {}, seq = 5, listings = {
    good,
    "not a table",
    { listing_id = "b", listing_type = "NONSENSE", status = "ACTIVE" },
    { listing_id = "c", listing_type = "SELL", status = "ACTIVE", seller_character_name = "A", seller_key = "n:a",
      subject_key = "k", created_at = FM.now, last_seen_at = FM.now, item_name = "y", price_copper = -5 },
    { listing_id = "d", listing_type = "SELL", status = "ACTIVE", seller_character_name = "A", seller_key = "n:a",
      subject_key = "k2", created_at = FM.now, last_seen_at = FM.now, item_name = "z", price_copper = 0.5 },
  } }
  local ns = FM.boot(saved)
  FM.eq(ns.ListingStore.count(), 1, "only the valid listing survives")
  FM.eq(ns.ListingStore.all()[1].listing_id, "a-1", "which one")
end

function T.newer_saved_schema_keeps_settings_and_drops_data()
  FM.tickers = {}
  local saved = { schema_version = 99, config = { showOwn = false }, listings = { 1, 2, 3 }, future = true }
  local ns = FM.boot(saved)
  FM.eq(ns.ListingStore.count(), 0, "unknown data is not read")
  FM.eq(ns.DB.config().showOwn, false, "settings kept")
  FM.eq(ForeverMarketplaceDB.schema_version, 1, "schema version")
end

function T.filters_and_sorting()
  local ns, frame = boot()
  say(frame, "WTS " .. link(1, "Alpha Sword") .. " 50g", "Zed")
  FM.now = FM.now + 10
  say(frame, "WTS " .. link(2, "Beta Shield") .. " 5g", "Amy")
  FM.now = FM.now + 10
  say(frame, "WTB " .. link(3, "Gamma Ore") .. " 1g", "Bob")
  FM.now = FM.now + 10
  say(frame, "WTS " .. link(4, "Delta Gem"), "Cid")
  FM.now = FM.now + 10
  say(frame, "LFW enchanting crusader your mats 10g", "Eve")
  FM.eq(#live(ns), 5, "all")
  FM.eq(#live(ns, { types = { SELL = true } }), 3, "selling")
  FM.eq(#live(ns, { types = { SERVICE_OFFER = true, SERVICE_REQUEST = true } }), 1, "services")
  FM.eq(#live(ns, { hasPrice = true }), 4, "has price")
  FM.eq(#live(ns, { priceMax = 60000 }), 2, "5g or less")
  FM.eq(#live(ns, { search = "beta" }), 1, "search item")
  FM.eq(#live(ns, { search = "amy" }), 1, "search player")
  FM.eq(#live(ns, { search = "alpha zed" }), 1, "every search word must match")
  FM.eq(#live(ns, { profession = "Enchanting" }), 1, "profession")
  FM.eq(#live(ns, { maxAge = 15 }), 2, "newer than 15 seconds")
  local byPrice = live(ns, {}, "price_low")
  FM.eq(byPrice[1].price_copper, 10000, "cheapest first")
  FM.eq(byPrice[5].price_copper, nil, "no price goes last")
  local high = live(ns, {}, "price_high")
  FM.eq(high[1].price_copper, 500000, "dearest first")
  FM.eq(high[5].price_copper, nil, "no price still last")
  FM.eq(live(ns, {}, "seller")[1].seller_character_name, "Amy", "by player")
  FM.eq(live(ns, {}, "oldest")[1].seller_character_name, "Zed", "oldest first")
end

function T.five_thousand_listings_stay_fast()
  local ns = boot()
  local Store, Parser = ns.ListingStore, ns.ChatParser
  Store.attach({}, ns.DB.config(), FM.now, 6000)
  local seq = 0
  local t0 = os.clock()
  for i = 1, 5000 do
    local parsed = Parser.parse("WTS " .. link(1000 + i % 700, "Item " .. (i % 700)) .. " " .. (i % 90 + 1) .. "g ea").listings
    Store.addFromMessage(parsed, { seller = "Seller " .. i, now = FM.now, channel = "Trade", message = "m",
      nextSeq = function() seq = seq + 1 return seq end })
  end
  local addMs = (os.clock() - t0) * 1000
  FM.eq(Store.count(), 5000, "listings")
  t0 = os.clock()
  local found = Store.query({ search = "item 12", hasPrice = true }, "price_low", FM.now)
  local queryMs = (os.clock() - t0) * 1000
  FM.ok(#found > 0, "query finds something")
  FM_PERF = { add_ms_per_message = addMs / 5000, query_ms_5000 = queryMs }
  FM.ok(addMs / 5000 < 2, "adding a message takes " .. addMs / 5000 .. " ms")
  FM.ok(queryMs < 150, "filtering 5000 listings takes " .. queryMs .. " ms")
end

return T
