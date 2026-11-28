-- Forever Marketplace - trade language: payment and material terms.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
local _, ns = ...
ns.Lang = ns.Lang or {}

local Pay = {}
ns.Lang.Payment = Pay

-- The price is open to offers.
Pay.NEGOTIABLE = { "obo", "negotiable", "best offer", "make offer", "make an offer", "open to offers",
  "taking offers", "accepting offers", "offers welcome", "pst with offer", "pst offer", "send offers", "ono",
  "name your price" }

-- The price is not open to offers.
Pay.FIRM = { "firm", "no offers", "price is firm", "not negotiable" }

-- Paid by a tip of the customer's choosing (no fixed price).
Pay.TIPS_ONLY = { "tips? appreciated", "for tips?", "tips? welcome", "tips? only", "tip what you", "tips are welcome", "tip optional",
  "trinkgeld", "trinkgold", "%f[%a]tg%f[%A]" }

-- How the goods change hands.
Pay.METHODS = {
  COD = { "cod", "c.o.d", "c.o.d.", "cash on delivery" },
  MAIL = { "mail", "by mail", "can mail" },
  TRADE = { "trade window", "in person", "face to face" },
}

-- Who brings the materials, from the speaker's point of view.
Pay.MATS_YOURS = { "your mats", "ur mats", "your own mats", "with your mats", "w/ your mats", "you provide mats",
  "you bring mats", "bring mats", "bring your mats", "bring your own mats", "byo mats", "yr mats", "u mats",
  "your materials", "your mat", "vos compos", "mats+tip", "mats + tip", "mats+tips", "mats + tips" }
Pay.MATS_MINE = { "paying for mats", "pay for mats", "got all the mats", "have all the mats", "got all mats", "got the mats", "all mats ready",
  "all the mats", "my mats", "have mats", "got mats", "i have mats", "have all mats", "have the mats",
  "with my mats", "w/ my mats", "mats ready", "own mats", "my materials", "i have the mats", "have materials",
  "mats included", "mats provided", "i have all mats",
  "mats sind vorhanden" }
