-- Forever Marketplace - trade language: how prices are written.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
local _, ns = ...
ns.Lang = ns.Lang or {}

local Price = {}
ns.Lang.Price = Price

-- Words directly after an amount that say what the price is for. Lua patterns, anchored at the amount's end.
-- Order matters: longer phrases first.
Price.QUALIFIERS = {
  { "^%s*/?%s*per stack", "STACK" },
  { "^%s*/?%s*a stack", "STACK" },
  { "^%s*/%s*stack", "STACK" },
  { "^%s*stack", "STACK" },
  { "^%s*/?%s*each", "UNIT" },
  { "^%s*/?%s*ea", "UNIT" },
  { "^%s*/?%s*apiece", "UNIT" },
  { "^%s*a piece", "UNIT" },
  { "^%s*/?%s*per piece", "UNIT" },
  { "^%s*/%s*piece", "UNIT" },
  { "^%s*/%s*pcs?", "UNIT" },
  { "^%s*/?%s*per unit", "UNIT" },
  { "^%s*/?%s*per item", "UNIT" },
  { "^%s*/?%s*per one", "UNIT" },
  { "^%s*/%s*u", "UNIT" },
  { "^%s*/?%s*per", "UNIT" },
  { "^%s*for all", "TOTAL" },
  { "^%s*for the lot", "TOTAL" },
  { "^%s*for both", "TOTAL" },
  { "^%s*for everything", "TOTAL" },
  { "^%s*total", "TOTAL" },
  { "^%s*all", "TOTAL" },
  { "^%s*fee", "FEE" },
  { "^%s*tip", "FEE" },
}

-- Words directly after an amount that make it open to offers.
Price.NEGOTIABLE_AFTER = { "^%s*obo", "^%s*o%.b%.o", "^%s*neg", "^%s*ono", "^%s*or best offer", "^%s*or offer" }

-- Price words people glue straight onto the unit: "5gea", "12geach", "3gobo".
Price.GLUED = { "each", "ea", "per", "piece", "stacks", "stack", "stk", "obo" }
-- "stk" is not a price qualifier: it is "stack" in English and "Stueck" (piece) in German.

-- Words in front of an amount that show it is NOT this listing's asking price: a comparison with the
-- auction house, a minimum order, a past sale.
Price.NOT_ASKING_BEFORE = { "ah is", "ah price", "ah for", "ah at", "ah:", "on ah", "in ah", "the ah has",
  "vendor for", "vendors for", "was", "paid", "bought for", "sold for" }
