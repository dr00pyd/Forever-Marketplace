-- Forever Marketplace - turns one chat message into zero or more listings.
-- Pure Lua, no WoW API. Rules above all others:
--   * a price is never guessed: when it is unclear which item a price belongs to, no item gets it;
--   * an item id is never guessed: it comes from a link or an exact, unique name match;
--   * every field carries its own confidence (listing.conf), and the listing's overall confidence is the
--     lowest of them.
local _, ns = ...
local C = ns.C
local N = ns.Normalizer
local P = ns.PriceParser
local Q = ns.QuantityParser
local I = ns.IntentParser
local S = ns.ServiceParser
local It = ns.ItemParser
local Lang = ns.Lang
local T = C.TYPE

local Chat = {}
ns.ChatParser = Chat

-- Is this bracketed text an item name? Not when it is a trade word, a tag, a price, an amount or an advert.
N.bracketIsName = function(low)
  if Lang.Terms.BRACKET_TAGS[low] then return false end
  if low:find("^%d+%.") then return false end                     -- "[2. Trade]"
  if #I.find(low) > 0 and not low:find("%s") then return false end   -- "[WTS]", "[Selling]"
  if I.looksLikeGroupOrGuild(low) or I.looksLikeRMT(low) then return false end
  if #P.find(low) > 0 or #Q.find(low) > 0 then return false end   -- "[10g ea]", "[x20]"
  if I.hasContact(low) and #low < 12 then return false end        -- "[pst]", "[/w me]"
  if #low <= 14 and low:find("%f[%a]mats?%s*$") then return false end  -- "[my Mats]", "[your mats]"
  return true
end

