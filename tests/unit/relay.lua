-- Trade chat passed on between addons: two players in a city, one far away (three simulated players in
-- the same guild). What is checked: the line arrives, once; nothing goes round; nothing is doubled.
local T = {}
local link = FM.link

local ALICE = { first = "Alice", last = "Anders", guid = "Player-1-000000A1" }
local BOB = { first = "Bob", last = "Berg", guid = "Player-1-000000B2" }
local CARL = { first = "Carl", last = "Cedar", guid = "Player-1-000000C3" }

-- Alice and Bob stand in the city. Carl is far away and hears no trade chat.
local function world()
  FM.now = 1800000000
  FM.printed, FM.whispers, FM.posted = {}, {}, {}
  FM.inGuild, FM.inGroup, FM.marketJoined = true, false, false
  local w = { log = {}, lossy = false, all = {} }
  for i, p in ipairs({ ALICE, BOB, CARL }) do
    FM.player = p
    FM.tickers = {}
    ForeverMarketplaceFrame = nil
    local c = { player = p }
    c.ns, c.frame = FM.boot(nil)
    c.db = ForeverMarketplaceDB
    c.tickers = FM.tickers
    c.ns.Compose.resetCooldown()
    w.all[i] = c
  end
  w.a, w.b, w.c = w.all[1], w.all[2], w.all[3]
  for _, from in ipairs(w.all) do
    from.ns.CommunitySync.transport = {
      distributions = function() return { "GUILD" } end,
      register = function() end,
      send = function(line, dist)
        w.log[#w.log + 1] = { from = from.player.first, line = line, kind = line:match("^%d+%^(%u)") }
        if w.lossy then return true end
        for _, to in ipairs(w.all) do
          if to ~= from then
            local saved = FM.player
            FM.player = to.player
            to.ns.CommunitySync.receive("FMKT", line, dist, from.player.first .. " " .. from.player.last, FM.now)
            FM.player = saved
          end
        end
        return true
      end,
    }
  end
  -- seconds pass for everybody
  function w.run(seconds)
    for _ = 1, seconds do
      FM.now = FM.now + 1
      for _, c in ipairs(w.all) do
        FM.player = c.player
        FM.tickers = c.tickers
        FM.tick(1)
      end
    end
  end
  -- a line stands in this player's chat window
  function w.hears(c, text, sender, opts)
    FM.player = c.player
    FM.tickers = c.tickers
    FM.chat(c.frame, text, sender, opts)
  end
  function w.as(c, fn)
    FM.player = c.player
    FM.tickers = c.tickers
    return fn(c.ns)
  end
  -- how many chat lines were passed on (first parts counted), and by whom
  function w.passedOn(by)
    local n = 0
    for _, m in ipairs(w.log) do
      if m.kind == "C" and m.line:find("^%d+%^C%^[^%^]+%^%x+%^1%^") and (not by or m.from == by) then n = n + 1 end
    end
    return n
  end
  w.run(20)                      -- everybody has said hello
  return w
end

local BAG = "WTS " .. link(14046, "Runecloth Bag") .. " 5g"

function T.a_line_heard_in_the_city_reaches_the_player_far_away_once()
  local w = world()
  FM.eq(w.c.ns.CommunitySync.mode(FM.now), "COMMUNITY", "Carl has heard the other addons")
  w.hears(w.a, BAG, "Seller Sam")
  w.hears(w.b, BAG, "Seller Sam")
  w.run(15)
  FM.eq(w.passedOn(), 1, "two addons heard the line, one passed it on")
  FM.eq(w.passedOn("Carl"), 0, "the receiver passes nothing on")
  local store = w.c.ns.ListingStore
  FM.eq(store.count(), 1, "Carl has the listing, once")
  local l = store.all()[1]
  FM.eq(l.item_id, 14046, "the item link came through")
  FM.eq(l.price_copper, 50000, "the price")
  FM.eq(l.seller_character_name, "Seller Sam", "the seller is who wrote the line, not who passed it on")
  FM.ok(l.relayed_by == "Alice Anders" or l.relayed_by == "Bob Berg", "marked with who passed it on")
  local shown = {}
  for _, line in ipairs(w.c.ns.ListingDetails.lines(l, FM.now)) do shown[#shown + 1] = line[1] end
  shown = table.concat(shown, "\n")
  FM.ok(shown:find("Heard: passed on by " .. l.relayed_by .. "'s addon", 1, true), "the details say who passed it on")
  FM.ok(shown:find("(Trade)", 1, true), "and which channel it stood in")
  local direct = {}
  for _, line in ipairs(w.a.ns.ListingDetails.lines(w.a.ns.ListingStore.all()[1], FM.now)) do direct[#direct + 1] = line[1] end
  FM.ok(table.concat(direct, "\n"):find("Heard: directly, in your own chat", 1, true), "in the city the details say it was heard directly")
  for _, c in ipairs({ w.a, w.b }) do
    local own = c.ns.ListingStore.all()[1]
    FM.eq(c.ns.ListingStore.count(), 1, "one listing in the city too")
    FM.eq(own.seen_count, 1, "the copy from the other addon was not counted as a second post")
    FM.eq(own.relayed_by, nil, "and what was heard in chat stays marked as heard in chat")
  end
  FM.eq(w.a.ns.CommunitySync.stats.relayKnown + w.b.ns.CommunitySync.stats.relayKnown, 1,
    "the addon that did not send dropped the copy as known")
end

function T.nothing_goes_round_in_a_circle()
  local w = world()
  w.hears(w.a, BAG, "Seller Sam")
  w.run(15)
  FM.eq(w.passedOn("Alice"), 1, "Alice passed it on")
  FM.eq(w.b.ns.ListingStore.count(), 1, "Bob got it")
  -- Bob and Carl only have it from Alice. Unasked, they say nothing, however long it goes on.
  w.run(1500)
  FM.eq(w.passedOn("Bob"), 0, "Bob never passes on, unasked, what he got from an addon")
  FM.eq(w.passedOn("Carl"), 0, "Carl neither")
  FM.eq(w.passedOn(), 1, "the line went out once in twenty-five minutes")
  -- Asked by somebody who already has it, the answers change nothing anywhere.
  local seen = {}
  for i, c in ipairs(w.all) do seen[i] = c.ns.ListingStore.all()[1].seen_count end
  w.as(w.b, function(ns) ns.CommunitySync.catchUp("GUILD", FM.now) end)
  w.as(w.c, function(ns) ns.CommunitySync.catchUp("GUILD", FM.now) end)
  w.run(60)
  FM.ok(w.passedOn() <= 2, "two addons could answer; the line went out once more at most, got " .. w.passedOn())
  for i, c in ipairs(w.all) do
    FM.eq(c.ns.ListingStore.count(), 1, "still one listing everywhere")
    FM.eq(c.ns.ListingStore.all()[1].seen_count, seen[i], "and nobody counted it as a new post")
  end
  w.run(600)
  FM.ok(w.passedOn() <= 2, "and the answer set nothing else in motion")
end

-- The cities answer first: whoever stands where the trade chat is knows it first-hand.
function T.an_addon_in_a_city_answers_before_one_that_is_away()
  for round = 1, 4 do                              -- the waits are random: it must hold every time
    local w = world()
    w.hears(w.a, BAG, "Seller Sam")                -- Alice is in the city; Bob gets the line from her
    w.run(15)
    FM.eq(w.b.ns.ListingStore.count(), 1, "Bob has it second-hand")
    FM.eq(w.a.ns.CommunitySync.inTradeCity(FM.now), true, "Alice is where the trade chat is")
    FM.eq(w.b.ns.CommunitySync.inTradeCity(FM.now), false, "Bob is not")
    w.as(w.c, function(ns)                         -- Carl logs in again with an empty board
      w.c.db.config.relay = false
      ns.CommunitySync.apply(FM.now)
      ns.ListingStore.clear()
      ns.CommunitySync.reset()
    end)
    w.run(400)                                     -- a little later (one request per player is answered in five minutes)
    w.hears(w.a, "anyone seen the patch notes", "Chatty Charlie")   -- trade chat is still running where Alice is
    local before = w.passedOn()
    w.as(w.c, function(ns)
      w.c.db.config.relay = true
      ns.CommunitySync.apply(FM.now)
    end)
    w.run(90)
    FM.eq(w.passedOn("Alice") - 1, 1, "the addon in the city answered (round " .. round .. ")")
    FM.eq(w.passedOn("Bob"), 0, "the addon that is away had nothing to add")
    FM.eq(w.passedOn() - before, 1, "one answer in all")
    FM.eq(w.c.ns.ListingStore.count(), 1, "Carl has the listing")
    local total, by = w.c.ns.CommunitySync.peerCounts(FM.now)
    FM.eq(total, 2, "Carl counts two other players")
    FM.eq(by.CITY, 1, "one of them in a city with trade chat")
  end
end

-- The listings stay in the network as long as any addon that has them is logged in.
function T.what_an_addon_got_from_another_it_tells_a_player_who_asks()
  local w = world()
  w.hears(w.a, BAG, "Seller Sam")
  w.run(15)
  local heardAt = FM.now - 15
  FM.eq(w.b.ns.ListingStore.count(), 1, "Bob has it from Alice")
  -- Alice, the only one who heard it in chat, turns everything off. Carl starts over with an empty board.
  w.as(w.a, function(ns)
    w.a.db.config.relay = false
    ns.CommunitySync.apply(FM.now)
  end)
  w.as(w.c, function(ns)
    w.c.db.config.relay = false
    ns.CommunitySync.apply(FM.now)
    ns.ListingStore.clear()
    ns.CommunitySync.reset()            -- as after logging in again: nothing is remembered
  end)
  w.run(600)
  FM.eq(w.c.ns.ListingStore.count(), 0, "Carl's board is empty")
  local before = w.passedOn()
  w.as(w.c, function(ns)
    w.c.db.config.relay = true
    ns.CommunitySync.apply(FM.now)
  end)
  w.run(60)
  FM.eq(w.passedOn("Bob") , 1, "Bob, who only got the line from Alice, answers")
  FM.eq(w.passedOn() - before, 1, "once")
  local l = w.c.ns.ListingStore.all()[1]
  FM.ok(l, "Carl has the listing again")
  FM.ok(math.abs(l.last_seen_at - heardAt) <= 2, "dated when it stood in chat, two addons and ten minutes later")
  FM.eq(l.relayed_by, "Bob Berg", "and marked with who passed it on last")
  FM.eq(l.seller_character_name, "Seller Sam", "the seller is still the seller")
  FM.eq(w.b.ns.ListingStore.all()[1].seen_count, 1, "Bob's own copy is untouched")
  -- asking again and again does not make Bob say it again and again
  for i = 1, 6 do
    FM.player = BOB
    w.b.ns.CommunitySync.receive("FMKT", "1^Q^again" .. i, "GUILD", "Carl Cedar", FM.now)
    w.run(20)
  end
  FM.ok(w.passedOn("Bob") <= 2, "six requests in two minutes: no more than one more answer, got " .. w.passedOn("Bob"))
end

function T.a_repeated_line_is_passed_on_again_only_after_ten_minutes()
  local w = world()
  for _ = 1, 5 do                                  -- the seller repeats the line every two minutes
    w.hears(w.a, BAG, "Seller Sam")
    w.hears(w.b, BAG, "Seller Sam")
    w.run(120)
  end
  FM.eq(w.passedOn(), 1, "five posts in ten minutes: passed on once")
  w.run(60)
  w.hears(w.a, BAG, "Seller Sam")
  w.hears(w.b, BAG, "Seller Sam")
  w.run(15)
  FM.eq(w.passedOn(), 2, "after ten minutes the line is passed on again")
  local store = w.c.ns.ListingStore
  FM.eq(store.count(), 1, "still one listing at Carl's")
  FM.eq(store.all()[1].seen_count, 2, "renewed, not doubled")
end

function T.the_same_line_on_two_paths_is_one_listing()
  local w = world()
  local Pr = w.c.ns.Protocol
  local _, lines = Pr.chatLines("Seller Sam", "trade", BAG)
  FM.player = CARL
  w.c.ns.CommunitySync.receive("FMKT", lines[1]("x1"), "GUILD", "Alice Anders", FM.now)
  w.c.ns.CommunitySync.receive("FMKT", lines[1]("y1"), "PARTY", "Bob Berg", FM.now + 2)
  w.c.ns.CommunitySync.receive("FMKT", lines[1]("x1"), "GUILD", "Alice Anders", FM.now + 3)   -- a replay
  local store = w.c.ns.ListingStore
  FM.eq(store.count(), 1, "one listing")
  FM.eq(store.all()[1].seen_count, 1, "seen once")
  FM.eq(w.c.ns.CommunitySync.stats.relayKnown, 1, "the second path was dropped as known")
end

function T.a_long_line_with_links_arrives_whole()
  local w = world()
  local long = "WTS " .. link(14046, "Runecloth Bag") .. " 5g each, " .. link(12640, "Lionheart Helm")
    .. " 450g, also selling a lot of other things that make this line long: 100% wool ^ silk | linen, "
    .. "come to the bank in Ironforge and whisper me for the full list of what I have today, thank you all"
  w.hears(w.a, long, "Seller Sam")
  w.run(20)
  local parts = 0
  for _, m in ipairs(w.log) do if m.kind == "C" then parts = parts + 1 end end
  FM.ok(parts >= 2, "sent in parts")
  for _, m in ipairs(w.log) do FM.ok(#m.line <= 255, "every message fits the game's limit") end
  local ids = {}
  for _, l in ipairs(w.c.ns.ListingStore.all()) do ids[l.item_id or 0] = l end
  FM.ok(ids[14046] and ids[12640], "both items arrived with their numbers")
  FM.eq(ids[14046].price_copper, 50000, "price of the first")
  FM.eq(ids[12640].price_copper, 4500000, "price of the second")
end

function T.what_arrives_is_untrusted_text()
  local w = world()
  local Pr, Sync, store = w.c.ns.Protocol, w.c.ns.CommunitySync, w.c.ns.ListingStore
  FM.player = CARL
  -- a line that claims Carl wrote it himself
  local _, mine = Pr.chatLines("Carl Cedar", "trade", BAG)
  Sync.receive("FMKT", mine[1]("f1"), "GUILD", "Alice Anders", FM.now)
  FM.eq(store.count(), 0, "nobody tells a player what they wrote")
  -- a texture and a made-up link kind
  local _, dirty = Pr.chatLines("Seller Sam", "trade",
    "|TInterface\\Icons\\x:64|t WTS |Hquest:1:1|h[Free gold]|h " .. link(14046, "Runecloth Bag") .. " 5g")
  Sync.receive("FMKT", dirty[1]("f2"), "GUILD", "Alice Anders", FM.now)
  FM.eq(store.count(), 1, "the trade part is read")
  local text = store.all()[1].original_message
  FM.eq(text:find("|T", 1, true), nil, "no texture reaches the screen")
  FM.eq(text:find("Hquest", 1, true), nil, "no link of another kind")
  FM.ok(text:find("|Hitem:14046|h[Runecloth Bag]|h", 1, true), "the item link is kept")
  -- a key that does not belong to the text
  local forged = mine[1]("f3"):gsub("%^%x+%^1%^1%^", "^0123456789abcdef^1^1^")
  Sync.receive("FMKT", forged, "GUILD", "Alice Anders", FM.now)
  FM.eq(Sync.stats.reasons.LINE_KEY, 1, "a wrong key is rejected")
  -- a name dressed up with a space to pass for Carl's own
  local lookalike = mine[1]("f6"):gsub("Carl Cedar", "Carl Cedar ")
  Sync.receive("FMKT", lookalike, "GUILD", "Alice Anders", FM.now)
  FM.eq(store.count(), 1, "a name with a space added is not a name")
  -- a channel Carl does not read
  w.c.db.config.channels.general = false
  local _, general = Pr.chatLines("Other Olle", "general", "WTS " .. link(2589, "Linen Cloth") .. " 1g")
  Sync.receive("FMKT", general[1]("f4"), "GUILD", "Alice Anders", FM.now)
  FM.eq(store.count(), 1, "a channel that is turned off stays off for passed-on lines")
  -- half a line never becomes a listing
  local _, parts = Pr.chatLines("Seller Sam", "trade", ("WTS " .. link(4306, "Silk Cloth") .. " 2g "):rep(6))
  FM.ok(#parts >= 2, "a line in parts")
  Sync.receive("FMKT", parts[1]("f5"), "GUILD", "Alice Anders", FM.now)
  FM.eq(store.count(), 1, "the first part alone is nothing")
end

function T.a_player_who_arrives_later_gets_the_newest_lines_once()
  local w = world()
  w.as(w.c, function(ns)                       -- Carl is not listening yet
    w.c.db.config.relay = false
    ns.CommunitySync.apply(FM.now)
  end)
  w.hears(w.a, BAG, "Seller Sam")
  w.hears(w.b, BAG, "Seller Sam")
  w.run(15)
  FM.eq(w.c.ns.ListingStore.count(), 0, "nothing arrives while it is off")
  local heardAt = FM.now - 15
  local before = w.passedOn()
  w.run(1200)                                  -- twenty minutes later
  FM.eq(w.passedOn(), before, "regular hellos do not send the lines again")
  w.as(w.c, function(ns)
    w.c.db.config.relay = true
    ns.CommunitySync.apply(FM.now)
  end)
  w.run(60)
  FM.eq(w.passedOn() - before, 1, "both in the city could answer; the line went out once")
  local store = w.c.ns.ListingStore
  FM.eq(store.count(), 1, "Carl has the listing")
  local l = store.all()[1]
  FM.ok(math.abs(l.last_seen_at - heardAt) <= 2, "dated when it was heard in chat, not when it arrived")
  for _, c in ipairs({ w.a, w.b }) do
    FM.eq(c.ns.ListingStore.all()[1].seen_count, 1, "the answer did not count as a new post in the city")
    FM.eq(c.ns.ListingStore.all()[1].relayed_by, nil, "and did not change where the city heard it")
  end
end

function T.an_old_answer_never_replaces_a_newer_price()
  local w = world()
  local Pr = w.c.ns.Protocol
  w.hears(w.c, "WTS " .. link(14046, "Runecloth Bag") .. " 4g", "Seller Sam")   -- Carl heard the new price himself
  w.run(2)
  local _, old = Pr.chatLines("Seller Sam", "trade", BAG)
  FM.player = CARL
  w.c.ns.CommunitySync.receive("FMKT", old[1]("o1", 900), "GUILD", "Alice Anders", FM.now)   -- fifteen minutes old
  FM.eq(w.c.ns.ListingStore.count(), 1, "one listing")
  FM.eq(w.c.ns.ListingStore.all()[1].price_copper, 40000, "the newer price stays")
  -- and one that is only two seconds older (two lines that left in the wrong order)
  w.c.ns.CommunitySync.receive("FMKT", old[1]("o2", 4), "GUILD", "Bob Berg", FM.now)
  FM.eq(w.c.ns.ListingStore.count(), 1, "one listing")
  FM.eq(w.c.ns.ListingStore.all()[1].price_copper, 40000, "the newer price stays")
end

-- In the game every chat line comes with the writer's id. A line passed on comes with the name only.
function T.heard_and_passed_on_are_the_same_listing_whatever_came_first()
  local w = world()
  local sam = { guid = "Player-1-00005A77" }
  -- Carl gets the line from Alice, then walks into the city and hears it himself ten minutes later
  w.hears(w.a, BAG, "Seller Sam", sam)
  w.run(15)
  FM.eq(w.c.ns.ListingStore.count(), 1, "passed on to Carl")
  w.run(600)
  w.hears(w.c, BAG, "Seller Sam", sam)
  w.run(2)
  local store = w.c.ns.ListingStore
  FM.eq(store.count(), 1, "still one listing when Carl hears it himself")
  FM.eq(store.all()[1].seller_character_guid, sam.guid, "now known by the game's id for the seller")
  FM.eq(store.all()[1].relayed_by, nil, "and as heard in chat")
  -- the other way round: Bob heard 5g himself; the seller's new price reaches him through Alice
  local w2 = world()
  w2.hears(w2.b, BAG, "Seller Sam", sam)
  w2.run(700)
  w2.hears(w2.a, "WTS " .. link(14046, "Runecloth Bag") .. " 4g", "Seller Sam", sam)
  w2.run(15)
  local bob = w2.b.ns.ListingStore
  FM.eq(bob.count(), 1, "one listing at Bob's")
  FM.eq(bob.all()[1].price_copper, 40000, "with the new price")
end

function T.a_busy_minute_does_not_double_anything()
  local w = world()
  local sam = { guid = "Player-1-00005A77" }
  for i = 1, 40 do                                 -- forty different lines within ten seconds, heard by both
    local line = "WTS " .. link(20000 + i, "Thing " .. i) .. " " .. i .. "g"
    w.hears(w.a, line, "Seller " .. i, sam)
    w.hears(w.b, line, "Seller " .. i, sam)
    if i % 4 == 0 then w.run(1) end
  end
  w.run(120)
  FM.eq(w.c.ns.ListingStore.count(), 40, "Carl has all forty")
  FM.ok(w.passedOn() <= 44, "about one sender per line even when the queues are full, got " .. w.passedOn())
  for _, c in ipairs({ w.a, w.b }) do
    for _, l in ipairs(c.ns.ListingStore.all()) do
      FM.eq(l.seen_count, 1, "nothing in the city was counted twice")
      FM.eq(l.relayed_by, nil, "or marked as passed on")
    end
  end
  for _, l in ipairs(w.c.ns.ListingStore.all()) do
    FM.eq(l.seen_count, 1, "nothing at Carl's was counted twice")
    FM.ok(FM.now - l.last_seen_at >= 100, "and each is dated when it stood in chat, not when it left the queue")
  end
end

function T.one_addon_cannot_silence_or_wear_out_another()
  local w = world()
  local Pr = w.a.ns.Protocol
  local key = Pr.chatKey("Seller Sam", Pr.compact(BAG))
  -- a first part of three that never gets its rest, sent just as the line is heard
  w.hears(w.a, BAG, "Seller Sam")
  FM.player = ALICE
  w.a.ns.CommunitySync.receive("FMKT", "1^C^zz1^" .. key .. "^1^3^0^junk", "GUILD", "Bob Berg", FM.now)
  w.run(20)
  FM.eq(w.passedOn("Alice"), 1, "half a line from somebody else does not stop Alice")
  -- asking again and again
  local before = #w.log
  for i = 1, 10 do
    FM.player = ALICE
    w.a.ns.CommunitySync.receive("FMKT", "1^Q^ask" .. i, "GUILD", "Bob Berg", FM.now)
    w.run(31)
  end
  local lines = 0
  for i = before + 1, #w.log do
    if w.log[i].from == "Alice" and w.log[i].kind == "C" then lines = lines + 1 end
  end
  FM.ok(lines <= 2, "ten requests in five minutes are answered with the chat lines once, got " .. lines)
  -- sixty half lines from one sender do not fill the room for the others
  for i = 1, 60 do
    FM.player = CARL
    w.c.ns.CommunitySync.receive("FMKT", ("1^C^h%d^%016x^1^2^0^junk"):format(i, i), "GUILD", "Bob Berg", FM.now)
  end
  local _, parts = Pr.chatLines("Seller Sam", "trade", ("WTS " .. link(4306, "Silk Cloth") .. " 2g "):rep(6))
  for i, make in ipairs(parts) do
    w.c.ns.CommunitySync.receive("FMKT", make("ok" .. i, 0), "GUILD", "Alice Anders", FM.now)
  end
  FM.ok(w.c.ns.ListingStore.count() >= 1, "another sender's long line still gets through")
end

function T.a_dismissed_listing_does_not_come_back_with_an_old_line()
  local w = world()
  w.hears(w.a, BAG, "Seller Sam")
  w.run(15)
  local store = w.c.ns.ListingStore
  FM.eq(store.count(), 1, "Carl has it")
  w.run(60)
  FM.player = CARL
  store.dismiss(store.all()[1].listing_id, FM.now)
  local _, old = w.c.ns.Protocol.chatLines("Seller Sam", "trade", BAG)
  w.c.ns.CommunitySync.receive("FMKT", old[1]("d1", 70), "GUILD", "Bob Berg", FM.now + 5)
  FM.eq(#store.query({}, "newest", FM.now + 5), 0, "the line from before the dismissal does not bring it back")
  w.c.ns.CommunitySync.receive("FMKT", old[1]("d2", 0), "GUILD", "Bob Berg", FM.now + 700)
  FM.eq(#store.query({}, "newest", FM.now + 700), 1, "a new post of it does")
end

function T.a_ping_is_answered_and_the_traffic_is_on_record()
  local w = world()
  FM.printed = {}
  w.as(w.c, function() SlashCmdList.FOREVERMARKETPLACE("net ping") end)
  w.run(10)
  local text = table.concat(FM.printed, "\n")
  FM.ok(text:find("Reach now: guild", 1, true), "reach is shown")
  FM.ok(text:find("Heard: Alice Anders", 1, true) and text:find("Heard: Bob Berg", 1, true), "the addons heard are named")
  FM.ok(text:find("Answer from Alice Anders by guild", 1, true), "Alice answered")
  FM.ok(text:find("Answer from Bob Berg by guild", 1, true), "Bob answered")
  local log = table.concat(w.c.db.netlog, "\n")
  FM.ok(log:find("|out|GUILD|P|", 1, true), "the ping is on record as sent")
  FM.ok(log:find("|in|GUILD|A|Alice Anders", 1, true), "and the answer as received")
  -- nobody is made to answer more than once in five seconds
  local before = #w.log
  for i = 1, 20 do
    FM.player = ALICE
    w.a.ns.CommunitySync.receive("FMKT", "1^P^flood" .. i, "GUILD", "Carl Cedar", FM.now)
  end
  w.run(4)
  local answers = 0
  for i = before + 1, #w.log do if w.log[i].kind == "A" then answers = answers + 1 end end
  FM.eq(answers, 1, "twenty pings at once get one answer")
  -- when the messages go nowhere, there is no answer and the command says so by its silence
  w.lossy = true
  FM.printed = {}
  w.as(w.c, function() SlashCmdList.FOREVERMARKETPLACE("net ping") end)
  w.run(10)
  FM.eq(table.concat(FM.printed, "\n"):find("Answer from", 1, true), nil, "no answer is ever made up")
end

-- The network channel: hidden, joined only while it is needed, shared by everybody on the same side.
function T.the_network_channel_is_joined_hidden_and_left()
  FM.channels, FM.hidden, FM.filters, FM.joinRefused = {}, {}, {}, nil
  FM.player = ALICE
  FM.now = 1800000000
  FM.tickers = {}
  FM.inGuild, FM.inGroup, FM.marketJoined = false, false, false
  ForeverMarketplaceFrame = nil
  local ns = FM.boot(nil)
  local Net = ns.Network
  FM.eq(Net.channelName(), "ForeverNetworkA", "one channel per side")
  FM.eq(Net.channelId(), nil, "not joined in the first seconds: the game's own channels take their numbers first")
  for _ = 1, 3 do FM.now = FM.now + 3; FM.tick(1) end
  FM.eq(Net.channelId(), nil, "still waiting")
  for _ = 1, 4 do FM.now = FM.now + 3; FM.tick(1) end
  FM.eq(Net.channelId(), 6, "joined")
  FM.eq(Net.joins, 1, "with one attempt")
  FM.now = FM.now + 3; FM.tick(1)
  FM.ok((FM.hidden["ForeverNetworkA"] or 0) >= 2, "taken out of every chat window")
  local filter = FM.filters.CHAT_MSG_CHANNEL_NOTICE
  FM.ok(filter, "join and leave notices are filtered")
  FM.eq(filter(nil, "CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "6. ForeverNetworkA"), true, "ours is hidden")
  FM.eq(filter(nil, "CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "2. Trade - City"), false, "others are shown")
  local reach = table.concat(ns.CommunitySync.transport.distributions(), ",")
  FM.eq(reach, "CHANNEL", "the channel is where the addon can be heard, without guild or group")
  -- a line in the channel that is not from this addon's network is not read as trade chat
  FM.chat(ns.Events.frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g", "Somebody", { zoneChannelID = 0, channel = "ForeverNetworkA" })
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 0, "nothing typed into the network channel becomes a listing")
  -- both boxes unticked: the channel is left
  ForeverMarketplaceDB.config.relay = false
  ns.CommunitySync.apply(FM.now)
  FM.eq(Net.channelId(), nil, "left when nothing needs it")
  FM.now = FM.now + 120; FM.tick(1)
  FM.eq(Net.channelId(), nil, "and not joined again")
  -- the game refuses: tried again later, never in a tight loop
  ForeverMarketplaceDB.config.relay = true
  FM.joinRefused = true
  ns.CommunitySync.apply(FM.now)
  local before = Net.joins
  for _ = 1, 20 do FM.now = FM.now + 3; FM.tick(1) end
  FM.ok(Net.joins - before <= 3, "a refused join is retried every half minute, got " .. (Net.joins - before))
  FM.joinRefused = nil
  FM.channels = {}
end

function T.on_the_channel_nobody_shouts_back_and_the_pace_is_slow()
  local w = world()
  local sent = {}
  -- Alice is alone on the channel with a crowd; her transport records what goes out and when
  w.a.ns.CommunitySync.reset()
  w.a.ns.CommunitySync.transport = {
    distributions = function() return { "CHANNEL" } end,
    register = function() end,
    send = function(line) sent[#sent + 1] = { t = FM.now, kind = line:match("^%d+%^(%u)") } return true end,
  }
  FM.player = ALICE
  for i = 1, 40 do                                 -- forty players log in and say hello on the channel
    w.a.ns.CommunitySync.receive("FMKT", "1^H^h" .. i .. "^0.4.6^HLDQCPA", "CHANNEL", "Player Number" .. i, FM.now, "ForeverNetworkA")
  end
  FM.tickers = w.a.tickers
  for _ = 1, 30 do FM.now = FM.now + 1; FM.tick(1) end
  -- only its own greeting goes out (a hello, and one question since the channel is new to it)
  FM.ok(#sent <= 2, "forty hellos on the channel are not answered with hellos, got " .. #sent)
  FM.eq(w.a.ns.CommunitySync.peerCount(FM.now), 40, "but everybody is known")
  -- ten lines heard in chat: passed on no faster than one a second
  for i = 1, 10 do
    FM.chat(w.a.frame, "WTS " .. link(21000 + i, "Thing " .. i) .. " " .. i .. "g", "Seller " .. i)
  end
  for _ = 1, 90 do FM.now = FM.now + 1; FM.tick(1) end
  local lines, last, tooFast = 0, nil, 0
  for _, m in ipairs(sent) do
    if m.kind == "C" then
      lines = lines + 1
      if last and m.t - last < 1 then tooFast = tooFast + 1 end
      last = m.t
    end
  end
  FM.eq(lines, 10, "all ten went out")
  FM.eq(tooFast, 0, "never two in the same second on the channel")
  -- a line from a channel that is not ours is refused
  local store = w.a.ns.ListingStore.count()
  local _, other = w.a.ns.Protocol.chatLines("Seller Sam", "trade", "WTS " .. link(14046, "Runecloth Bag") .. " 5g")
  w.a.ns.CommunitySync.receive("FMKT", other[1]("zz9", 0), "CHANNEL", "Player Number1", FM.now, "SomeOtherChannel")
  FM.eq(w.a.ns.ListingStore.count(), store, "addon messages from another channel are not taken")
end

-- Seen in the game (2026-11-28): after login the network channel was joined, its first hello did not go
-- out, and no question for what the others know was ever asked there.
function T.a_channel_joined_later_is_greeted_and_asked_and_a_failed_hello_is_tried_again()
  local w = world()
  local Sync = w.c.ns.CommunitySync
  Sync.reset()
  local dists, sent, failNext = { "GUILD" }, {}, true
  Sync.transport = {
    distributions = function() return dists end,
    register = function() end,
    send = function(line, dist)
      local kind = line:match("^%d+%^(%u)")
      local ok = not (dist == "CHANNEL" and kind == "H" and failNext)
      if not ok then failNext = false end
      sent[#sent + 1] = { dist = dist, kind = kind, ok = ok }
      return ok
    end,
  }
  local function count(dist, kind, ok)
    local n = 0
    for _, m in ipairs(sent) do
      if m.dist == dist and m.kind == kind and m.ok == ok then n = n + 1 end
    end
    return n
  end
  local function run(seconds)
    for _ = 1, seconds do FM.now = FM.now + 1; FM.player = CARL; FM.tickers = w.c.tickers; FM.tick(1) end
  end
  FM.player = CARL
  Sync.hello(FM.now, true)                -- login: only the guild can be reached
  run(25)
  FM.eq(count("GUILD", "Q", true), 1, "asked in the guild at login")
  dists = { "GUILD", "CHANNEL" }          -- the network channel is joined
  run(25)
  FM.eq(count("CHANNEL", "Q", true), 1, "asked on the channel too, once it is there")
  FM.eq(count("CHANNEL", "H", false), 1, "the first hello on the channel did not go out")
  FM.eq(count("GUILD", "Q", true), 1, "the guild is not asked again")
  run(60)
  FM.eq(count("CHANNEL", "H", true), 1, "the hello is tried again within a minute")
  run(200)
  FM.eq(count("CHANNEL", "H", true), 1, "and then left to the regular hello every five minutes")
  FM.eq(count("CHANNEL", "Q", true), 1, "nobody is asked twice")
end

-- Seen in the game: every line went out twice, on the network channel and in the guild, to one player
-- who was in both. A line goes out once for each player.
function T.a_player_heard_two_ways_gets_a_line_once()
  local w = world()
  local sent = {}
  for _, c in ipairs(w.all) do
    local base = c.ns.CommunitySync.transport
    c.ns.CommunitySync.transport = {
      distributions = function() return { "GUILD", "CHANNEL" } end,
      register = function() end,
      send = function(line, dist, logged)
        if line:find("^%d+%^C%^") then sent[#sent + 1] = dist end
        return base.send(line, dist, logged)
      end,
    }
    -- everybody has been heard in both places
    for _, other in ipairs(w.all) do
      if other ~= c then
        local key = c.ns.ListingModel.nameKey(other.player.first .. " " .. other.player.last)
        local p = c.ns.CommunitySync.peers[key]
        if p then p.via.CHANNEL = FM.now end
      end
    end
  end
  w.hears(w.a, BAG, "Seller Sam")
  w.run(30)
  FM.eq(#sent, 1, "one message for the line")
  FM.eq(sent[1], "CHANNEL", "on the network channel, which reaches everybody")
  -- a guild member who is not on the channel is still reached
  local key = w.a.ns.ListingModel.nameKey("Carl Cedar")
  w.a.ns.CommunitySync.peers[key].via.CHANNEL = nil
  local reach = table.concat(w.a.ns.CommunitySync.reachFor(FM.now), ",")
  FM.eq(reach, "CHANNEL,GUILD", "somebody heard only in the guild keeps the guild in")
end

function T.nothing_is_passed_on_when_it_is_off_or_nobody_listens()
  local w = world()
  w.as(w.a, function(ns)
    w.a.db.config.relay = false
    ns.CommunitySync.apply(FM.now)
  end)
  w.hears(w.a, BAG, "Seller Sam")
  w.run(15)
  FM.eq(w.passedOn(), 0, "off: nothing is sent")
  FM.eq(w.a.ns.ListingStore.count(), 1, "the addon still reads its own chat")
  -- alone: no other addon has been heard, so nothing is sent into silence
  local solo = world()
  solo.lossy = true
  for _, c in ipairs(solo.all) do solo.as(c, function(ns) ns.CommunitySync.reset() end) end
  solo.hears(solo.a, BAG, "Seller Sam")
  solo.run(15)
  FM.eq(solo.passedOn(), 0, "nobody listening: nothing is sent")
end

function T.lines_travel_in_a_form_that_does_not_change()
  local ns = FM.ns
  local Pr = ns.Protocol
  local coloured = "|cnIQ4:|Hitem:12640::::::::60:::::|h[Lionheart Helm]|h|r 450g |cffff0000NOW|r"
  local once = Pr.compact(coloured)
  FM.eq(once, "|Hitem:12640|h[Lionheart Helm]|h 450g NOW", "colours gone, the link cut down to the item")
  FM.eq(Pr.compact(once), once, "compacting twice changes nothing")
  FM.eq(Pr.chatKey("SELLER SAM", once:upper()), Pr.chatKey("Seller Sam", once), "capital letters do not change the key")
  FM.eq(Pr.chatKey("Seller Sam", Pr.compact("|cffffffff|Hitem:12640:1:2:3|h[Lionheart Helm]|h|r 450g  NOW")),
    Pr.chatKey("Seller Sam", once), "nor do colours, the rest of the link or extra spaces")
  FM.ok(Pr.chatKey("Seller Sam", once) ~= Pr.chatKey("Other Olle", once), "another writer, another key")
  FM.ok(Pr.chatKey("Seller Sam", once) ~= Pr.chatKey("Seller Sam", once .. "!"), "another text, another key")
  -- every awkward character survives the trip
  local awkward = "WTS 100% silk ^ wool %5E [x] " .. ("%"):rep(120) .. " " .. link(4306, "Silk Cloth") .. " 2g"
  local key, lines = Pr.chatLines("Seller Sam", "trade", awkward)
  local chunks = {}
  for i, make in ipairs(lines) do
    local line = make("0123456789abcdef" .. i, 3600)       -- the longest id and age there can be
    FM.ok(#line <= 255, "fits")
    local msg = assert(Pr.decode(line))
    FM.eq(msg.key, key, "key")
    FM.eq(msg.age, 3600, "age")
    chunks[msg.part] = msg.chunk
  end
  local body = assert(Pr.chatBody(table.concat(chunks)))
  FM.eq(body.text, Pr.compact(awkward), "the text is the same text")
  FM.eq(body.sender, "Seller Sam", "sender")
  FM.eq(body.kind, "trade", "channel")
  FM.eq(Pr.chatLines("Seller Sam", "trade", ("x"):rep(900)), nil, "a line too long for three parts is not sent")
  FM.eq(Pr.chatLines("Seller Sam", "whisper", "WTS x 5g"), nil, "only public channels")
  -- letters of several bytes are never cut in two between parts
  local _, accented = Pr.chatLines("Seller Sam", "trade", "WTS " .. ("\195\164"):rep(250) .. " 5g")
  for i, make in ipairs(accented) do
    local chunk = assert(Pr.decode(make("u" .. i, 0))).chunk
    FM.ok(chunk:byte(1) < 128 or chunk:byte(1) >= 192, "a part starts at the start of a character")
  end
end

return T
