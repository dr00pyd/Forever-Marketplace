-- The whole addon loaded the way the game loads it: chat intake, privacy, window, whisper, slash commands.
local T = {}
local link = FM.link

local function boot(saved)
  FM.now = 1800000000
  FM.tickers, FM.printed, FM.whispers = {}, {}, {}
  ForeverMarketplaceFrame = nil
  return FM.boot(saved)
end

function T.only_public_trade_events_are_registered_by_default()
  local _, frame = boot()
  FM.ok(frame._events.CHAT_MSG_CHANNEL, "channel chat")
  FM.eq(frame._events.CHAT_MSG_SAY, nil, "say is off by default")
  FM.eq(frame._events.CHAT_MSG_YELL, nil, "yell is off by default")
  for _, private in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_PARTY", "CHAT_MSG_RAID",
    "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_INSTANCE_CHAT" }) do
    FM.eq(frame._events[private], nil, private .. " must never be registered")
  end
end

function T.private_chat_events_are_named_nowhere_in_the_source()
  local root = FM_TEST_ROOT .. "/ForeverMarketplace/"
  for line in io.lines(root .. "ForeverMarketplace.toc") do
    line = line:gsub("\r", "")
    if line ~= "" and not line:find("^#") then
      local fh = assert(io.open(root .. line:gsub("\\", "/"), "rb"))
      local src = fh:read("*a")
      fh:close()
      for _, word in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_PARTY", "CHAT_MSG_RAID", "CHAT_MSG_GUILD",
        "CHAT_MSG_OFFICER", "CHAT_MSG_BN", "http://", "https://" }) do
        FM.eq(src:find(word, 1, true), nil, word .. " in " .. line)
      end
    end
  end
end

function T.trade_line_becomes_a_listing_after_a_tick()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.eq(ns.ListingStore.count(), 0, "nothing is parsed inside the chat event itself")
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 1, "listing")
  FM.eq(ns.Events.stats.read, 1, "read")
end

function T.settings_from_before_the_groups_tab_start_reading_looking_for_group()
  local ns = FM.boot({ schema_version = 1, config = { defaultsVersion = 2,
    channels = { trade = true, general = false, lfg = false } } })
  FM.eq(ns.DB.config().channels.lfg, true, "turned on once, with the tab")
  FM.eq(ns.DB.config().channels.general, false, "nothing else is touched")
  ns.DB.config().channels.lfg = false
  local saved = ForeverMarketplaceDB
  ns = FM.boot(saved)
  FM.eq(ns.DB.config().channels.lfg, false, "turned off afterwards: it stays off")
end

function T.other_channels_are_ignored_until_turned_on()
  local ns, frame = boot()
  FM.chat(frame, "LFG Hall of Thanes", "G", { zoneChannelID = 26, channel = "LookingForGroup" })
  FM.tick(1)
  FM.eq(ns.GroupStore.count(FM.now), 1, "looking for group is read by default, for the Groups tab")
  ns.GroupStore.clear()
  ns.DB.config().channels.lfg = false
  ns.Events.applyChannels()
  FM.chat(frame, "LFG Hall of Thanes", "G2", { zoneChannelID = 26, channel = "LookingForGroup" })
  FM.tick(1)
  FM.eq(ns.GroupStore.count(FM.now), 0, "and not read once it is turned off")
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "S", { zoneChannelID = 1, channel = "General - City" })
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 1, "general is read by default")
  ns.DB.config().channels.general = false
  ns.Events.applyChannels()
  FM.chat(frame, "WTS " .. link(3, "C") .. " 5g", "S3", { zoneChannelID = 1, channel = "General - City" })
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 1, "and not read once it is turned off")
  FM.eq(FM.chat(frame, "WTS x 5g", "S", { event = "CHAT_MSG_SAY" }), false, "say not registered")
  ns.DB.config().channels.say = true
  ns.Events.applyChannels()
  FM.eq(FM.chat(frame, "WTS " .. link(2, "B") .. " 5g", "S2", { event = "CHAT_MSG_SAY" }), true, "say registered")
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 2, "say listing")
end

function T.older_settings_get_general_once_and_a_later_choice_is_kept()
  local saved = { schema_version = 1, config = { channels = { trade = true, general = false } }, listings = {} }
  local ns = boot(saved)
  FM.eq(ns.DB.config().channels.general, true, "an older installation gets the new default")
  ns.DB.config().channels.general = false          -- the player turns it off
  FM.tickers = {}
  local again = FM.boot(ForeverMarketplaceDB)
  FM.eq(again.DB.config().channels.general, false, "and that choice is kept at the next login")
end

function T.custom_channel_named_trade_is_recognised_by_name()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "S", { zoneChannelID = 0, channel = "Trade (Services) - City" })
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 1, "listing")
end

function T.secret_values_are_skipped_without_error()
  local ns, frame = boot()
  FM.chat(frame, FM.makeSecret(), "Seller")
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", FM.makeSecret())
  FM.tick(1)
  FM.eq(ns.ListingStore.count(), 0, "nothing stored")
  FM.eq(ns.Events.stats.secret, 2, "counted")
  FM.eq(ns.Log.count, 0, "no errors")