local function linksIn(lower, links)
  local out = {}
  for s, idx, e in lower:gmatch("()" .. N.OPEN .. "(%d+)" .. N.CLOSE .. "()") do
    local rec = links[tonumber(idx)]
    if rec then out[#out + 1] = { s = s, e = e - 1, link = rec } end
  end
  return out
end

local function isServiceLink(rec)
  if rec.kind == "enchant" or rec.kind == "spell" or rec.kind == "trade" then return true end
  if rec.bracket then
    -- "[Enchanting]" or "[Alchemy: Transmute: Arcanite]" typed without a link
    local low = N.lower(rec.name)
    local key, ps, pe = S.findProfession(low)
    return key ~= nil and ps == 1 and (pe == #low or low:find("^[%a ]+:%s*%S") ~= nil)
  end
  return false
end

-- Keeps only the intents that open a real listing, and gives each a confidence. Weak words ("sell",
-- "need", "lf") count only when their part of the message holds a link, a price or a profession.
-- in front of "sell" or "buy" these make it somebody else's doing, or a deal being talked over
local TALK_SUBJECT = { you = true, u = true, they = true, he = true, she = true }
-- "If people buy it for 90g", "its been selling at 45g all week": what something goes for, said in talk
local PRICE_TALK_VERB = { buy = true, buying = true, sell = true, selling = true, sold = true, bought = true }
-- "LF tailor that can craft red mageweave bags": "can craft" there describes who is asked for
local RELATIVE = { that = true, who = true, which = true }
-- "its been selling at 45g": how something has gone, not somebody selling
local BEEN = { been = true, is = true, was = true, were = true, are = true, keeps = true, still = true }
local TRADE_VERB = { buy = true, sell = true }
local ANY_AFTER_VERB = { opening = true, open = true, craft = true, crafting = true, make = true, making = true,
  doing = true, apply = true, applying = true, enchant = true, enchanting = true, unlock = true, unlocking = true }
local WITHIN = { from = true, to = true, ["in"] = true, of = true, ["for"] = true, at = true, with = true }
-- ("don't" ends in "t" once the apostrophe has split it)
local NEGATION = { dont = true, t = true, ["not"] = true, wont = true, didnt = true, never = true, cant = true }
-- "Buying WoW GF, must have [Zesty Clam Meat]": a message about these is a joke, whatever else it links
local JOKE_MESSAGE = { "gf", "bf", "girlfriend", "boyfriend", "nudes" }
local JOKE_GOODS = { pics = true, pic = true, nudes = true, kidney = true, kidneys = true, virginity = true,
  dignity = true, girlfriend = true, boyfriend = true, grandma = true, grandmother = true }
-- "LF [Mithril Lockbox] open": a linked box and a word for getting it opened
local function wantsOpened(lower)
  local box = false
  for _, name in ipairs(S.linkNames or {}) do
    if name:find("lockbox", 1, true) or name:find("strongbox", 1, true) or name:find("footlocker", 1, true) then
      box = true
    end
  end
  return box and (N.findWord(lower, "open") or N.findWord(lower, "opened") or N.findWord(lower, "unlocked")
    or N.findWord(lower, "opening"))
end
-- True when most neighbouring letters change between small and capital: "WtB aRcAnItE cD".
local function mockingCapitals(text)
  local letters, changes, upper, prev = 0, 0, 0, nil
  for ch in text:gmatch("%a") do
    local isUpper = ch:find("%u") ~= nil
    letters = letters + 1
    if isUpper then upper = upper + 1 end
    if prev ~= nil and prev ~= isUpper then changes = changes + 1 end
    prev = isUpper
  end
  if letters < 8 then return false end
  return changes / (letters - 1) >= 0.7 and upper / letters >= 0.3 and upper / letters <= 0.7
end
local POSSESSIVE = { my = true, mine = true, his = true, her = true, your = true, ur = true, our = true,
  their = true }

-- class names that open a sign: "MAGE SERVICE - Portals, ..."
local SIGN_CLASSES = { mage = true, warlock = true, rogue = true, priest = true, druid = true, hunter = true,
  paladin = true, shaman = true, warrior = true }

local function resolveIntents(lower, intents)
  local questionEnd = I.opensAsQuestion(lower)
  local i = 1
  while i <= #intents do
    local it = intents[i]
    local segEnd = intents[i + 1] and intents[i + 1].s - 1 or #lower
    local seg = lower:sub(it.e + 1, segEnd)
    local keep = true
    it.conf = it.abbr and 1 or (it.strong and 0.9 or 0.7)
    local before = lower:sub(1, it.s - 1):match("(%a+)%s*$")
    if it.follow and i > 1 then
      keep = false                 -- "LF blacksmith who can make [X]": one request, not two
    elseif not it.strong and not it.abbr and TRADE_VERB[it.word] and NEGATION[before or ""] then
      keep = false                 -- "what are you gonna do if i dont buy your LW?": not buying is not buying
    elseif it.word == "paying" and it.s > 2 then
      keep = false                 -- "LF enchanter, paying 5g": the price of the request, not a new one.
                                   -- Only "Paying 1g for a portal to IF", at the start, opens a request.
    elseif it.word == "any" and seg:find("^%s*%a+%s*:") then
      keep = false                 -- "Any Enchant: Leveling, Professions & Endgame!": a heading in an offer
    elseif it.word == "can craft" and i > 1 and lower:find("?", 1, true)
        and (intents[i - 1].type == "LF" or intents[i - 1].type == T.SERVICE_REQUEST) then
      keep = false                 -- "Any Engineer can craft Hi-Explosive Bomb?": part of the question
    elseif it.word == "crafting" and i > 1 and intents[i - 1].type == T.SERVICE_OFFER then
      keep = false                 -- "LFW [Blacksmithing] - Crafting [A] & [B]": what the offer makes
    elseif it.word == "any" and i > 1 and WITHIN[before or ""] then
      keep = false                 -- "selling portals from any city to any other city": not a question
    elseif it.word == "any" and before and ANY_AFTER_VERB[before] then
      keep = false                 -- "Opening ANY lockbox in Stormwind": what is offered, not a question
    elseif (it.word == "need" or it.word == "needs") and seg:find("^%s*to%f[%A]") then
      keep = false                 -- "LF Blacksmith needs to put my [Mithril Spurs] ...": part of the request
    elseif not it.strong and not it.abbr and (TALK_SUBJECT[before or ""]
        or (before == "i" and TRADE_VERB[it.word] and seg:find("^%s*it%f[%A]"))
        or (before == "we" and (it.word == "need" or it.word == "needs"))) then
      -- "you sell the items, 1g i buy it from you", "we need lockpickers!": talk, not a listing.
      -- ("I need a portal" is a request and is read as one.)
      keep = false
    elseif not it.abbr and PRICE_TALK_VERB[it.word] and not lower:find(N.OPEN, 1, true)
        and (not it.strong or BEEN[before or ""])
        and (seg:find("^%s*it%f[%A]") or seg:find("^%s*at%s+%d")) then
      keep = false                 -- "buy it for 90g", "selling at 45g all week": a price talked about
    elseif it.word == "looking" and (N.findWord(lower, "guild") or I.looksLikeGroupOrGuild(lower)
        or seg:find("^%s*players%f[%A]") or seg:find("^%s*members%f[%A]") or seg:find("^%s*people%f[%A]")) then
      keep = false                 -- "Guild <...> Looking players for Leveling, Professions ...": recruiting
    elseif i > 1 and RELATIVE[before or ""] and it.type == T.SERVICE_OFFER then
      keep = false                 -- "LF tailor that can craft ...": part of the request
    elseif questionEnd and not it.strong and it.s <= questionEnd then
      keep = false                 -- "what skill do I need for ...?" asks about the game
    elseif (it.word == "need" or it.word == "needs") and (seg:find("^%s*%d+%s+%a*%s*skill")
        or seg:find("^%s*%d*%s*skill")) then
      keep = false                 -- "you need 250 skill for crusader" states a requirement
    elseif it.type == "LF" then
      local prof = S.findProfession(seg)
      local hasLink = seg:find(N.OPEN, 1, true) ~= nil
      local open = Lang.Intent.OPEN_QUESTION[it.word]
      -- "LOCKPICKER LF!!!": the request word at the end, the craft before it
      if not prof and seg:find("^[%s%p]*$") and it.s > 1 then prof = S.findProfession(lower:sub(1, it.s - 1)) end
      -- "LF someone to craft steam tank controller": the thing names its craft
      if not prof and not hasLink and (N.findWord(seg, "craft") or N.findWord(seg, "make") or N.findWord(seg, "apply")
          or N.findWord(seg, "crafter")) then
        local craft = S.craftOf(seg)
        if craft then
          prof = craft
          it.profHint = craft
        end
      end
      -- "anybody got 3 silver for me (new cooking recipe)": asks for money, not for a crafter
      if open and prof and (seg:find("^%s*got%f[%A]") or N.findWord(seg, "spare")) and #P.find(seg) > 0 then
        prof = nil
        hasLink = false
      end
      -- "can someone tell me what cooking skill gives": asks for an answer, not for a crafter
      if open and prof then
        for _, w in ipairs({ "tell", "know", "knows", "explain", "what", "how", "why", "where", "when" }) do
          if N.findWord(seg, w) then prof = nil end
        end
      end
      if prof then
        it.type = T.SERVICE_REQUEST
        it.conf = 0.9
      elseif wantsOpened(seg) then
        it.type = T.SERVICE_REQUEST        -- "can anyone open [Strong Iron Lockbox]": a box and "open"
        it.conf = 0.85
        it.profHint = "Lockpicking"
      elseif open and not hasLink and N.findWord(seg, "open")
          and (seg:find("%f[%a]box") or seg:find("lockbox", 1, true)) then
        it.type = T.SERVICE_REQUEST        -- "Can some one open 2 boxes for me please"
        it.conf = 0.8
        it.profHint = "Lockpicking"
      elseif hasLink and not open then
        it.type = T.BUY
        it.conf = 0.8
      elseif not hasLink and not open and (it.word == "lf" or it.word == "looking for")
          and (seg:find("%f[%a]water[%s%p]*$") or seg:find("%f[%a]food[%s%p]*$")
            or seg:find("%f[%a]water%s+pl[sz]%a*[%s%p]*$") or seg:find("%f[%a]food%s+pl[sz]%a*[%s%p]*$")) then
        it.type = T.BUY                    -- "LF 55 mage water": what mages hand out, asked for by name
        it.conf = 0.7
      elseif not hasLink and it.word ~= "need" and it.word ~= "needs"
          and (S.enchantHint(seg) or (open and S.enchantHint((seg:gsub("^%s*with%s+", ""))))) then
        -- also "anyone with 25 agility on wep?"
        it.type = T.SERVICE_REQUEST        -- "LF Revelation", "LF +3 stats on chest"
        it.conf = 0.8
        it.profHint = "Enchanting"
      else
        keep = false
      end
    elseif it.type == "OFFER" then
      -- "anyone wants portals?": the speaker offers it
      local prof = S.findProfession(seg)
      local hasLink = seg:find(N.OPEN, 1, true) ~= nil
      if prof then
        it.type = T.SERVICE_OFFER
        it.conf = 0.8
      elseif hasLink then
        it.type = T.SELL
        it.conf = 0.7
      else
        keep = false
      end
    elseif not it.strong then
      local hasLink = seg:find(N.OPEN, 1, true) ~= nil
      local hasPrice = #P.find(seg) > 0 or P.isFree(seg)
      local prof = S.findProfession(seg)
      local _, whose = S.takeMaterials(seg)
      if not (hasLink or hasPrice or prof or whose) then keep = false end
    end
    if keep and not Lang.Intent.OPEN_QUESTION[it.word] and not it.word:find("^any") and I.isAsking(lower, it) then
      -- "anyone selling X?" is a request; "anyone need an enchant?" is an offer
      local other = { [T.SELL] = T.BUY, [T.BUY] = T.SELL, [T.SERVICE_REQUEST] = T.SERVICE_OFFER }
      if other[it.type] and (it.type ~= T.SERVICE_REQUEST or it.word == "need" or it.word == "needs") then
        it.type = other[it.type]
        it.asking = true
        it.conf = 0.85
      end
    end
    if keep then
      i = i + 1
    else
      table.remove(intents, i)
    end
  end
  return intents
end

local function newListing(ltype, ctx)
  return {
    type = ltype,
    negotiable = false,
    conf = { intent = ctx and ctx.intentConf or 0.5 },
    flags = {},
  }
end

-- price confidence: how sure we are that THIS price belongs to THIS listing
local function applyPrice(l, price, conf)
  l.price_copper = price.copper
  l.price_max = price.max
  l.price_type = price.ptype
  if price.negotiable then l.negotiable = true end
  l.conf.price = conf
end

-- Facts that hold for the whole segment: where, how to pay, open to offers.
local function segmentFacts(text, lower)
  local facts = {}
  if P.isNegotiable(lower) then facts.negotiable = true end
  for _, w in ipairs(Lang.Payment.FIRM) do
    if N.findWord(lower, w) then facts.firm = true end
  end
  for method, words in pairs(Lang.Payment.METHODS) do
    for _, w in ipairs(words) do
      if N.findWord(lower, w) then facts.payment_method = facts.payment_method or method end
    end
  end
  -- a place: in capitals ("IF"), or after "to", "in", "at", "@"
  local pos = 1
  while not facts.location do
    local s, e = lower:find("[%a']+", pos)
    if not s then break end
    local w = lower:sub(s, e)
    local place = Lang.Locations[w]
    if place then
      local ok = true
      if Lang.LOCATION_NEEDS_CONTEXT[w] then
        local before = lower:sub(math.max(1, s - 4), s - 1)
        local written = text:sub(s, e)
        ok = written == written:upper() or before:find("to%s+$") ~= nil or before:find("in%s+$") ~= nil
          or before:find("at%s+$") ~= nil or before:find("@%s*$") ~= nil
        -- the word "if" in capitals at the start of a sentence is still just "if"
        if ok and w == "if" and lower:find("^%s+%a+%s+%a", e + 1) and not before:find("%a") then ok = false end
      end
      if ok then facts.location = place end
    end
    pos = e + 1
  end
  return facts
end

local function applyFacts(l, facts)
  if facts.negotiable and not facts.firm then l.negotiable = true end
  if facts.firm then l.firm = true; l.negotiable = false end
  l.payment_method = facts.payment_method
  l.location = facts.location
end

-- The listing's overall confidence is its weakest field.
local function finish(l)
  local lowest = 1
  for _, v in pairs(l.conf) do
    if v < lowest then lowest = v end
  end
  if l.flags.price_ambiguous then lowest = math.min(lowest, 0.6) end
  if lowest < 0.05 then lowest = 0.05 end
  l.confidence = lowest
  if l.price_copper and not l.price_type then l.price_type = C.PRICE.UNSPECIFIED end
  return l
end

-- ---------------------------------------------------------------------------------------------------
-- Services
-- ---------------------------------------------------------------------------------------------------
-- "LFW [Enchanting] ... / Ports 50S / HQ WATER": a side service (portal, summon, lockpicking, boost) named
-- next to another profession is its own listing. It takes only what stands directly after it, up to the
-- next separator, so a price there is its price and nobody else's.
-- Returns the listings, the text with those parts masked, and the prices that are left.
local function takeSideServices(text, lower, prices, ltype, ctx)
  local mentions = S.mentions(lower)
  local distinct, count = {}, 0
  for _, m in ipairs(mentions) do
    if not distinct[m.key] then distinct[m.key] = true; count = count + 1 end
  end
  if count < 2 then return {}, lower, prices end
  local out, seen = {}, {}
  for i, m in ipairs(mentions) do
    if S.PURE_SERVICE[m.key] then
      local stop = mentions[i + 1] and mentions[i + 1].s - 1 or #lower
      for _, sep in ipairs({ ",", ";", "/", ". ", " - ", " and ", " & ", " + " }) do
        local cut = lower:find(sep, m.e + 1, true)
        if cut and cut - 1 < stop then stop = cut - 1 end
      end
      local mine, rest = {}, {}
      for _, p in ipairs(prices) do
        if p.s > m.e and p.e <= stop then mine[#mine + 1] = p else rest[#rest + 1] = p end
      end
      prices = rest
      if not seen[m.key] then
        seen[m.key] = true
        local l = newListing(ltype, ctx)
        l.profession = m.key
        l.materials = C.MATS.UNKNOWN
        l.conf.service = 0.9
        if #mine == 1 then
          applyPrice(l, mine[1], 0.9)
          if l.price_type == C.PRICE.UNSPECIFIED then l.price_type = C.PRICE.FEE end
        elseif #mine > 1 then
          l.flags.price_ambiguous = true
        end
        local spanLower = lower:sub(m.e + 1, stop):gsub(N.OPEN .. "%d+" .. N.CLOSE, function(ph)
          return string.rep(N.FILL, #ph)
        end)
        local desc = S.describe(text:sub(m.e + 1, stop), spanLower)
        l.service = desc ~= "" and desc or nil
        out[#out + 1] = l
      end
      lower = N.mask(lower, m.s, stop)
    end
  end
  return out, lower, prices
end

-- A price that is said in passing and is not the price of the service:
--   "exception": "... tips are welcome. Except for [Crusader] - charging 5G" (the price of one thing only)
--   "cost":      "Mats: 2x ... (about 2.3g total on AH)" (what the materials cost)
local function asidePrice(lower, p)
  local before = lower:sub(1, p.s - 1)
  local after = lower:sub(p.e + 1, p.e + 24)
  if before:find("about%s*$") or before:find("around%s*$") or after:find("^%s*total%f[%A]")
      or after:find("^%s*on%s+ah%f[%A]") or after:find("^%s*on%s+the%s+ah%f[%A]") or after:find("^%s*in%s+mats") then
    return "cost"
  end
  if N.findWord(before, "except") then return "exception" end
  -- "your mats or ~30g + tips", "your MATS + tip/fee! / Fiery 5g with my mats": the price of the other way,
  -- with the crafter's materials, not the price of what is offered
  if before:find("%f[%a]or%s*~?%s*$") then return "alternative" end
  return nil
end

-- "attaching [Mithril Spurs]", "apply [Mithril Shield Spike]": things a blacksmith puts on
local function attachedByBlacksmith()
  for _, name in ipairs(S.linkNames or {}) do
    if name:find("spurs", 1, true) or name:find("shield spike", 1, true) or name:find("counterweight", 1, true) then
      return true
    end
  end
  return false
end

local function parseService(text, lower, links, ltype, prices, whose, ctx)
  local offer = ltype == T.SERVICE_OFFER
  local free = P.isFree(lower)     -- read before professions are masked: "any free enchanter" is no price
  local side
  side, lower, prices = takeSideServices(text, lower, prices, ltype, ctx)
  local l = newListing(ltype, ctx)
  local profs
  profs, lower = S.takeProfessions(lower)
  l.materials = S.materialsFor(whose, offer)
  if whose == "both" then l.flags.materials_either = true end
  do
    local cs, ce = N.findWord(lower, "crafter")
    if cs then lower = N.mask(lower, cs, ce) end
  end

  local names = {}
  local seenProf = {}
  for _, key in ipairs(profs) do seenProf[key] = true end
  for _, hit in ipairs(linksIn(lower, links)) do
    local rec = hit.link
    local shown = rec.name
    local lowName = N.lower(shown)
    local key, ps, pe = S.findProfession(lowName)
    if key and ps == 1 and pe == #lowName then
      -- a profession link: "[Enchanting]"
      if not seenProf[key] then seenProf[key] = true; profs[#profs + 1] = key end
      shown = nil
    elseif key and ps == 1 and lowName:find("^[%a ]+:%s*%S") then
      -- "[Enchanting: Enchant Weapon - Crusader]": the profession, then what is offered
      if not seenProf[key] then seenProf[key] = true; profs[#profs + 1] = key end
      shown = shown:gsub("^[%a ]+:%s*", "")
    elseif isServiceLink(rec) and lowName:find("^enchant%s+.+%s%-%s") then
      -- "[Enchant Chest - Major Stamina]" linked as a spell: the name says the craft
      if not seenProf.Enchanting then seenProf.Enchanting = true; profs[#profs + 1] = "Enchanting" end
    end
    if shown then
      local dup = false
      for _, n in ipairs(names) do
        if n:lower() == shown:lower() then dup = true end   -- "[Lionheart Helm][Blacksmithing: Lionheart Helm]"
      end
      if not dup then names[#names + 1] = shown end
    end
    if isServiceLink(rec) then
      l.spell_id = l.spell_id or rec.id
      l.spell_link = l.spell_link or rec.link
    else
      l.item_id = l.item_id or rec.id
      l.item_link = l.item_link or rec.link
      l.item_name = l.item_name or rec.name
    end
    lower = N.mask(lower, hit.s, hit.e)
  end

  local aside = #prices == 1 and asidePrice(lower, prices[1]) or nil
  -- your materials or mine, and one price: it is the price of one of the two ways, not known which
  if #prices == 1 and whose == "both" then aside = "alternative" end
  if #prices == 1 and not aside then
    applyPrice(l, prices[1], 0.9)
    if l.price_type == C.PRICE.UNSPECIFIED then l.price_type = C.PRICE.FEE end
  elseif #prices > 1 or aside == "exception" or aside == "alternative" then
    l.flags.price_ambiguous = true      -- several amounts, or the price of one thing only: not the fee
    if S.tipsOnly(lower) then l.flags.tips = true end
  elseif S.tipsOnly(lower) then
    l.flags.tips = true
  elseif free and P.isFree(lower) then
    l.price_copper = 0
    l.price_type = C.PRICE.FEE
    l.conf.price = 0.8
  end

  local prof = profs[1]
  -- "LF Thorium Shield Spike -> I pay 11g for you to enchant my shield": the thing named says who makes it,
  -- whatever the poster calls the work
  if prof == "Enchanting" and #profs == 1 then
    local made = S.craftOf(lower)
    if made and made ~= prof then prof = made end
  end
  if not prof and ctx and ctx.profHint then
    prof = ctx.profHint
    l.conf.service = 0.8
  end
  -- no craft named: the thing to be made names it ("[Sageblade]" -> Blacksmithing), or a list of known
  -- enchants ("lfw weap: fiery, insight, recovery") is an enchanter's
  if not prof then
    prof = S.craftOf(N.lower(text)) or (S.enchantNames(text, N.lower(text)) and "Enchanting") or nil
    if prof then l.conf.service = 0.75 end
  end
  l.profession = prof
  if #profs > 1 then
    -- Several professions in one breath ("LFW [Enchanting] and [Tailoring] ... 50s"): the message does not
    -- say which of them the price or the details belong to, so neither is pinned on any one of them.
    if l.price_copper then
      l.price_copper, l.price_max, l.price_type, l.conf.price = nil, nil, nil, nil
      l.flags.price_ambiguous = true
    end
    l.flags.several_professions = true
  end

  local desc = (#profs > 1) and "" or S.describe(text, lower)
  if #profs > 1 then names = {} end
  if #names > 0 then
    desc = table.concat(names, ", ") .. (desc ~= "" and (" " .. desc) or "")
  end
  desc = N.cut(desc, C.MAX_NAME_LEN)
  l.service = desc ~= "" and desc or nil
  if not prof and not l.service then return side end
  if not prof and #side > 0 then return side end      -- only leftovers around a side service
  l.conf.service = prof and 0.9 or 0.5

  local out = { l }
  for _, s in ipairs(side) do out[#out + 1] = s end
  -- "LFW BS / LW": the same offer for each profession named
  for i = 2, #profs do
    local copy = ns.U and ns.U.copy(l) or nil
    if not copy then
      copy = {}
      for k, v in pairs(l) do copy[k] = v end
      copy.flags, copy.conf = {}, {}
      for k, v in pairs(l.flags) do copy.flags[k] = v end
      for k, v in pairs(l.conf) do copy.conf[k] = v end
    end
    copy.profession = profs[i]
    table.insert(out, i, copy)
  end
  -- Several professions: the details are not pinned on any of them, with one exception that needs no
  -- guessing. An enchant known by its own name belongs to Enchanting.
  if #profs > 1 then
    local enchants
    for _, listing in ipairs(out) do
      if listing.profession == "Enchanting" and not listing.service then
        enchants = enchants or S.enchantNames(text, lower) or false
        if enchants then listing.service = enchants end
      end
    end
  end
  return out
end

-- ---------------------------------------------------------------------------------------------------
-- Items
-- ---------------------------------------------------------------------------------------------------

-- Where a trade listing switches from "what I give" to "what I want": "for", "->", "=>", ">".
local function findTradeSplit(lower)
  local s, e = N.findWord(lower, "for")
  local s2, e2 = lower:find("[%-=]*>", 1)
  if s2 and (not s or s2 < s) then return s2, e2 end
  return s, e
end

local function parseItems(text, lower, links, ltype, prices, ctx)
  local listings = {}
  local splitAt
  if ltype == T.TRADE then
    local ss, se = findTradeSplit(lower)
    if ss then splitAt = ss; lower = N.mask(lower, ss, se) end
  else
    -- "WTS [A] 180g or trade for [B]": what follows is wanted, not offered
    for _, phrase in ipairs(Lang.Terms.WANTS_IN_RETURN) do
      local ss, se = N.findWord(lower, phrase)
      if ss then splitAt = ss; lower = N.mask(lower, ss, se) break end
    end
  end

  local qtys = Q.find(lower)
  for _, q in ipairs(qtys) do lower = N.mask(lower, q.s, q.e) end

  -- Tokens in reading order
  local tokens = {}
  for _, hit in ipairs(linksIn(lower, links)) do
    tokens[#tokens + 1] = { kind = "LINK", s = hit.s, e = hit.e, link = hit.link }
  end
  for _, p in ipairs(prices) do
    if not p.reference then tokens[#tokens + 1] = { kind = "PRICE", s = p.s, e = p.e, price = p } end
  end
  for _, q in ipairs(qtys) do tokens[#tokens + 1] = { kind = "QTY", s = q.s, e = q.e, qty = q } end
  table.sort(tokens, function(a, b) return a.s < b.s end)

  local seq = {}
  local cursor = 1
  local function addGap(gs, ge)
    if ge < gs then return end
    local chunks = It.splitList(lower, gs, ge)
    for ci, ch in ipairs(chunks) do
      if ci > 1 then seq[#seq + 1] = { kind = "SEP" } end
      if ch.e >= ch.s and lower:sub(ch.s, ch.e):find("[%w\128-\255]") then
        seq[#seq + 1] = { kind = "TEXT", s = ch.s, e = ch.e }
      end
    end
  end
  for _, tk in ipairs(tokens) do
    addGap(cursor, tk.s - 1)
    seq[#seq + 1] = tk
    cursor = tk.e + 1
  end
  addGap(cursor, #lower)

  -- Walk the tokens
  local group = {}            -- items waiting for a price
  local pendingQty            -- a "20x" waiting for its item
  local pendingPrice          -- a price written before its item
  local clauseHasItem = false
  local lastItem
  local wants = {}            -- what the poster wants in return

  local function closeGroup(price, before)
    if #group == 0 then
      if price then pendingPrice = price end
      return
    end
    if price then
      local base = before and 0.7 or 1
      if #group == 1 then
        local explicit = price.ptype ~= C.PRICE.UNSPECIFIED
        applyPrice(group[1], price, base * (explicit and 1 or 0.9))
        group[1].tentative = nil
      elseif price.ptype == C.PRICE.UNIT or price.ptype == C.PRICE.STACK then
        for _, l in ipairs(group) do applyPrice(l, price, base * 0.9); l.tentative = nil end
      elseif price.ptype == C.PRICE.TOTAL then
        -- one price for the whole lot: no single item has that price
        for _, l in ipairs(group) do
          l.flags.bundle_price = price.copper
          l.tentative = nil
        end
      else
        -- one amount after several items and no "each": it is not clear what it is for
        for _, l in ipairs(group) do
          l.flags.price_ambiguous = true
          l.tentative = nil
        end
      end
    end
    group = {}
  end

  local function setQty(l, q, conf)
    l.quantity = q.qty
    l.conf.quantity = conf
    if q.stacks then l.flags.quantity_in_stacks = true end
  end

  local function addItem(l, pos)
    if splitAt and pos > splitAt then
      wants[#wants + 1] = l
      return
    end
    if pendingQty then
      setQty(l, pendingQty, pendingQty.bare and 0.9 or 1)
      pendingQty = nil
    end
    if #listings >= C.MAX_LISTINGS_PER_MESSAGE then return end
    listings[#listings + 1] = l
    group[#group + 1] = l
    lastItem = l
    clauseHasItem = true
  end

  local crossed = false
  for ti, tk in ipairs(seq) do
    if splitAt and not crossed and tk.s and tk.s > splitAt then
      crossed = true
      clauseHasItem = false        -- what follows "for" is a new thing: what is wanted in return
    end
    if tk.kind == "TEXT" and seq[ti + 1] and seq[ti + 1].kind == "LINK" then
      -- words right in front of a link describe it ("boe epics: [Krol Blade]"), they are not an item
    elseif tk.kind == "LINK" then
      local rec = tk.link
      if not isServiceLink(rec) then
        local l = newListing(ltype, ctx)
        if rec.bracket then
          -- a bracketed name without a link: the id only if the name is exactly one known item
          local id, shown, conf = It.resolve(rec.name)
          l.item_id = id
          l.item_name = (conf >= 0.85) and shown or rec.name
          l.conf.item = id and 0.9 or 0.7
          l.flags.free_text = true
          l.flags.known_item = true          -- the brackets say "this is the item": no further proof needed
        else
          l.item_id, l.item_link, l.item_name = rec.id, rec.link, rec.name
          l.conf.item = 1
        end
        addItem(l, tk.s)
      end
    elseif tk.kind == "TEXT" then
      if not clauseHasItem then
        local name, qty = It.cleanName(text:sub(tk.s, tk.e), lower:sub(tk.s, tk.e))
        if name then
          local l = newListing(ltype, ctx)
          local id, shown, conf = It.resolve(name)
          l.item_id, l.item_name = id, shown
          l.conf.item = conf
          l.flags.free_text = true
          if conf >= 0.8 then l.flags.known_item = true end
          if not l.flags.known_item and Lang.Terms.KNOWN_GOODS[name:lower()] then
            l.flags.known_item = true
            l.conf.item = 0.8
          end
          if qty then l.quantity = qty; l.conf.quantity = 0.8 end
          -- only the first thing after the intent word is taken as an item without proof; later plain
          -- text must be a known item or be followed by a price ("... 5g, great for alts" is not an item)
          if #listings > 0 and not l.flags.known_item then l.tentative = true end
          -- "wts my body for 200g", "selling my own grandmother", "wtb my grandmother back": something
          -- called "my ..." that is no item the addon knows is a joke or talk, not goods. A linked or
          -- known item ("wts my [Lionheart Helm]", "wts my arcanite bars") is read as before.
          local owner = lower:sub(tk.s, tk.e):match("%a+")
          -- "selling feet pics for 150g": not goods of this game either
          local joke = false
          if not l.flags.known_item then
            for w in lower:sub(tk.s, tk.e):gmatch("%a+") do
              if JOKE_GOODS[w] then joke = true break end
            end
          end
          if l.flags.known_item or not (POSSESSIVE[owner or ""] or joke) then addItem(l, tk.s) end
        end
      end
    elseif tk.kind == "QTY" then
      local q = tk.qty
      if q.style == "suffix" and lastItem and clauseHasItem then
        setQty(lastItem, q, 1)
      else
        pendingQty = q
      end
    elseif tk.kind == "PRICE" then
      if not (splitAt and tk.s > splitAt) then
        closeGroup(tk.price)
        clauseHasItem = false
      end
    elseif tk.kind == "SEP" then
      clauseHasItem = false
    end
  end
  -- a "20x" after the last item ("[Bar] 20x")
  if pendingQty and lastItem and not lastItem.quantity then setQty(lastItem, pendingQty, 0.9) end
  -- a price written before the items ("WTS 5g each: [A] [B]")
  if pendingPrice and #group > 0 then
    local noneHasPrice = true
    for _, l in ipairs(listings) do if l.price_copper then noneHasPrice = false end end
    if noneHasPrice and #listings == #group then closeGroup(pendingPrice, true) end
  end

  local out = {}
  for _, l in ipairs(listings) do
    -- unknown plain words after "selling"/"buying" with no price, amount or call to whisper are usually
    -- conversation
    if l.flags.free_text and not l.flags.known_item and not l.price_copper and not l.quantity
        and not l.flags.price_ambiguous and not l.flags.bundle_price and not ctx.contact then
      if ctx.abbr or ctx.opensMessage then
        -- "WTS somethingunknown" with nothing else: possibly an item we do not know, possibly a joke
        -- ("wtb a life"). Kept, but marked as unsure.
        l.conf.item = 0.4
        l.flags.unproven = true
      else
        l.tentative = true
      end
    end
    if not l.tentative then
      if #wants > 0 then
        local names = {}
        for _, w in ipairs(wants) do names[#names + 1] = w.item_name end
        l.want_name = table.concat(names, ", ")
        l.want_item_id = wants[1].item_id
        l.want_item_link = wants[1].item_link
      end
      out[#out + 1] = l
    end
  end
  return out
end

-- ---------------------------------------------------------------------------------------------------
-- One segment of a message (from one intent word to the next)
-- ---------------------------------------------------------------------------------------------------
local function parseSegment(text, lower, links, ltype, ctx)
  local rawLower = lower
  local facts = segmentFacts(text, lower)
  local prices = P.find(lower)
  for _, p in ipairs(prices) do lower = N.mask(lower, p.s, p.e) end
  local asking = {}
  for _, p in ipairs(prices) do
    if not p.reference then asking[#asking + 1] = p end
  end

  local whose
  lower, whose = S.takeMaterials(lower)

  local hits = linksIn(lower, links)
  local itemLinks, serviceLinks = 0, 0
  for _, h in ipairs(hits) do
    if isServiceLink(h.link) then serviceLinks = serviceLinks + 1 else itemLinks = itemLinks + 1 end
  end
  local prof, _, _, crafterWord = S.findProfession(lower)

  local asService = false
  if ltype == T.SERVICE_OFFER or ltype == T.SERVICE_REQUEST then
    asService = true
  elseif ltype == T.SELL or ltype == T.BUY then
    if serviceLinks > 0 and itemLinks == 0 then
      asService = true
    elseif prof and crafterWord and ltype == T.BUY then
      asService = true                     -- "WTB enchanter for ...": a person, so a service
    elseif prof and itemLinks == 0 and not It.hasItemWord(lower) then
      asService = true
    elseif prof and S.PURE_SERVICE[prof] and not It.hasItemWord(lower) then
      asService = true
    elseif (prof == "Summon" or prof == "Portal") and itemLinks == 0 then
      asService = true                     -- "WTB sleeping bag summons": a summon is never goods
    elseif ltype == T.BUY and itemLinks == 0 and not prof
        and (rawLower:find("%f[%a]cd%f[%A]") or N.findWord(rawLower, "cooldown")) and S.craftOf(rawLower) then
      asService = true                     -- "WTB CD Etoffe lunaire": the cooldown of a craft
      ctx.profHint = ctx.profHint or S.craftOf(rawLower)
    elseif prof and S.PURE_SERVICE[prof] and (N.findWord(rawLower, "service") or N.findWord(rawLower, "services")) then
      asService = true                     -- "WTB sleeping bag summon service": called a service, so it is one
    elseif itemLinks > 0 and not prof
        and (rawLower:find("%f[%a]cd%f[%A]") or N.findWord(rawLower, "cooldown")) then
      asService = true                     -- "WTB [Arcanite Bar] cooldown", "WTS [Arcanite Bar] CD": the
                                           -- making of it, not the bar
      ctx.profHint = ctx.profHint or ((S.craftOf(rawLower) == "Tailoring") and "Tailoring" or "Alchemy")
    elseif prof and (rawLower:find("%f[%a]cd%f[%A]") or N.findWord(rawLower, "cooldown")) then
      asService = true                     -- "WTB arcanite transmute CD": the cooldown, not an item
    elseif ltype == T.BUY and (N.findWord(lower, "crafter") or (itemLinks > 0 and (N.findWord(rawLower, "craft")
        or N.findWord(rawLower, "crafted") or N.findWord(rawLower, "crafting")))) then
      asService = true                     -- "ISO [Hide of the Wild] crafter", "WTB [Sageblade] CRAFT"
    elseif ltype == T.SELL and whose == "yours" and itemLinks > 0 then
      asService = true                     -- "WTS [Sageblade] Your mats!": offers to make it
    elseif ltype == T.BUY and whose == "mine" and itemLinks > 0 then
      asService = true                     -- "LF [Dawn Armor] i have mats": wants it made, not to buy it
    elseif prof == "Alchemy" and ltype == T.BUY and not N.findWord(rawLower, "recipe")
        and (N.findWord(rawLower, "transmute") or N.findWord(rawLower, "xmute")
          or N.findWord(rawLower, "transmutes") or N.findWord(rawLower, "xmutes")) then
      asService = true                     -- "WTB arcanite bar transmute", "WTB Transmute [Arcanite Bar] 15g":
                                           -- the transmute, not the bar
    elseif ltype == T.BUY and itemLinks > 0 and wantsOpened(rawLower) then
      asService = true                     -- "LF [Mithril Lockbox] open": to have it opened, not to buy one
      ctx.profHint = ctx.profHint or "Lockpicking"
    elseif ltype == T.BUY and itemLinks == 0 and not prof and S.enchantHint(rawLower) then
      asService = true                     -- "wtb agi on gloves": an enchant, not goods
      ctx.profHint = ctx.profHint or "Enchanting"
    elseif ltype == T.BUY and itemLinks == 0 and not prof
        and (N.findWord(rawLower, "application") or N.findWord(rawLower, "applied"))
        and (rawLower:find("spurs", 1, true) or rawLower:find("shield spike", 1, true)
          or rawLower:find("counterweight", 1, true)) then
      asService = true                     -- "WTB mithril spurs application": to have them put on
      ctx.profHint = ctx.profHint or "Blacksmithing"
    end
    if asService then ltype = (ltype == T.SELL) and T.SERVICE_OFFER or T.SERVICE_REQUEST end
  end

  if asService and not prof and not ctx.profHint and attachedByBlacksmith() then
    ctx.profHint = "Blacksmithing"         -- "attaching [Mithril Spurs] for free"
  end
  local out
  if asService then
    if #asking > 1 then
      -- "portals 2g, summons 3g" / "crusader 10g, fiery 5g": one service per list entry
      local lastProf
      out = {}
      for _, ch in ipairs(It.splitList(rawLower, 1, #rawLower)) do
        local cText, cLower = text:sub(ch.s, ch.e), rawLower:sub(ch.s, ch.e)
        if cLower:find("[%w\128-\255]") then
          local cPrices, cAsking = P.find(cLower), {}
          for _, p in ipairs(cPrices) do
            cLower = N.mask(cLower, p.s, p.e)
            if not p.reference then cAsking[#cAsking + 1] = p end
          end
          cLower = S.takeMaterials(cLower)
          for _, l in ipairs(parseService(cText, cLower, links, ltype, cAsking, whose, ctx)) do
            if l.profession then
              lastProf = l.profession
            elseif lastProf then
              l.profession = lastProf
              l.conf.service = 0.8
            end
            if l.price_copper or l.flags.tips then out[#out + 1] = l end
          end
        end
      end
      -- "Crusader(12g), OH Wisdom(5g), ..., All Neck enchants(3g), ...": the craft may be named late in the
      -- list, or not at all. The entries before it are of the same craft; and a list of known enchants is
      -- an enchanter's list.
      local only, several
      for _, l in ipairs(out) do
        if l.profession then
          if only and only ~= l.profession then several = true end
          only = only or l.profession
        end
      end
      if not only and S.enchantNames(text, rawLower) then only = "Enchanting" end
      if only and not several then
        for _, l in ipairs(out) do
          if not l.profession then
            l.profession = only
            l.conf.service = 0.8
          end
        end
      end
      if #out == 0 then out = nil end
    end
    out = out or parseService(text, lower, links, ltype, asking, whose, ctx)
  else
    out = parseItems(text, lower, links, ltype, prices, ctx)
  end
  for _, l in ipairs(out) do applyFacts(l, facts) end
  return out
end

-- ---------------------------------------------------------------------------------------------------
-- Public entry point
-- ---------------------------------------------------------------------------------------------------

-- Returns { isAd = bool, listings = { ... }, reason = string, tradeLike = bool }.
--   tradeLike: the message has a trade word or a price, whether or not it could be read. The developer
--   mode uses it to collect messages the parser could not read in full.
function Chat.parse(raw)
  local text, lower, links = N.normalize(raw)
  local result = { isAd = false, listings = {}, reason = "empty", tradeLike = false }
  if lower == "" then return result end

  -- "for all your needs" is a slogan, not a need
  if lower:find("needs", 1, true) then
    for _, phrase in ipairs({ "all your needs", "your needs", "ur needs" }) do
      local s, e = N.findWord(lower, phrase)
      if s then lower = N.mask(lower, s, e) end
    end
  end
  for _, word in ipairs(JOKE_MESSAGE) do
    if N.findWord(lower, word) then
      result.reason = "joke"
      return result
    end
  end
  -- a price in real money is a joke or something the addon has no business listing
  if lower:find("\226\130\172", 1, true)
      or ((lower:find("eur", 1, true) or lower:find("usd", 1, true) or lower:find("dollar", 1, true))
        and (lower:find("%d%s*euros?%f[%A]") or lower:find("%d%s*eur%f[%A]") or lower:find("%d%s*usd%f[%A]")
          or lower:find("%d%s*dollars?%f[%A]"))) then
    result.reason = "real_money"
    return result
  end
  -- wRiTtEn LiKe ThIs: somebody is being made fun of, nothing is being traded
  if mockingCapitals(text) then
    result.reason = "mockery"
    return result
  end
  -- words inside quotation marks are somebody else's words ('We get it, you "WTB ARCANITE CD 15g"'):
  -- a trade word there starts nothing, unless the whole message stands in quotes
  local unquoted = lower
  if lower:find('"', 1, true) and not lower:find('^%s*".*"%s*$') then
    unquoted = lower:gsub('"[^"]*"', function(q) return (" "):rep(#q) end)
  end
  local found = I.find(unquoted)
  result.tradeLike = #found > 0
  if I.isRetracted(lower) then result.reason = "retracted" return result end
  local advert = I.looksLikeRMT(lower)
  local linkNames = {}
  for i, rec in ipairs(links) do
    linkNames[i] = N.lower(rec.name)
    if rec.bracket and I.looksLikeRMT(linkNames[i]) then advert = true end
  end
  if advert then
    result.tradeLike = false
    result.reason = "rmt"
    return result
  end
  S.linkNames = linkNames
  local intents = resolveIntents(lower, found)

  if #intents == 0 then
    if I.looksLikeGroupOrGuild(lower) then result.reason = "group_or_guild" return result end
    -- "[Item] 50g pst": a link, a price and a call to get in touch
    local prices = P.find(lower)
    local hits = linksIn(lower, links)
    if #prices > 0 and #hits > 0 then result.tradeLike = true end
    local serviceLink = false
    for _, h in ipairs(hits) do
      local low = N.lower(h.link.name)
      local key, ps = S.findProfession(low)
      if isServiceLink(h.link) and key and ps == 1 then serviceLink = true end
    end
    local _, whose = S.takeMaterials(lower)
    -- a profession named at the very start, in front of linked items, counts the same: the profession link
    -- itself is often one the game gives no number for ("[Tribal Leatherworking][Hide of the Wild] ...")
    local _, profAt = S.findProfession(lower)
    if not serviceLink and #hits > 0 and profAt and profAt <= 2 then serviceLink = true end
    -- words that make the line a remark about something that happened, not an offer
    -- ("tips are welcome" is a term of the deal, not such a remark)
    local remarkText = lower:gsub("tips?%s+are%f[%A]", "tips"):gsub("tips?%s+is%f[%A]", "tips")
    local remark = false
    for _, w in ipairs({ "is", "are", "was", "were", "got", "took", "wants", "thanks", "thx", "ty", "lol", "gz",
        "grats", "getting", "gone", "finally", "hit", "need", "needs", "needed", "required", "gives", "looking for",
        "guild", "raid" }) do
      if N.findWord(remarkText, w) then remark = true break end
    end
    -- "LVL135 lock picking skill, tip optional": a player stating a skill level together with a term of
    -- the deal (tips, a price, materials, "will open") is offering that skill
    local statedSkill = false
    if profAt and N.findWord(lower, "skill")
        and (lower:find("%f[%a]lvl%s*%d+") or lower:find("%f[%a]level%s*%d+") or lower:find("%d+%s*skill")
          or lower:find("skill%s*%d+"))
        and (S.tipsOnly(lower) or whose or #prices > 0 or I.hasContact(lower) or N.findWord(lower, "will open")
          or N.findWord(lower, "can open")
          or ((N.findWord(lower, "opening") or N.findWord(lower, "doing it")) and P.isFree(lower))) then
      statedSkill = true                   -- also "Lock picking level 144, opening for free, ...",
                                           -- "LVL145 lockpick, doing it for free, ..."
    end
    -- "professional thief opening all boxes with 300 lockpicking": the skill as a number next to the craft,
    -- and what is done with it
    if not statedSkill and profAt and (lower:find("%d%d%d%s+lock%s?picking") or lower:find("lock%s?picking%s+%d%d%d"))
        and (N.findWord(lower, "opening") or N.findWord(lower, "will open") or N.findWord(lower, "can open")) then
      statedSkill = true
    end
    -- "Summon Service to (...) 2G per": a service that is never an item, named first and called a service,
    -- with a term of the deal
    local namedService = false
    if profAt and profAt <= 2 and S.PURE_SERVICE[S.findProfession(lower)]
        and (N.findWord(lower, "service") or N.findWord(lower, "services"))
        and (#prices > 0 or S.tipsOnly(lower) or I.hasContact(lower)) then
      namedService = true
    end
    -- "Unlocking all lockboxes - tips appreciated :) - IRONFORGE ONLY! - Pm for invite.": a service that is
    -- never an item, named first, with what it costs and how to get in touch
    if not namedService and profAt and profAt <= 2 and S.PURE_SERVICE[S.findProfession(lower)]
        and (#prices > 0 or S.tipsOnly(lower)) and I.hasContact(lower) then
      namedService = true
    end
    -- "<name>'s Enchanting Service! ... bring your mats, tips appreciated", "Blacksmithing services: ...":
    -- the craft followed directly by "service(s)", with a term of the deal
    if not namedService and (#prices > 0 or S.tipsOnly(lower) or whose) then
      for _, m in ipairs(S.mentions(lower)) do
        if lower:find("^%s+services?%f[%A]", m.e + 1) then namedService = true end
      end
    end
    -- "MAGE SERVICE - Portals, water, [Enchanting] / [Tailoring] for tips": a sign that opens the message,
    -- with a craft named after it and a term of the deal
    local signWord = lower:match("^%s*(%a+) services?%f[%A]")
    if not namedService and profAt and signWord and (SIGN_CLASSES[signWord] or S.findProfession(signWord))
        and (#prices > 0 or S.tipsOnly(lower) or whose) then
      namedService = true
    end
    -- "FREE ENCHANTS IN STORMWIND! ... bring your own mats! PST!": opens with "free" and the craft, and
    -- says how the deal goes
    -- ("no tips needed" there is part of the offer, not a remark)
    -- (with words between "free" and the craft, "FREE FIERY WEAPON ENCHANT", only when the materials
    -- are spoken of)
    local freeOffer = profAt and lower:find("^%s*free%s") and P.isFree(lower)
      and ((profAt <= 8 and (whose or I.hasContact(lower))) or (profAt <= 30 and whose))
      and not N.findWord(lower, "guild") and not N.findWord(lower, "raid")
    -- "FREE ENCHANT int sta (+4) on chest, brace", "Enchanting(Artisan) for FREE in Stormwind/Ironforge":
    -- free and the craft at the start, said as a statement
    if not freeOffer and profAt and P.isFree(lower) and not remark and not lower:find("?", 1, true)
        and ((profAt <= 8 and lower:find("^%s*free%s+%a+%s+%S")) or (profAt <= 2 and N.findWord(lower, "for free"))) then
      freeOffer = true
    end
    -- "[Enchanting] in SW at the moment, neck enchants, ...": the profession link first, and being there.
    -- "Locked chests? No problem! Rogue available for lockpicking! ... whisper me, tips welcome": the
    -- craft, being available, how to get in touch and a term of the deal.
    local there = N.findWord(lower, "available") or N.findWord(lower, "at the moment") or N.findWord(lower, "atm")
      or N.findWord(lower, "dispo")
    -- (a profession link the game gives no number for stands in the text as the profession's name)
    local availableOffer = there and profAt
      and (profAt <= 3 or (I.hasContact(lower) and (S.tipsOnly(lower) or #prices > 0 or whose)))
      and not N.findWord(lower, "guild") and not N.findWord(lower, "raid") and not N.findWord(lower, "not")
      and not lower:find("^%s*no%s") and not lower:find("^%s*any")
    -- "Premium enchanting ... Just bring your mats, tips are greatly appreciated. Take a look [Enchanting]":
    -- the craft, whose materials, and what it costs
    -- (also "A wandering enchanter ... Your materials, my craft. Whisper me": whose materials and how to
    -- get in touch)
    local termsOffer = profAt and whose and (S.tipsOnly(lower) or #prices > 0 or I.hasContact(lower))
    -- "SW - Fiery Weapon enchant (...)! Mats: ... NO TIPS needed! Help me level my enchanting skill! /w me!":
    -- the craft, "no tips needed" and how to get in touch
    if profAt and I.hasContact(lower)
        and (N.findWord(lower, "no tips") or N.findWord(lower, "no tip") or N.findWord(lower, "tips not needed"))
        and not N.findWord(lower, "guild") and not N.findWord(lower, "raid") then
      termsOffer = true
      availableOffer = availableOffer or true      -- "needed" there is part of the offer, not a remark
    end
    -- "Opening all lockboxes!", "OPENING LOCKBOXES IN IF", "Opening Portals to Stormwind ... Tips welcome",
    -- "Making 55 lvl waters and portals": doing a service that is never goods, said as a statement
    local doingOffer, offerHint = false, nil
    local doing = N.findWord(lower, "opening") or N.findWord(lower, "making") or N.findWord(lower, "doing")
      or N.findWord(lower, "unlocking")
    -- (what is done must be named: "unlocking the gate needs a key" offers nothing)
    local boxes = lower:find("boxes", 1, true) or lower:find("lockbox", 1, true) or N.findWord(lower, "chests")
    local portals = N.findWord(lower, "portals") or N.findWord(lower, "portal") or N.findWord(lower, "ports")
    for _, h in ipairs(hits) do                    -- "opening all [Steel Lockbox] for free"
      if N.lower(h.link.name):find("lockbox", 1, true) then boxes = boxes or true end
    end
    if doing and (boxes or portals)
        and not lower:find("?", 1, true) and not N.findWord(lower, "lf") and not N.findWord(lower, "wtb")
        and not N.findWord(lower, "guild") and not N.findWord(lower, "raid") then
      doingOffer = true
      if not profAt then offerHint = boxes and "Lockpicking" or "Portal" end
    end
    -- "Hello adventurers I can open the boxes for u (225skill) Tips welcome": what the poster can do with
    -- boxes, and a term of the deal
    local dealTerm = S.tipsOnly(lower) or #prices > 0 or P.isFree(lower)
    if boxes and dealTerm and (N.findWord(lower, "can open") or N.findWord(lower, "will open"))
        and not lower:find("?", 1, true) and not N.findWord(lower, "lf") and not N.findWord(lower, "wtb")
        and not N.findWord(lower, "anyone") and not N.findWord(lower, "who") then
      doingOffer = true
      if not profAt then offerHint = "Lockpicking" end
    end
    -- "Lockpick 225 close to Auctioneer, Tip welcome": the craft and the skill first, and a term of the deal
    if dealTerm and lower:find("^%s*lock%s?pick%a*%s+%d%d%d%f[%D]") and not lower:find("?", 1, true) then
      doingOffer = true
      if not profAt then offerHint = "Lockpicking" end
    end
    -- "Enchant shield +9 stamina dm me!", "FIERY WEAPON on your weapon 5 gold dm me!": an enchant named first,
    -- and how to get in touch
    local firstEnchant = (S.enchantNames(text, lower) or ""):match("^[^,]+")
    local opensWithEnchant = firstEnchant ~= nil and firstEnchant ~= ""
      and lower:find("^%s*" .. (N.lower(firstEnchant):gsub("%p", "%%%0"))) ~= nil
    if (lower:find("^%s*enchant%s+%a") or (opensWithEnchant and S.findProfession(lower) == nil))
        and I.hasContact(lower) and not lower:find("?", 1, true) then
      doingOffer = true
      offerHint = "Enchanting"
    end
    -- "[Enchanting] 300! - All Neck enchants ...", "[Enchanting] @IF mailbox. Can do: Fiery, Revelation",
    -- "FREE [Enchant Cloak - Superior Defense] got 5", "Leveling enchanting. If you want [Enchant ...]":
    -- the craft's own link with what is on offer
    if serviceLink and not lower:find("?", 1, true)
        and (S.enchantNames(text, lower) or N.findWord(lower, "can do") or lower:find("^%s*free%s")
          or lower:find("%f[%d]%d%d%d%f[%D]") or N.findWord(lower, "leveling") or N.findWord(lower, "levelling")) then
      doingOffer = true
    end
    -- "giving out [Enchanting: Enchant Chest - Greater Intellect] tips appreciated", "got 14 more [...] free",
    -- "[Enchanting: Enchant Shield - Greater Stamina] Free - Tips are welcome": a recipe of the craft, given
    -- away or done for tips. Not a word of thanks for one.
    if serviceLink and not lower:find("?", 1, true)
        and (P.isFree(lower) or S.tipsOnly(lower) or N.findWord(lower, "giving out"))
        and not N.findWord(lower, "thanks") and not N.findWord(lower, "thx") and not N.findWord(lower, "ty") then
      doingOffer = true
    end
    -- "[Enchanting: Enchant Weapon - Fiery Weapon]" and nothing else: a recipe held up in trade chat is
    -- what its owner does
    if serviceLink and not doingOffer
        and raw:gsub("|c.-|H.-|h.-|h|r", ""):find("^[%s%p]*$") then
      doingOffer = true
    end
    -- "[Enchanting] @SW. Can do: Fiery, ...", "[Enchanting] Chest: +8 Int || Gloves: ...",
    -- "COME GET YOUR FIERY WEAPON HERE, YOUR MATS = FREE [Enchanting]": the game lets a player link only
    -- their own craft, so that link is the poster's craft, on offer. Standing first and not in a remark,
    -- or with a term of the deal.
    local ownCraft = links.ownCraft ~= nil
    for _, rec in ipairs(links) do
      if rec.kind == "trade" then ownCraft = true end
    end
    if ownCraft and not lower:find("?", 1, true)
        and (whose or P.isFree(lower) or #prices > 0 or S.tipsOnly(lower) or I.hasContact(lower)
          or S.enchantNames(text, lower) or N.findWord(lower, "can do") or (profAt and profAt <= 2 and not remark)) then
      doingOffer = true
    end
    -- "GOT UNOPENED LOCKBOXES? YOUR FRIENDLY NEIGHBOURHOOD ROGUE IS HERE TO HELP! TIPS APPRECIATED": a rogue
    -- who is here or available, the boxes, and a term of the deal or a way to get in touch. The question
    -- there is put to the customer.
    if boxes and N.findWord(lower, "rogue") and (N.findWord(lower, "here") or N.findWord(lower, "available"))
        and (S.tipsOnly(lower) or #prices > 0 or P.isFree(lower) or I.hasContact(lower))
        and not lower:find("^%s*any") and not N.findWord(lower, "guild") and not N.findWord(lower, "raid") then
      doingOffer, availableOffer = true, true
      if not profAt then offerHint = "Lockpicking" end
    end
    if (freeOffer or availableOffer or doingOffer or not remark) and (statedSkill or namedService or freeOffer
          or availableOffer or doingOffer or termsOffer or (serviceLink and (#prices > 0 or whose)))
        and (availableOffer or not lower:find("?", 1, true)) then
      -- "[Tribal Leatherworking][Hide of the Wild] Your mats": a crafter showing what they make
      result.tradeLike = true
      local ctx = { abbr = true, contact = true, intentConf = 0.6, profHint = offerHint }
      for _, l in ipairs(parseSegment(text, lower, links, T.SERVICE_OFFER, ctx)) do
        l.flags.no_intent_word = true
        result.listings[#result.listings + 1] = finish(l)
      end
      result.isAd = #result.listings > 0
      result.reason = result.isAd and "implied_offer" or "nothing_parsed"
      return result
    end
    -- "1 x Free [Small Silk Pack] available :)": a linked item given away
    if #hits > 0 and not serviceLink and #prices == 0 and P.isFree(lower) and N.findWord(lower, "available")
        and not lower:find("?", 1, true) then
      local ctx = { abbr = true, contact = true, intentConf = 0.5 }
      for _, l in ipairs(parseSegment(text, lower, links, T.SELL, ctx)) do
        l.flags.no_intent_word = true
        if not l.price_copper then
          l.price_copper, l.price_type = 0, C.PRICE.UNSPECIFIED
          l.conf.price = 0.8
        end
        result.listings[#result.listings + 1] = finish(l)
      end
      result.isAd = #result.listings > 0
      result.reason = result.isAd and "implied_gift" or "nothing_parsed"
      return result
    end
    if #prices > 0 and #hits > 0 and I.hasContact(lower) then
      local ctx = { abbr = true, contact = true, intentConf = 0.5 }
      for _, l in ipairs(parseSegment(text, lower, links, T.SELL, ctx)) do
        l.flags.no_intent_word = true
        result.listings[#result.listings + 1] = finish(l)
      end
      result.isAd = #result.listings > 0
      result.reason = result.isAd and "implied_sell" or "nothing_parsed"
      return result
    end
    -- "rogue that can open a [Strong Iron Lockbox]?": who is wanted, and what they should do
    local who = lower:match("^%s*(%a+)%s+th?at%s+can%s") or lower:match("^%s*(%a+)%s+who%s+can%s")
    if who and (SIGN_CLASSES[who] or S.findProfession(who)) and not remark then
      local ctx = { abbr = true, contact = true, intentConf = 0.6, profHint = wantsOpened(lower) and "Lockpicking" or nil }
      for _, l in ipairs(parseSegment(text, lower, links, T.SERVICE_REQUEST, ctx)) do
        l.flags.no_intent_word = true
        result.listings[#result.listings + 1] = finish(l)
      end
      result.isAd = #result.listings > 0
      if result.isAd then
        result.tradeLike = true
        result.reason = "implied_request"
        return result
      end
    end
    -- "Portal IF plz": a service that is never an item, named first, and a please. A short line.
    if profAt and profAt <= 2 and S.PURE_SERVICE[S.findProfession(lower)] and #lower <= 40 and not remark
        and (lower:find("%f[%a]pl[sz]%A*$") or lower:find("%f[%a]please%A*$")) then
      local ctx = { abbr = true, contact = true, intentConf = 0.6 }
      for _, l in ipairs(parseSegment(text, lower, links, T.SERVICE_REQUEST, ctx)) do
        l.flags.no_intent_word = true
        result.listings[#result.listings + 1] = finish(l)
      end
      result.isAd = #result.listings > 0
      if result.isAd then
        result.tradeLike = true
        result.reason = "implied_request"
        return result
      end
    end
    result.reason = "no_intent"
    return result
  end

  local contact = I.hasContact(lower)
  for idx, it in ipairs(intents) do
    local a = (idx == 1) and 1 or it.s
    local b = intents[idx + 1] and intents[idx + 1].s - 1 or #lower
    local segText, segLower = text:sub(a, b), lower:sub(a, b)
    segLower = N.mask(segLower, it.s - a + 1, it.e - a + 1)
    local ctx = { abbr = it.abbr or it.asking, contact = contact, opensMessage = (idx == 1 and it.s <= 2),
      intentConf = it.conf, profHint = it.profHint }
    for _, l in ipairs(parseSegment(segText, segLower, links, it.type, ctx)) do
      if #result.listings < C.MAX_LISTINGS_PER_MESSAGE then
        result.listings[#result.listings + 1] = finish(l)
      end
    end
  end

  -- "Blacksmith LFW - can craft [A] & [B]": the same craft named twice is one listing
  local firstOf, kept = {}, {}
  for _, l in ipairs(result.listings) do
    local key = (l.type == T.SERVICE_OFFER or l.type == T.SERVICE_REQUEST) and l.profession and not l.item_name
      and (l.type .. "|" .. l.profession)
    local first = key and firstOf[key]
    if first and not l.price_copper then
      if l.service and l.service ~= first.service then
        first.service = N.cut(first.service and (first.service .. ", " .. l.service) or l.service, C.MAX_NAME_LEN)
      end
      if (first.materials or C.MATS.UNKNOWN) == C.MATS.UNKNOWN then first.materials = l.materials end
    else
      if key and not first then firstOf[key] = l end
      kept[#kept + 1] = l
    end
  end
  result.listings = kept
  result.isAd = #result.listings > 0
  result.reason = result.isAd and "ok" or "nothing_parsed"
  return result
end

-- What can only be seen once the whole message is read.
local parseOnce = Chat.parse
local function afterwards(result, raw)
  if not result.isAd or type(raw) ~= "string" then return result end
  local lower = N.lower(raw)
  -- "<Name> is recruiting! ... Looking for adventurers who know that dungeons are more fun with friends":
  -- a guild looking for members asks for no service
  if lower:find("%f[%a]is recruiting%f[%A]") or lower:find("%f[%a]are recruiting%f[%A]")
      or lower:find("%f[%a]now recruiting%f[%A]") then
    result.listings, result.isAd, result.reason = {}, false, "group_or_guild"
    return result
  end
  -- "paying 2g help for quest [[40] Cyclonian (1712)]": company for a quest is asked for, no goods are bought
  if lower:find("quest", 1, true) then
    local kept = {}
    for _, l in ipairs(result.listings) do
      if not (l.type == T.BUY and l.item_name and N.lower(l.item_name):find("^help%f[%A]")) then kept[#kept + 1] = l end
    end
    if #kept < #result.listings then
      result.listings = kept
      if #kept == 0 then
        result.isAd, result.reason = false, "group_or_guild"
        return result
      end
    end
  end
  -- "WTB 200 gold 1 bronze": gold is what is asked for, so the amount is no price and nothing is traded
  -- ("WTB 200 gold bars" is goods: only gold followed by a number, a sign or nothing)
  local afterGold = lower:match("^%s*wtb%s+%d+%s*gold(.*)$") or lower:match("^%s*buying%s+%d+%s*gold(.*)$")
  if afterGold and (afterGold:find("^%s*$") or afterGold:find("^%s*[%d%p]")) then
    result.listings, result.isAd, result.reason = {}, false, "joke"
    return result
  end
  local question = lower:find("?", 1, true)
  -- An offer put to the customer: "need port?", "Need a box pried open? Let me help (tips are welcome)",
  -- "Buy portal to Darnassus from SW!". Only for a service that is never goods.
  if #result.listings == 1 then
    local l = result.listings[1]
    if l.type == T.SERVICE_REQUEST and S.PURE_SERVICE[l.profession or ""] then
      local rest = lower:match("^%s*need%s+[^%?]-%?(.*)$")
      if rest and ((rest:find("^[%s%p]*$") and #lower <= 14) or N.findWord(rest, "let me help")
          or N.findWord(rest, "i can") or S.tipsOnly(rest)) then
        l.type = T.SERVICE_OFFER
      elseif lower:find("^%s*buy%s") and lower:find("!", 1, true) and not question then
        l.type = T.SERVICE_OFFER
      end
    end
  end
  -- "Opening Portals to Stormwind, Ironforge or Darnassus! Also have MAX water!", "WTS portals and level 55
  -- water": a mage offering portals who also names water sells that too. No price is taken over.
  local portals, water = false, false
  for _, l in ipairs(result.listings) do
    if l.type == T.SERVICE_OFFER and l.profession == "Portal" then portals = true end
    if l.item_name and N.lower(l.item_name):find("water", 1, true) then water = true end
  end
  if portals and not water and not question and not N.findWord(lower, "no water")
      and (N.findWord(lower, "water") or N.findWord(lower, "waters") or lower:find("%d%s*waters?%f[%A]")) then
    local also = parseOnce("WTS mage water").listings[1]
    if also then
      also.flags.no_intent_word = true
      also.confidence = math.min(also.confidence or 1, 0.7)
      result.listings[#result.listings + 1] = also
    end
  end
  return result
end

function Chat.parse(raw)
  return afterwards(parseOnce(raw), raw)
end

-- True when a parsed message deserves a second look by a developer: it looked like trade but gave no
-- listing, or a listing came out with a field the parser was not sure of.
function Chat.needsReview(result)
  if not result.isAd then return result.tradeLike end
  for _, l in ipairs(result.listings) do
    if l.confidence < 0.7 or l.flags.price_ambiguous then return true end
  end
  return false
end
