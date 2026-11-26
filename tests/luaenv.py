"""Loads the addon's Lua files into a Lua 5.1 runtime (lupa), the way the game does: each file is a
chunk called with (addonName, namespaceTable)."""
import os
import re

from lupa import lua51

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
ADDON_DIR = os.path.join(ROOT, "ForeverMarketplace")


def toc_files(toc="ForeverMarketplace.toc"):
    files = []
    with open(os.path.join(ADDON_DIR, toc), encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if line and not line.startswith("#"):
                files.append(line.replace("\\", "/"))
    return files


def new_runtime():
    lua = lua51.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    # The game's Lua knows ASCII letters only. Python switches the process to the computer's own language,
    # which makes %a, %w and %p match bytes inside UTF-8 letters and gives results the game never gives.
    lua.execute('os.setlocale("C")')
    return lua


def load_files(lua, files, ns=None, addon="ForeverMarketplace"):
    """Runs each file with (addon, ns). Returns ns."""
    if ns is None:
        ns = lua.table()
    loader = lua.eval(
        "function(src, name, addon, ns) local f, err = loadstring(src, '@' .. name) "
        "if not f then error(err, 0) end return f(addon, ns) end"
    )
    for rel in files:
        with open(os.path.join(ADDON_DIR, rel), encoding="utf-8") as fh:
            src = fh.read()
        loader(src, rel, addon, ns)
    return ns


PURE_FILES = [f for f in [
    "Core/Constants.lua",
    "Data/Language/TradeIntent.lua",
    "Data/Language/TradeTerms.lua",
    "Data/Language/ItemAliases.lua",
    "Data/Language/ProfessionAliases.lua",
    "Data/Language/ServiceAliases.lua",
    "Data/Language/PaymentTerms.lua",
    "Data/Language/PriceTerms.lua",
    "Data/Language/LocationAliases.lua",
    "Data/Language/CommonMisspellings.lua",
    "Data/ItemIndex.lua",
    "Parser/Normalizer.lua",
    "Parser/PriceParser.lua",
    "Parser/QuantityParser.lua",
    "Parser/IntentParser.lua",
    "Parser/ServiceParser.lua",
    "Parser/ItemParser.lua",
    "Parser/ChatParser.lua",
]]


def to_py(obj):
    """Lua table -> dict/list."""
    if lua51.lua_type(obj) != "table":
        return obj
    keys = list(obj.keys())
    if keys and all(isinstance(k, int) for k in keys) and sorted(keys) == list(range(1, len(keys) + 1)):
        return [to_py(obj[k]) for k in range(1, len(keys) + 1)]
    return {k: to_py(v) for k, v in obj.items()}
