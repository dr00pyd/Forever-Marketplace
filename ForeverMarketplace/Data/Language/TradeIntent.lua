-- Forever Marketplace - trade language: words that open a listing.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
local _, ns = ...
ns.Lang = ns.Lang or {}

local Intent = {}
ns.Lang.Intent = Intent

-- { phrase, type, strong, follow }
--   type:   SELL | BUY | TRADE | SERVICE_OFFER | SERVICE_REQUEST | LF (decided by what follows)
--   strong: the phrase alone marks a listing. Weak phrases ("sell", "need") count only when their part of
--           the message also holds an item link, a price or a profession.
--   follow: a phrase that continues a request ("LF blacksmith who can make ...") instead of opening one.
Intent.KEYWORDS = {
  -- selling
  { "want to sell", "SELL", true }, { "wanting to sell", "SELL", true }, { "looking to sell", "SELL", true },
  { "for sale", "SELL", true }, { "selling", "SELL", true }, { "wts", "SELL", true },
  { "w.t.s", "SELL", true }, { "wtsell", "SELL", true }, { "wst", "SELL", true }, { "wtss", "SELL", true },
  { "wtz", "SELL", true }, { "sell", "SELL", false },
  -- selling, other languages seen on EU realms (German, French, Russian)
  { "verkaufe", "SELL", true }, { "verkauf", "SELL", true }, { "vk", "SELL", true },
  { "vends", "SELL", true }, { "vend", "SELL", false },
  { "\208\178\209\130\209\129", "SELL", true }, { "\208\146\208\162\208\161", "SELL", true },
  { "\208\191\209\128\208\190\208\180\208\176\208\188", "SELL", true },
  -- Swedish and Spanish (both cases of the accented letter: the game's lower() only knows ASCII)
  { "s\195\164ljer", "SELL", true }, { "s\195\132ljer", "SELL", true }, { "saljer", "SELL", true },
  { "vendo", "SELL", true },
  { "k\195\182per", "BUY", true }, { "k\195\150per", "BUY", true }, { "koper", "BUY", true },
  { "compro", "BUY", true }, { "busco", "LF", false }, { "s\195\182ker", "LF", false },
  -- buying
  { "kaufe", "BUY", true }, { "kauf", "BUY", false }, { "achete", "BUY", true },
  { "\208\178\209\130\208\177", "BUY", true }, { "\208\146\208\162\208\145", "BUY", true },
  { "\208\186\209\131\208\191\208\187\209\142", "BUY", true },
  { "want to buy", "BUY", true }, { "wanting to buy", "BUY", true }, { "looking to buy", "BUY", true },
  { "buying", "BUY", true }, { "wtb", "BUY", true }, { "w.t.b", "BUY", true }, { "wtbuy", "BUY", true },
  { "wtbb", "BUY", true }, { "wbt", "BUY", true }, { "ltb", "BUY", true }, { "in search of", "BUY", true },
  { "iso", "BUY", true }, { "buy", "BUY", false }, { "paying", "BUY", false },
  -- trading
  { "want to trade", "TRADE", true }, { "looking to trade", "TRADE", true }, { "wtt", "TRADE", true },
  { "w.t.t", "TRADE", true }, { "trading", "TRADE", false },
  -- offering a service
  { "looking for work", "SERVICE_OFFER", true }, { "lfw", "SERVICE_OFFER", true },
  { "lf work", "SERVICE_OFFER", true }, { "attaching", "SERVICE_OFFER", true },
  { "offering", "SERVICE_OFFER", true }, { "can craft", "SERVICE_OFFER", true },
  { "crafting", "SERVICE_OFFER", false },
  -- asking for a service
  { "can anyone craft", "SERVICE_REQUEST", true, true }, { "can anyone make", "SERVICE_REQUEST", true, true },
  { "anyone craft", "SERVICE_REQUEST", true, true }, { "who can craft", "SERVICE_REQUEST", true, true },
  { "who can make", "SERVICE_REQUEST", true, true }, { "anyone able to craft", "SERVICE_REQUEST", true, true },
  { "can someone craft", "SERVICE_REQUEST", true, true }, { "can someone make", "SERVICE_REQUEST", true, true },
  { "anyone can craft", "SERVICE_REQUEST", true, true }, { "anyone can make", "SERVICE_REQUEST", true, true },
  { "anyone can apply", "SERVICE_REQUEST", true, true }, { "someone can craft", "SERVICE_REQUEST", true, true },
  { "who can craft", "SERVICE_REQUEST", true, true },
  -- decided by context: a profession makes it a service request, an item link a buy request
  { "looking for", "LF", false }, { "looking", "LF", false }, { "searching for", "LF", false }, { "lf", "LF", false }, { "need", "LF", false }, { "needs", "LF", false },
  { "any", "LF", false },
  { "suche", "LF", false }, { "cherche", "LF", false },
  -- French: "qq'un pour ...", "y a t il un ...", "y a un ..."
  { "qq'un", "LF", false }, { "quelqu'un", "LF", false }, { "y a t il", "LF", false }, { "y a-t-il", "LF", false },
  { "y a un", "LF", false }, { "besoin", "LF", false },
  -- "anyone wants portals?" is an offer; decided by what follows, like LF
  { "anyone wants", "OFFER", false }, { "anyone want", "OFFER", false }, { "anybody want", "OFFER", false },
  { "anybody wants", "OFFER", false },
  -- a question to whoever is listening: "anyone unlock [box]?", "can someone open ...". Like "any": it
  -- counts only when a profession follows. Listed last, so the longer phrases above win.
  { "can anyone", "LF", false }, { "can someone", "LF", false }, { "can some one", "LF", false }, { "can somebody", "LF", false },
  { "can i get", "LF", false }, { "could i get", "LF", false }, { "can a", "LF", false },
  { "anyone", "LF", false }, { "anybody", "LF", false }, { "any1", "LF", false }, { "someone", "LF", false },
}
-- Request words that never make a buy request out of a mere item link ("anyone seen [X]?").
Intent.OPEN_QUESTION = { any = true, ["can a"] = true, ["can anyone"] = true, ["can someone"] = true, ["can some one"] = true, ["can somebody"] = true,
  anyone = true, anybody = true, any1 = true, someone = true }

-- Trade-chat abbreviations nobody uses in ordinary conversation: plain words after them are taken as an
-- item even without a price.
Intent.ABBREVIATIONS = {
  ["wts"] = true, ["wtb"] = true, ["wtt"] = true, ["lfw"] = true, ["iso"] = true, ["ltb"] = true,
  ["wtsell"] = true, ["wtbuy"] = true, ["wst"] = true, ["wtss"] = true, ["wtbb"] = true, ["wbt"] = true,
  ["wtz"] = true, ["vk"] = true, ["verkaufe"] = true, ["kaufe"] = true, ["vends"] = true,
  ["achete"] = true, ["w.t.s"] = true, ["w.t.b"] = true, ["w.t.t"] = true, ["for sale"] = true,
}

-- Group finding and recruitment: never a listing on their own.
Intent.NOT_TRADE = { "lfg", "lfm", "lf1m", "lf2m", "lf3m", "lf4m", "lf5m", "lfr", "recruiting", "recruitment",
  "recruits", "guild is looking", "wtj", "looking for guild", "lf guild", "gdkp", "price check", "pc on",
  "suche gruppe", "buscando grupo", "sfg", "orb run", "soft reserve", "layer" }

-- Real-money trading and advertising for sites: never shown as a listing.
--   PLAIN: found anywhere in the text;  WORDS: found as whole words or phrases.
Intent.RMT_PLAIN = { "www.", ".gg/", "discord.gg", "http" }
-- Lua patterns. A site ending needs a real name before it and must not run on into a word ("mats..come"
-- is not a site). A currency sign needs a number next to it ("paying good $" is just slang).
Intent.RMT_PATTERNS = { "%a%a%a%.com%f[%A]", "%a%a%a%.net%f[%A]", "%a%a%a%.org%f[%A]", "%a%a%a%.gg%f[%A]",
  "%a%a%a%.ru%f[%A]", "%$%s*%d", "%d%s*%$", "\226\130\172%s*%d", "%d%s*\226\130\172", "%d%s*usd%f[%A]",
  "%d%s*eur%f[%A]" }
Intent.RMT_WORDS = { "paypal", "real money", "gold for sale", "wts account", "selling account",
  "account for sale", "skype", "telegram" }
-- Selling gold itself. Not when the next word makes it an item: "WTS gold ore", "selling gold bars".
Intent.RMT_GOLD = { "wts gold", "selling gold", "cheap gold", "buy gold", "buying gold", "wtb gold" }
Intent.GOLD_ITEMS = { "ore", "ores", "bar", "bars", "power", "dust", "ring", "coin", "coins", "thread" }

-- Words that turn "selling" into a question about buying ("anyone selling X?") and the other way round.
Intent.ASKING_PREFIXES = { "any%w*%s+$", "any%w*%s+%a+s%s+$", "someone%s+$", "who%s+is%s+$", "who's%s+$", "whos%s+$", "any%s*1%s+$",
  "who%s+$" }

-- Questions that turn a "for sale" into a request: "anyone have [X] for sale?", "who has [X]?".
Intent.ASKING_ANYWHERE = { "anyone have", "anyone has", "anyone got", "anybody have", "anybody got",
  "does anyone have", "does anybody have", "who has", "who have", "who got", "any1 have", "any1 got",
  "someone have", "somebody have" }

-- A line that opens with one of these is a question about the game, not a request: "what level skill do I
-- need for crusader?". Weak words such as "need" do not open a listing there.
Intent.QUESTION_OPENERS = { "what", "how", "where", "why", "which", "should", "is", "are", "do", "does", "did" }
-- ... unless it goes on like this: "is any enchanter around?", "does anyone need an enchant?" are real.
Intent.QUESTION_ABOUT_PEOPLE = { "any", "anyone", "anybody", "any1", "someone", "somebody", "there", "we" }

-- The poster takes it back: the line is a joke, not an offer.
Intent.RETRACTIONS = { "jk", "j/k", "just kidding", "just joking", "not really", "kidding" }

-- The reader is expected to get in touch.
Intent.CONTACT = { "pst", "/w", "w/", "whisper", "msg me", "message me", "hmu", "pm me", "pm for", "dm for", "msg for", "dm me", "/tell", "w me",
  "wisp" }