end

function T.hostile_text_cannot_break_anything()
  local ns, frame = boot()
  local nasty = {
    string.rep("WTS ", 500), "WTS |Hitem:99999999999999999999|h[X]|h 5g", "WTS |Hitem:abc|h[]|h",
    "WTS \1\0012\2 5g", "WTS " .. string.rep("9", 400) .. "g", "WTS |cffffffff|Hitem:1|h[" .. string.rep("A", 500) .. "]|h|r 5g",
    "|||||", "WTS %s %d %%", "WTS [" .. string.rep("[", 200), "wts 5g 5g 5g 5g 5g 5g 5g 5g 5g 5g 5g 5g",
    "WTS \127\127\127 1g", "", " ", "WTS 1e999g", "WTS -5g", "WTS 0x10g", "WTS 5g" .. string.rep(",", 300),
  }
  for i, text in ipairs(nasty) do FM.chat(frame, text, "Bad" .. i) end
  FM.tick(10)
  FM.eq(ns.Log.count, 0, "no errors: " .. tostring(ns.Log.last[1]))
  for _, l in ipairs(ns.ListingStore.all()) do
    FM.ok(ns.ListingModel.validate(l), "every stored listing is valid")
    FM.ok(l.price_copper == nil or l.price_copper <= ns.C.MAX_PRICE_COPPER, "price in range")
  end
end

function T.a_burst_of_chat_is_spread_over_ticks()
  local ns, frame = boot()
  for i = 1, 60 do FM.chat(frame, "WTS " .. link(i, "Item " .. i) .. " 5g", "S" .. i) end
  FM.tick(1)
  FM.ok(ns.Events.stats.read <= 6, "at most a few lines per tick, read " .. ns.Events.stats.read)
  FM.tick(20)
  FM.eq(ns.ListingStore.count(), 60, "all read in the end")
end

function T.own_messages_are_recognised()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "Tester Testsson")
  FM.chat(frame, "WTS " .. link(2, "B") .. " 5g", "Somebody Else", { guid = "Player-1-0000ABCD" })
  FM.chat(frame, "WTS " .. link(3, "C") .. " 5g", "Tester", { guid = "Player-1-99999999" })
  FM.tick(2)
  local own = 0
  for _, l in ipairs(ns.ListingStore.all()) do if l.is_own then own = own + 1 end end
  FM.eq(own, 2, "by name when no guid is given, by guid when it is; a namesake with another guid is not me")
end

function T.window_builds_and_shows_listings_with_the_plain_list()
  ScrollUtil, CreateScrollBoxListLinearView, CreateDataProvider = nil, nil, nil
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.chat(frame, "LFW enchanting crusader your mats 10g", "Chanter")
  FM.tick(1)
  SlashCmdList.FOREVERMARKETPLACE("")
  FM.eq(ns.Log.count, 0, "no errors: " .. tostring(ns.Log.last[1]))
  FM.ok(ns.MainWindow.isShown(), "window is shown")
  FM.ok(ForeverMarketplaceFrame, "frame exists")
  for i = 1, #ForeverMarketplaceFrame.tabButtons do
    ForeverMarketplaceFrame.tabButtons[i]._scripts.OnClick(ForeverMarketplaceFrame.tabButtons[i])
  end
  FM.eq(ns.Log.count, 0, "no errors after visiting every tab: " .. tostring(ns.Log.last[1]))
  SlashCmdList.FOREVERMARKETPLACE("")
  FM.eq(ns.MainWindow.isShown(), false, "closed again")
end

function T.window_builds_with_the_scroll_box_and_fills_rows()
  FM.installScrollBox()
  local ns, frame = boot()
  FM.chat(frame, "WTS 3x " .. link(14046, "Runecloth Bag") .. " 5g each obo", "Seller One")
  FM.tick(1)
  SlashCmdList.FOREVERMARKETPLACE("")
  FM.eq(ns.Log.count, 0, "no errors: " .. tostring(ns.Log.last[1]))
  local row = FM.newFrame("Button")
  local browse
  for _, f in ipairs(FM.frames) do if f.Filter and f.results then browse = f end end
  browse.list.view.init(row, ns.ListingStore.all()[1])
  FM.eq(ns.Log.count, 0, "row filled without error: " .. tostring(ns.Log.last[1]))
  FM.ok(row.name._text:find("Runecloth Bag", 1, true), "name shown")
  FM.ok(row.price._text:find("5", 1, true), "price shown")
  FM.eq(row.seller._text, "Seller One", "player shown")
  row._scripts.OnClick(row)
  FM.eq(ns.Log.count, 0, "selecting a row: " .. tostring(ns.Log.last[1]))
end

function T.window_survives_missing_templates()
  FM.missingTemplates = { ButtonFrameTemplate = true, PanelTabButtonTemplate = true, SearchBoxTemplate = true,
    WowStyle1DropdownTemplate = true, UIPanelButtonTemplate = true, UICheckButtonTemplate = true,
    InsetFrameTemplate = true, WowScrollBoxList = true, MinimalScrollBar = true }
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "S")
  FM.tick(1)
  SlashCmdList.FOREVERMARKETPLACE("")
  FM.missingTemplates = nil
  FM.eq(ns.Log.count, 0, "no errors: " .. tostring(ns.Log.last[1]))
  FM.ok(ns.MainWindow.isShown(), "window is shown with plain widgets")
