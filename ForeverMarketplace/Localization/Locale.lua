-- Forever Marketplace - which language the texts are shown in.
-- enUS.lua fills ns.L with English. A language chosen here is copied over it, key by key, and a key the
-- language does not have stays English. Only what the player reads changes: chat is read the same way in
-- every language, and what the addon writes to chat or suggests as a whisper stays in English.
local _, ns = ...
local U = ns.U
local L = ns.L

local Locale = {}
ns.Locale = Locale

local english = {}
for key, text in pairs(L) do english[key] = text end
Locale.english = english
ns.Locales = ns.Locales or {}

-- "auto" follows the game's language where the addon has it. Swedish is never the game's language (there is
-- no such client), so it is only ever chosen.
Locale.CHOICES = { "auto", "enUS", "svSE", "esES" }
Locale.NAMES = { enUS = "English", svSE = "Svenska", esES = "Español" }
local CLIENT = { esES = "esES", esMX = "esES" }

function Locale.resolve(choice)
  if choice == "enUS" or (type(choice) == "string" and ns.Locales[choice]) then return choice end
  local client = U.str(U.try(rawget(_G, "GetLocale")))
  return (client and CLIENT[client]) or "enUS"
end

-- Puts the language in place. Texts already on the screen keep the language they were written in until
-- the interface is loaded again.
function Locale.apply(choice)
  local code = Locale.resolve(choice)
  local texts = ns.Locales[code] or {}
  for key, text in pairs(english) do
    local own = texts[key]
    L[key] = (type(own) == "string" and own ~= "") and own or text
  end
  Locale.current = code
  return code
end

-- Before the saved settings are there: the game's own language. The saved choice follows at start-up.
Locale.apply("auto")
