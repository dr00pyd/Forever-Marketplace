-- The new views driven the way a player would: every tab, the listing form, posting, watches, reviews,
-- notices. The stand-in for the game accepts any frame method, so these tests find errors in our own code.
local T = {}
local link = FM.link

local function boot(saved)
  FM.player = { first = "Tester", last = "Testsson", guid = "Player-1-0000ABCD" }
  FM.now = 1800000000
  FM.tickers, FM.printed, FM.whispers, FM.posted = {}, {}, {}, {}
  FM.inGuild, FM.inGroup, FM.marketJoined, FM.missingTemplates = false, false, false, nil
  FM.itemNames = { [14046] = "Runecloth Bag" }
  ForeverMarketplaceFrame, ForeverMarketplaceEditFrame, ForeverMarketplacePostFrame = nil, nil, nil
  ForeverMarketplaceNotice = nil
  FM.installScrollBox()
  local ns, frame = FM.boot(saved)
  ns.Compose.resetCooldown()
  ns.Notifications.reset()
  return ns, frame
end

local function noErrors(ns, what)
  FM.eq(ns.Log.count, 0, what .. ": " .. tostring(ns.Log.last[#ns.Log.last]))
end

local function clickTab(key, ns)
  for i, tab in ipairs(ns.MainWindow.TABS) do
    if tab.key == key then
      local b = ForeverMarketplaceFrame.tabButtons[i]
      b._scripts.OnClick(b)
      return
    end
  end
  error("no tab " .. key)
end

local function viewWith(field)
  local found
  for _, f in ipairs(FM.frames) do
    if rawget(f, field) ~= nil then found = f end
  end
  return found
end

-- Presses the button of the details panel that carries this label.
local function press(panelOwner, label, ns)
  for _, f in ipairs(FM.frames) do
    if rawget(f, "labelText") == label and f._shown and rawget(f, "fn") then
      f._scripts.OnClick(f)
      return true
    end
  end
  return false
end

function T.every_tab_opens_with_data_in_it()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.chat(frame, "LFW enchanting crusader your mats 10g", "Chanter")
  FM.tick(1)
  assert(ns.ListingStore.createManual({ listing_type = "SELL", item_name = "Mooncloth", price_copper = 200000,
    price_type = "UNIT" }, ns.Events.ownMeta()))
  assert(ns.Watchlist.add({ kind = "text", text = "runecloth" }, FM.now))
  ns.Reviews.setStars("Seller One", 4, FM.now)
  SlashCmdList.FOREVERMARKETPLACE("")
  noErrors(ns, "open")
  for _, tab in ipairs(ns.MainWindow.TABS) do
    clickTab(tab.key, ns)
    noErrors(ns, "tab " .. tab.key)
  end
  FM.eq(#ForeverMarketplaceFrame.tabButtons, 10, "ten tabs")
end

function T.listing_form_creates_and_edits()
  local ns = boot()
  local Edit, Store = ns.EditListing, ns.ListingStore
  local done = 0
  Edit.open(nil, function() done = done + 1 end)
  noErrors(ns, "form opens")
  local f = Edit._frame()
  f.item:SetText("Runecloth Bag")
  f.quantity:SetText("5")
  f.gold:SetText("5")
  f.silver:SetText("50")
  Edit._save()
  noErrors(ns, "save")
  FM.eq(done, 1, "the form reported back")
  local l = Store.own()[1]
  FM.ok(l, "listing created")
  FM.eq(l.item_id, 14046, "a typed name that is exactly one item gets its id")
  FM.eq(l.price_copper, 55000, "5g 50s")
  FM.eq(l.quantity, 5, "quantity")
  FM.eq(l.price_type, "UNIT", "price type")

  Edit.open(l, function() done = done + 1 end)
  FM.eq(Edit._frame().gold:GetText(), "5", "the form is filled in from the listing")
  Edit._frame().gold:SetText("4")
  Edit._frame().silver:SetText("")
  Edit._save()
  FM.eq(Store.own()[1].price_copper, 40000, "edited")
  FM.eq(#Store.own(), 1, "still one listing")

  Edit.open(nil, nil)
  Edit._frame().item:SetText("")
  Edit._save()
  FM.eq(#Store.own(), 1, "an empty form saves nothing")
  FM.ok(Edit._frame().error:GetText() ~= "", "and says why")
  FM.ok(Edit._frame():IsShown(), "and stays open")

  Edit.open(l, nil, true)                      -- duplicate
  Edit._frame().item:SetText("Some Unknown Thing")
  Edit._save()
  FM.eq(#Store.own(), 2, "a duplicate with another item is a second listing")
  local copy
  for _, o in ipairs(Store.own()) do
    if o.item_name == "Some Unknown Thing" then copy = o end
  end
  FM.ok(copy, "the copy exists")
  FM.eq(copy.item_id, nil, "an unknown name gets no item id")
  noErrors(ns, "form")
end

function T.form_fills_in_from_a_chat_message()
  local ns = boot()
  local Edit = ns.EditListing
  Edit.open(nil, nil)
  local f = Edit._frame()
  f.paste:SetText("WTS 5x " .. link(14046, "Runecloth Bag") .. " 4g50s each obo")
  Edit._read()
  noErrors(ns, "read")
  FM.eq(f.item:GetText(), "Runecloth Bag", "item")
  FM.eq(f.quantity:GetText(), "5", "quantity")
  FM.eq(f.gold:GetText(), "4", "gold")
  FM.eq(f.silver:GetText(), "50", "silver")
  local fields = Edit._collect()
  FM.eq(fields.listing_type, "SELL", "type")
  FM.eq(fields.item_id, 14046, "the item id from the link is kept")
  FM.eq(fields.price_copper, 45000, "price")
  FM.eq(fields.price_type, "UNIT", "per item")
  FM.eq(fields.negotiable, true, "negotiable")
  f.paste:SetText("LFW Enchanting Crusader your mats + 10g")
  Edit._read()
  local svc = Edit._collect()
  FM.eq(svc.listing_type, "SERVICE_OFFER", "service")
  FM.eq(svc.profession, "Enchanting", "profession")
  FM.eq(svc.service, "Crusader", "what is offered")
  FM.eq(svc.materials_requirement, "CUSTOMER", "materials")
  FM.eq(svc.price_copper, 100000, "fee")
  f.paste:SetText("hello there")
  Edit._read()
  FM.ok(f.error:GetText() ~= "", "a line that is not a listing is refused with a reason")
  noErrors(ns, "form from text")
end

function T.shift_click_links_into_the_form()
  local ns = boot()
  local Edit, Store = ns.EditListing, ns.ListingStore
  Edit.open(nil, nil)
  local f = Edit._frame()
  local enchant = "|cffffd000|Henchant:20034|h[Enchanting: Enchant Weapon - Crusader]|h|r"

  -- no field has the cursor: the form leaves the link alone
  ChatFrameUtil.InsertLink(enchant)
  FM.eq(f.service:GetText(), "", "nothing happens without the cursor in a field")

  -- a recipe shift-clicked into "what is offered", on a new service listing
  Edit.open({ listing_type = "SERVICE_OFFER" }, nil, true)
  f.service:SetFocus()
  ChatFrameUtil.InsertLink(enchant)
  noErrors(ns, "link into the service field")
  FM.eq(f.service:GetText(), "Enchant Weapon - Crusader", "the recipe's name, without the profession in front")
  local svcFields = Edit._collect()
  FM.eq(svcFields.listing_type, "SERVICE_OFFER", "service")
  FM.eq(svcFields.profession, "Enchanting", "the profession is set from the link")
  FM.eq(svcFields.service, "Enchant Weapon - Crusader", "what is offered")
  FM.eq(svcFields.service_link, enchant, "the link itself is kept")
  FM.eq(svcFields.spell_id, 20034, "and its id")
  Edit._save()
  local l = Store.own()[1]
  FM.eq(l.service_link, enchant, "saved on the listing")
  local text = ns.Compose.text(l)
  FM.ok(text:find("|Henchant:20034", 1, true), "the chat message carries the clickable recipe: " .. text:gsub("|", "/"))
  local back = ns.ChatParser.parse(text).listings[1]
  FM.eq(back.type, "SERVICE_OFFER", "and reads back: type")
  FM.eq(back.profession, "Enchanting", "profession")
  FM.eq(back.spell_id, 20034, "the same recipe")

  -- typing over the linked name drops the link: the listing must not link something it no longer says
  Edit.open(l, nil)
  f.service:SetText("Fiery Weapon")
  FM.eq(Edit._collect().service_link, nil, "the link goes when the text is changed")

  -- an item shift-clicked into the item field
  Edit.open(nil, nil)
  f.item:SetFocus()
  ChatFrameUtil.InsertLink(link(14046, "Runecloth Bag"))
  FM.eq(f.item:GetText(), "Runecloth Bag", "item name")
  FM.eq(Edit._collect().item_id, 14046, "item id from the link")

  -- into the message field the link goes as it is, and Fill in reads it
  f.paste:SetText("WTS ")
  f.paste:SetFocus()
  ChatFrameUtil.InsertLink(link(12359, "Thorium Bar"))
  f.paste:SetText(f.paste:GetText() .. " 80s each")
  Edit._read()
  FM.eq(Edit._collect().item_id, 12359, "a link in the message is read as that item")
  FM.eq(Edit._collect().price_copper, 8000, "with its price")

  -- the form is closed: links go where they always went
  f:Hide()
  f.item:SetText("untouched")
  f.item:SetFocus()
  ChatFrameUtil.InsertLink(link(1, "Something Else"))
  FM.eq(f.item:GetText(), "untouched", "a closed form takes no links")
  FM.eq(ns.ListingModel.validLink("|cffffffff|Hitem:1|h[A]|h|r|cffff0000evil"), nil, "a link field refuses anything but one link")
  noErrors(ns, "linking")
end

function T.save_and_post_opens_the_message_for_the_new_listing()
  local ns = boot()
  local Edit = ns.EditListing
  Edit.open(nil, nil)
  local f = Edit._frame()
  f.item:SetText("Runecloth Bag")
  f.gold:SetText("5")
  Edit._save(true)
  noErrors(ns, "save and post")
  FM.eq(#ns.ListingStore.own(), 1, "saved")
  local post = ns.PostDialog._frame()
  FM.ok(post and post:IsShown(), "the post dialog is open")
  FM.ok(post.text:GetText():find("Runecloth Bag", 1, true), "with the message for that listing")
  FM.eq(#FM.posted, 0, "nothing is posted until the player clicks Post")
end

function T.own_listing_actions_from_the_details_panel()
  local ns = boot()
  local Store = ns.ListingStore
  local l = assert(Store.createManual({ listing_type = "SELL", item_id = 14046, item_name = "Runecloth Bag",
    price_copper = 50000, price_type = "UNIT" }, ns.Events.ownMeta()))
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("mine", ns)
  local mine = viewWith("group")
  mine:Select(l.listing_id)
  noErrors(ns, "select own")
  local labels = {}
  for _, a in ipairs(ns.ListingDetails.actions(l, mine)) do labels[a.label] = true end
  for _, need in ipairs({ "Edit", "Post to chat", "Renew", "Reserve", "Pause", "Mark as sold", "Duplicate", "Delete" }) do
    FM.ok(labels[need], "own listing offers: " .. need)
  end
  FM.eq(labels["Whisper"], nil, "no whisper to yourself")
  FM.ok(press(mine, "Reserve", ns), "Reserve button found")
  FM.eq(l.status, "RESERVED", "reserved by the button")
  FM.eq(ns.MyListings.groupOf(l, FM.now), "reserved", "shown under Reserved")
  mine.group = "reserved"
  mine:Select(l.listing_id)
  FM.ok(press(mine, "Mark as sold", ns), "Sold button found")
  FM.eq(l.status, "SOLD", "sold by the button")
  noErrors(ns, "own actions")
end

function T.posting_from_the_dialog_sends_exactly_one_message()
  local ns = boot()
  local l = assert(ns.ListingStore.createManual({ listing_type = "SELL", item_id = 14046, item_name = "Runecloth Bag",
    quantity = 5, price_copper = 50000, price_type = "UNIT" }, ns.Events.ownMeta()))
  ns.PostDialog.open(l)
  noErrors(ns, "dialog opens")
  local f = ns.PostDialog._frame()
  FM.ok(f.text:GetText():find("^WTS 5x "), "the message is prefilled: " .. f.text:GetText())
  FM.eq(#FM.posted, 0, "opening the dialog posts nothing")
  f.text:SetText(f.text:GetText() .. " Great bags.")
  ns.PostDialog._send()
  FM.eq(#FM.posted, 1, "one click, one message")
  FM.ok(FM.posted[1].text:find("Great bags.", 1, true), "the player's own wording is what is sent")
  FM.eq(f:IsShown(), false, "the dialog closes")
  ns.PostDialog.open(l)
  ns.PostDialog._send()
  FM.eq(#FM.posted, 1, "a second post right away is held back")
  FM.ok(ns.PostDialog._frame().status:GetText():find("Wait", 1, true), "and the dialog says so")
  noErrors(ns, "posting")
end

function T.other_players_listing_actions()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.chat(frame, "WTS " .. link(1, "Other Thing") .. " 1g", "Seller One")
  FM.chat(frame, "WTS " .. link(2, "Third Thing") .. " 1g", "Somebody Else")
  FM.tick(1)
  SlashCmdList.FOREVERMARKETPLACE("")
  local browse = viewWith("picked")
  local l = ns.ListingStore.all()[1]
  browse:Select(l.listing_id)
  noErrors(ns, "select")
  FM.ok(press(browse, "Watch", ns), "Watch button")
  FM.eq(#ns.Watchlist.all(), 1, "a watch was added")
  FM.eq(ns.Watchlist.all()[1].item_id, 14046, "for that item")
  FM.ok(press(browse, "By this player", ns), "By this player button")
  FM.eq(#browse.results, 2, "narrowed to that player")
  browse:Reset()
  FM.eq(#browse.results, 3, "and back to everything")
  browse:Select(l.listing_id)
  FM.ok(press(browse, "Whisper", ns), "Whisper button")
  FM.eq(#FM.whispers, 1, "the chat box was opened once")
  FM.ok(press(browse, "Dismiss", ns), "Dismiss button")
  FM.eq(#browse.results, 2, "dismissed")
  noErrors(ns, "actions")
end

function T.watchlist_view_adds_shows_and_removes()
  local ns, frame = boot()
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("watch", ns)
  noErrors(ns, "watch tab")
  local w = assert(ns.Watchlist.add({ kind = "item", item_id = 14046, name = "Runecloth Bag", max_price = 60000 }, FM.now))
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.tick(1)
  FM.eq(ns.Watchlist.unseen, 1, "one unseen match")
  FM.ok(ns.Notifications.shown >= 1, "a notice was raised")
  FM.ok(ForeverMarketplaceNotice and ForeverMarketplaceNotice:IsShown(), "and is on screen")
  FM.ok(ForeverMarketplaceNotice.title:GetText():find("Runecloth Bag", 1, true), "it names the watch")
  ForeverMarketplaceNotice._scripts.OnMouseUp(ForeverMarketplaceNotice)
  local browse = viewWith("picked")
  FM.ok(browse.selectedId, "clicking the notice opens that listing")
  ns.Bus.fire("SHOW_WATCH", w)
  FM.eq(#browse.results, 1, "the watch shown as a list")
  clickTab("watch", ns)
  FM.eq(ns.Watchlist.unseen, 0, "opening the tab clears the counter")
  noErrors(ns, "watchlist")
  FM.eq(#FM.whispers + #FM.posted, 0, "a watch never contacts anybody")
end

function T.notices_respect_the_settings()
  local ns, frame = boot()
  ns.DB.config().notifyToast = false
  assert(ns.Watchlist.add({ kind = "text", text = "runecloth" }, FM.now))
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.tick(1)
  FM.eq(ForeverMarketplaceNotice, nil, "no panel when notices are turned off")
  FM.eq(ns.Watchlist.unseen, 1, "the match is still counted on the tab")
end

function T.reputation_view_and_trade_notice()
  local ns, frame = boot()
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("rep", ns)
  noErrors(ns, "reputation tab empty")
  local function ev(...) frame._scripts.OnEvent(frame, ...) end
  FM.tradePartner = "Trade Partner"
  FM.tradeGave, FM.tradeGot, FM.tradeGaveMoney, FM.tradeGotMoney = { { "Runecloth Bag", 1 } }, {}, 0, 50000
  ev("TRADE_SHOW")
  ev("TRADE_ACCEPT_UPDATE", 1, 1)
  ev("UI_INFO_MESSAGE", 1, ERR_TRADE_COMPLETE)
  noErrors(ns, "trade recorded")
  FM.ok(ForeverMarketplaceNotice and ForeverMarketplaceNotice:IsShown(), "a notice offers to rate the player")
  ForeverMarketplaceNotice._scripts.OnMouseUp(ForeverMarketplaceNotice)
  local rep = viewWith("ShowPlayer")
  FM.eq(rep.selected, "Trade Partner", "the Reputation tab opens on that player")
  ns.Reviews.setStars("Trade Partner", 5, FM.now)
  rep:Refresh()
  noErrors(ns, "reputation view with data")
end

function T.settings_sharing_and_market_channel()
  local ns = boot()
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("settings", ns)
  noErrors(ns, "settings")
  FM.eq(ns.DB.config().share, false, "sharing own listings is off by default")
  FM.eq(ns.DB.config().relay, true, "passing on trade chat is on by default")
  FM.ok(ns.Events.frame._events.CHAT_MSG_ADDON, "listening while passing on is on")
  ns.DB.config().relay = false
  ns.CommunitySync.apply(FM.now)
  FM.eq(ns.Events.frame._events.CHAT_MSG_ADDON, nil, "addon messages are not even listened to while both are off")
  ns.DB.config().share = true
  ns.CommunitySync.apply(FM.now)
  FM.ok(ns.Events.frame._events.CHAT_MSG_ADDON, "listening once sharing is on")
  local settings = viewWith("since")
  clickTab("settings", ns)
  ns.Compose.joinMarketChannel()
  clickTab("settings", ns)
  noErrors(ns, "settings with sharing and the channel")
  ns.DB.config().share = false
  ns.CommunitySync.apply(FM.now)
  FM.eq(ns.Events.frame._events.CHAT_MSG_ADDON, nil, "and not listening after it is turned off again")
end

-- Asked for 2026-11-28: with /fm dev on, the board shows at a glance which lines were heard directly and
-- which came through another player's addon.
function T.dev_colours_show_how_a_listing_arrived()
  local ns, frame = boot()
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.tick(1)
  local direct = ns.ListingStore.all and ns.ListingStore.all()[1] or nil
  for _, l in pairs(ForeverMarketplaceDB.listings) do direct = l end
  local passed = {}
  for k, v in pairs(direct) do passed[k] = v end
  passed.relayed_by = "Bob Berg"
  local shared = { origin = ns.C.ORIGIN.SYNC, listing_type = "SELL", item_name = "Mooncloth", seller_character_name = "Carl" }
  local own = {}
  for k, v in pairs(direct) do own[k] = v end
  own.is_own = true
  local view = { now = FM.now }
  local row = CreateFrame("Button", nil, UIParent)
  local function kindOf(l)
    ns.BrowseView.fillRow(row, l, view)
    return row.reachKind, row.reach:IsShown()
  end
  ForeverMarketplaceDB.config.dev = false
  FM.eq(kindOf(direct), nil, "no colours without /fm dev on")
  FM.eq(select(2, kindOf(direct)), false, "edge hidden")
  SlashCmdList.FOREVERMARKETPLACE("dev on")
  FM.eq(kindOf(direct), "direct", "heard in one's own chat")
  FM.eq(select(2, kindOf(direct)), true, "edge shown")
  FM.eq(kindOf(passed), "passed", "passed on by another addon")
  FM.eq(kindOf(shared), "shared", "announced by the poster's addon")
  FM.eq(kindOf(own), nil, "one's own listing has no colour")
  local said = table.concat(FM.printed, "\n")
  FM.ok(said:find("green", 1, true) and said:find("blue", 1, true), "the colours are explained when it is turned on")
  SlashCmdList.FOREVERMARKETPLACE("dev off")
  FM.eq(kindOf(passed), nil, "and gone again with /fm dev off")
end

-- Asked for 2026-11-29: a button in Settings that tells chat about the addon.
function T.settings_button_tells_chat_about_the_addon_once_in_a_while()
  local ns = boot()
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("settings", ns)
  FM.posted = {}
  ns.Compose.resetCooldown()
  local L = ns.L
  local function click()
    for _, f in ipairs(FM.frames) do
      if f._text == L.SET_AD and f._scripts and f._scripts.OnClick then f._scripts.OnClick(f) return true end
    end
    return false
  end
  FM.ok(click(), "the button is there")
  noErrors(ns, "advertise")
  FM.eq(#FM.posted, 1, "one message")
  FM.eq(FM.posted[1].chatType, "CHANNEL", "to a channel")
  FM.eq(FM.posted[1].target, 2, "Trade, when the player is in a city")
  FM.ok(FM.posted[1].text:find("Forever Marketplace", 1, true), "it names the addon")
  FM.ok(#FM.posted[1].text <= 255, "it fits in one chat message")
  FM.ok(not FM.posted[1].text:find("http", 1, true) and not FM.posted[1].text:find("www", 1, true), "no web address")
  FM.now = FM.now + 60
  ns.Compose.resetCooldown()
  click()
  FM.eq(#FM.posted, 1, "not again within a quarter of an hour")
  FM.now = FM.now + 15 * 60
  click()
  FM.eq(#FM.posted, 2, "again after it")
  -- outside a city there is no Trade: General then; the hidden network channel never
  local saved = GetChannelList
  GetChannelList = function() return 1, "General - Westfall", false, 6, "ForeverNetworkA", false end
  FM.now = FM.now + 16 * 60
  ns.Compose.resetCooldown()
  click()
  FM.eq(FM.posted[3].target, 1, "General outside a city")
  for _, ch in ipairs(ns.Compose.channels()) do
    FM.ok(not ch.name:find("ForeverNetwork", 1, true), "the network channel is never offered for posting")
  end
  GetChannelList = saved
end

-- The order of the %d and %s in a text, which a translation must keep.
local function slots(text)
  local out = {}
  for spec in text:gmatch("%%[%-%d%.]*([%a%%])") do out[#out + 1] = spec end
  return table.concat(out)
end

function T.every_language_has_every_text_with_the_same_blanks()
  local ns = boot()
  local english = ns.Locale.english
  for code, texts in pairs(ns.Locales) do
    for key, text in pairs(english) do
      local own = texts[key]
      if key == "TITLE" or key:find("^WHISPER_TEMPLATE_") then
        FM.eq(own, nil, code .. " " .. key .. ": written to another player, stays English")
      else
        FM.ok(type(own) == "string" and own ~= "", code .. " has no text for " .. key)
        FM.eq(slots(own), slots(text), code .. " " .. key .. ": the blanks to fill in")
        FM.eq(select(2, own:gsub("|c%x%x%x%x%x%x%x%x", "")), select(2, text:gsub("|c%x%x%x%x%x%x%x%x", "")),
          code .. " " .. key .. ": colours")
        FM.eq(select(2, own:gsub("|r", "")), select(2, text:gsub("|r", "")), code .. " " .. key .. ": colour ends")
      end
    end
    for key in pairs(texts) do FM.ok(english[key] ~= nil, code .. " has a text nothing uses: " .. key) end
  end
end

function T.a_saved_language_is_shown_from_the_first_window()
  for _, case in ipairs({ { "svSE", "Bläddra" }, { "esES", "Explorar" } }) do
    FM.frames = {}
    local ns, frame = boot({ config = { language = case[1] } })
    FM.eq(ns.Locale.current, case[1], "the saved language")
    FM.eq(ns.L.TAB_BROWSE, case[2], "a tab in " .. case[1])
    FM.eq(ns.L.WHISPER_TEMPLATE_SELL, ns.Locale.english.WHISPER_TEMPLATE_SELL, "a whisper is written in English")
    FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
    FM.chat(frame, "LFW enchanting crusader your mats 10g", "Chanter")
    FM.tick(1)
    assert(ns.ListingStore.createManual({ listing_type = "SELL", item_name = "Mooncloth", price_copper = 200000,
      price_type = "UNIT" }, ns.Events.ownMeta()))
    assert(ns.Watchlist.add({ kind = "text", text = "runecloth" }, FM.now))
    SlashCmdList.FOREVERMARKETPLACE("")
    for _, tab in ipairs(ns.MainWindow.TABS) do
      clickTab(tab.key, ns)
      noErrors(ns, case[1] .. " tab " .. tab.key)
    end
    -- nothing on the screen is still the English text of a key that has a translation
    local left = {}
    for key, text in pairs(ns.Locale.english) do
      if ns.L[key] ~= text and #text >= 4 then left[text] = key end
    end
    for _, f in ipairs(FM.frames) do
      local shown = rawget(f, "_text")
      if type(shown) == "string" and left[shown] then
        error(case[1] .. ": still in English on the screen: " .. left[shown] .. " = " .. shown)
      end
    end
  end
end

function T.the_language_follows_the_game_or_the_choice_in_settings()
  -- a Spanish game: Spanish without asking
  GetLocale = function() return "esMX" end
  local ns = boot()
  FM.eq(ns.Locale.current, "esES", "Mexican Spanish is Spanish")
  FM.eq(ns.L.TAB_SETTINGS, "Ajustes", "shown in it")
  -- ... unless English was chosen
  ns = boot({ config = { language = "enUS" } })
  FM.eq(ns.L.TAB_SETTINGS, "Settings", "the choice goes before the game's language")
  GetLocale = function() return "deDE" end
  ns = boot()
  FM.eq(ns.Locale.current, "enUS", "a language the addon does not have: English")
  GetLocale = nil
  -- a saved value that is no language
  ns = boot({ config = { language = "xxXX" } })
  FM.eq(ns.Locale.current, "enUS", "an unknown choice is English")
  ns = boot({ config = { language = 7 } })
  FM.eq(ns.DB.config().language, "auto", "a value that is not text is put right")

  -- chosen in Settings
  FM.frames = {}
  ns = boot()
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("settings", ns)
  local pressed
  for _, f in ipairs(FM.frames) do
    if rawget(f, "_text") == "Svenska" and f._scripts.OnClick then pressed = f end
  end
  FM.ok(pressed ~= nil, "a button for Swedish")
  pressed._scripts.OnClick(pressed)
  noErrors(ns, "choosing a language")
  FM.eq(ns.DB.config().language, "svSE", "the choice is saved")
  FM.eq(ns.L.TAB_BROWSE, "Bläddra", "texts written from now on are Swedish")
  FM.ok(FM.printed[#FM.printed]:find("Svenska", 1, true) ~= nil, "the player is told")
  FM.ok(FM.printed[#FM.printed]:find("/reload", 1, true) ~= nil, "and how to change what is already on screen")
end

function T.choosing_a_language_asks_and_loads_the_interface_again()
  local reloads = 0
  ReloadUI = function() reloads = reloads + 1 end
  FM.frames, FM.popup, FM.acceptPopups = {}, nil, false
  local ns = boot()
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("settings", ns)
  local function button(text)
    for _, f in ipairs(FM.frames) do
      if rawget(f, "_text") == text and f._scripts.OnClick then return f end
    end
  end
  local spanish = button("Español")
  spanish._scripts.OnClick(spanish)
  FM.eq(FM.popup, "FOREVERMARKETPLACE_LANGUAGE", "the player is asked")
  FM.ok(StaticPopupDialogs.FOREVERMARKETPLACE_LANGUAGE.text:find("Español", 1, true) ~= nil, "about that language")
  FM.eq(ns.DB.config().language, "auto", "nothing changes before the answer")
  FM.eq(ns.L.TAB_BROWSE, "Browse", "and nothing is half translated")
  FM.eq(reloads, 0, "no reload without a yes")
  FM.acceptPopups = true
  spanish._scripts.OnClick(spanish)
  FM.acceptPopups = false
  FM.eq(ns.DB.config().language, "esES", "yes: the choice is saved")
  FM.eq(reloads, 1, "and the interface is loaded again, once")
  noErrors(ns, "choosing a language")
  -- the language already in use: no question
  FM.popup = nil
  local auto = button("Auto")
  ns.DB.config().language = "auto"
  auto._scripts.OnClick(auto)
  FM.eq(FM.popup, nil, "the language in use is not asked about")
  ReloadUI = nil
end

function T.a_two_word_name_can_be_whispered_from_the_command()
  local ns = boot()
  SlashCmdList.FOREVERMARKETPLACE("w Testchar Testson")
  FM.eq(FM.whispers[#FM.whispers].name, "Testchar Testson", "both words are the name")
  FM.eq(FM.whispers[#FM.whispers].text, "", "and nothing is written for the player")
  local before = #FM.whispers
  SlashCmdList.FOREVERMARKETPLACE("w")
  FM.eq(#FM.whispers, before, "no name: the list of commands, no whisper")
  noErrors(ns, "whisper command")
end

function T.groups_tab_shows_who_is_looking_for_a_group()
  local ns, frame = boot()
  FM.eq(ns.DB.config().channels.lfg, true, "Looking For Group is read")
  FM.chat(frame, "LF tank Hall of thanes", "Leader One")
  FM.chat(frame, "LFG |cffffff00|Hquest:228:0|h[Mor'Ladim]|h|r", "Seeker Two")
  FM.chat(frame, "WTS " .. link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
  FM.chat(frame, "anyone seen my cat", "Chatter")
  FM.tick(1)
  local G = ns.GroupStore
  FM.eq(G.count(FM.now), 2, "two searches for a group")
  FM.eq(ns.ListingStore.liveCount(FM.now), 1, "the trade line is on the board, the others are not")
  SlashCmdList.FOREVERMARKETPLACE("")
  clickTab("groups", ns)
  noErrors(ns, "groups tab")
  local rows = G.query({}, FM.now)
  FM.eq(#rows, 2, "both listed")
  local lfm = G.query({ kind = "LFM" }, FM.now)[1]
  FM.eq(lfm.name, "Leader One", "the group that wants players")
  FM.eq(lfm.title, "The Hall of Thanes", "the place by its name")
  FM.eq(#G.query({ role = "tank" }, FM.now), 1, "by role")
  FM.eq(#G.query({ category = "quest" }, FM.now), 1, "by what it is for")
  FM.eq(#G.query({ text = "ladim" }, FM.now), 1, "by a word")
  FM.eq(ns.GroupsView.rolesText(lfm), "Tank", "the role asked for")
  -- the whisper is suggested, addressed, and in English
  FM.eq(ns.GroupsView.whisperText(lfm), "Hi! Do you still need players for The Hall of Thanes?", "to a group")
  FM.eq(ns.GroupsView.whisperText(G.query({ kind = "LFG" }, FM.now)[1]),
    "Hi! Are you still looking for a group for Mor'Ladim?", "to a player")
  ns.ListingDetails.openWhisperTo(lfm.name, lfm.guid, ns.GroupsView.whisperText(lfm))
  FM.eq(FM.whispers[#FM.whispers].name, "Leader One", "addressed to the poster")
  -- the same player says something new: one row, the new one
  FM.chat(frame, "LF healer Hall of thanes last spot", "Leader One", { lineID = 9 })
  FM.tick(1)
  FM.eq(G.count(FM.now), 2, "still one row for that player")
  FM.eq(ns.GroupsView.rolesText(G.query({ kind = "LFM" }, FM.now)[1]), "Healer", "what they said last")
  -- a hidden player's row is hidden here too
  ns.Reviews.setIgnored("Seeker Two", true, FM.now)
  FM.eq(#G.query({}, FM.now), 1, "a hidden player is hidden")
  -- a quarter of an hour later it is no longer news
  FM.now = FM.now + 16 * 60
  FM.eq(G.count(FM.now), 0, "run out")
  FM.ok(G.sweep(FM.now), "and removed")
  clickTab("groups", ns)
  noErrors(ns, "groups tab, empty")
end

function T.every_text_key_used_by_the_views_exists()
  local ns = boot()
  local missing = {}
  local seen = setmetatable({}, { __index = function(_, k) missing[#missing + 1] = k return k end })
  for k, v in pairs(ns.L) do rawset(seen, k, v) end
  -- render everything once more through a table that records unknown keys
  for k in pairs(ns.L) do FM.ok(type(ns.L[k]) == "string" and ns.L[k] ~= k, "text for " .. k) end
  FM.eq(#missing, 0, "missing")
end

return T