end

function T.whisper_is_prefilled_and_never_sent_by_the_addon()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.tick(1)
  local l = ns.ListingStore.all()[1]
  FM.eq(ns.ListingDetails.whisperText(l), "Hi! Is your Runecloth Bag for 5g each still available?", "text")
  ns.ListingDetails.openWhisper(l)
  FM.eq(#FM.whispers, 1, "one chat box opened")
  FM.eq(FM.whispers[1].name, "Seller One", "to the poster")
end

function T.detail_lines_say_what_the_message_said()
  local ns, frame = boot()
  FM.chat(frame, "LFW Enchanting Crusader your mats + 10g", "Chanter")
  FM.tick(1)
  local l = ns.ListingStore.all()[1]
  local text = {}
  for _, line in ipairs(ns.ListingDetails.lines(l, FM.now)) do text[#text + 1] = line[1] end
  local all = table.concat(text, "\n")
  FM.ok(all:find("Profession: Enchanting", 1, true), "profession")
  FM.ok(all:find("Service: Crusader", 1, true), "service")
  FM.ok(all:find("you provide", 1, true), "materials")
  FM.ok(all:find("Chanter", 1, true), "player")
end

function T.developer_logs_are_off_by_default_and_hold_no_names()
  local ns, frame = boot()
  FM.chat(frame, "WTS somethingstrange", "Private Name")
  FM.tick(1)
  FM.eq(ForeverMarketplaceDB.corpus, nil, "nothing collected by default")
  FM.eq(ForeverMarketplaceDB.review, nil, "nothing logged by default")
  SlashCmdList.FOREVERMARKETPLACE("collect on")
  SlashCmdList.FOREVERMARKETPLACE("dev on")
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "Private Name")
  FM.chat(frame, "wts 5g 6g 7g what is this", "Private Name")
  FM.tick(1)
  FM.eq(#ForeverMarketplaceDB.corpus, 2, "collected")
  for _, row in ipairs(ForeverMarketplaceDB.corpus) do
    FM.eq(row:find("Private Name", 1, true), nil, "no poster name in the corpus")
    FM.ok(row:find("|P1|", 1, true), "a number instead of the name")
  end
  for _, row in ipairs(ForeverMarketplaceDB.review or {}) do
    FM.eq(row:find("Private Name", 1, true), nil, "no poster name in the review log")
  end
  SlashCmdList.FOREVERMARKETPLACE("collect off")
  FM.chat(frame, "WTS " .. link(2, "B") .. " 5g", "Private Name")
  FM.tick(1)
  FM.eq(#ForeverMarketplaceDB.corpus, 2, "collection stopped")
end

function T.slash_test_explains_a_message()
  local ns = boot()
  SlashCmdList.FOREVERMARKETPLACE("test WTB 20x [Thorium Bar] 12g stack")
  local out = table.concat(FM.printed, "\n")
  FM.ok(out:find("BUY", 1, true), "type printed: " .. out)
  FM.ok(out:find("12g", 1, true), "price printed")
  SlashCmdList.FOREVERMARKETPLACE("test hello there")
  FM.ok(table.concat(FM.printed, "\n"):find("Not read as a listing", 1, true), "non-listing explained")
  SlashCmdList.FOREVERMARKETPLACE("status")
  SlashCmdList.FOREVERMARKETPLACE("nonsense")
  FM.eq(ns.Log.count, 0, "no errors")
end

function T.settings_change_what_is_shown()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(1, "A") .. " 5g", "Tester Testsson")
  FM.chat(frame, "wtb a life", "Joker")
  FM.tick(1)
  FM.installScrollBox()
  SlashCmdList.FOREVERMARKETPLACE("")
  local view
  for _, f in ipairs(FM.frames) do if f.Filter and f.results then view = f end end
  FM.ok(view, "browse view")
  view:Refresh()
  FM.eq(#view.results, 1, "the unsure listing is hidden by default")
  ns.DB.config().showUnsure = true
  view:Refresh()
  FM.eq(#view.results, 2, "shown when asked for")
  ns.DB.config().showOwn = false
  view:Refresh()
  FM.eq(#view.results, 1, "own listing hidden")
  FM.eq(ns.Log.count, 0, "no errors: " .. tostring(ns.Log.last[1]))
end

function T.both_toc_files_list_the_same_existing_files()
  local root = FM_TEST_ROOT .. "/ForeverMarketplace/"
  local function read(name)
    local fh = assert(io.open(root .. name, "rb"))
    local s = fh:read("*a"):gsub("\r", "")
    fh:close()
    return s
  end
  FM.eq(read("ForeverMarketplace.toc"), read("ForeverMarketplace_Forever.toc"), "toc files")
  local version = read("ForeverMarketplace.toc"):match("## Version: (%S+)")
  local ns = boot()
  FM.eq(version, ns.VERSION, "toc version equals the code's version")
end

return T
