"""Generates the synthetic trade-chat corpus with a fixed seed.

Every message is built from a structured fact (type, item, amount, price), so the expected result is known
without running the parser. ALL DATA HERE IS TEST DATA: item ids are fake (900000+), prices are random.

Usage: python tools/gen_corpus.py  ->  tests/corpus/generated.jsonl
"""
import json
import os
import random

SEED = 20261125
N_MESSAGES = 1200
OUT = os.path.join(os.path.dirname(__file__), "..", "tests", "corpus", "generated.jsonl")

ITEMS = ["Runecloth Bag", "Thorium Bar", "Arcane Crystal", "Greater Fire Protection Potion", "Mooncloth",
         "Black Lotus", "Devilsaur Leather", "Elixir of the Mongoose", "Arcanite Bar", "Large Brilliant Shard",
         "Illusion Dust", "Rugged Leather", "Major Mana Potion", "Flask of the Titans", "Essence of Fire",
         "Righteous Orb", "Dark Iron Ore", "Golden Sansam", "Dreamfoil", "Mountain Silversage",
         "Cured Rugged Hide", "Enchanted Thorium Bar", "Core Leather", "Lava Core", "Fiery Core",
         "Stonescale Eel", "Plaguebloom", "Gromsblood", "Mithril Bar", "Bolt of Runecloth",
         "Traveler's Backpack", "Lionheart Helm", "Staff of Jordan", "Krol Blade", "Edgemaster's Handguards",
         "Robe of the Archmage", "Truesilver Bar", "Star Ruby", "Azerothian Diamond", "Huge Emerald"]
ITEM_ID = {name: 900000 + i for i, name in enumerate(ITEMS)}

PROFS = {
    "Enchanting": (["enchanting", "ench", "enchants"], ["enchanter", "chanter"],
                   ["Crusader", "Fiery Weapon", "Lifestealing", "+15 Agility", "Greater Stats", "Icy Chill",
                    "+55 healing", "Spell Power", "Minor Speed", "Demonslaying"]),
    "Blacksmithing": (["blacksmithing", "BS"], ["blacksmith"],
                      ["Lionheart Helm", "Arcanite Reaper", "sharpening stones"]),
    "Tailoring": (["tailoring"], ["tailor"], ["Truefaith Vestments", "mooncloth cd", "bottomless bags"]),
    "Leatherworking": (["leatherworking", "LW"], ["leatherworker"],
                       ["Devilsaur set", "Hide of the Wild", "armor kits"]),
    "Alchemy": (["alchemy", "alch"], ["alchemist"], ["arcanite transmute", "flasks", "mongoose"]),
    "Engineering": (["engineering"], ["engineer"],
                    ["Force Reactive Disk", "repair bots", "goblin jumper cables"]),
}
SIMPLE_SERVICES = {
    "Portal": ["portal", "port", "portals", "ports"],
    "Summon": ["summon", "summons"],
    "Lockpicking": ["lockpicking", "lockboxes"],
}

CHATTER = ["anyone know where the mount vendor is", "lol that was close", "gz on 60!!", "what time is the raid",
           "is the auction house bugged again?", "thanks for the help earlier", "how do i get to searing gorge",
           "this server is so laggy today", "good morning ironforge", "who wants to duel outside",
           "that guy just ninja'd my loot", "i need to go afk for 5 min", "any tips for leveling 40 to 50",
           "the boat is late again", "does anyone remember the name of that quest in tanaris",
           "5 more levels to go", "i have 20 quests in my log", "took me 3 hours to find that",
           "we wiped 4 times"]
GROUPS = ["LFM UBRS need tank and healer", "LFG Scholomance dps warrior", "LF2M Strat live then g2g",
          "LF1M BRD healer last spot", "LFM MC tonight 8pm need 3 healers", "LFG any dungeon 55 mage",
          "<Test Guild> is recruiting all classes for MC and BWL, pst for info",
          "Recruiting healers for our raid team, 2 nights a week", "LF tank for DM east",
          "LFM ZG 2 dps 1 heal"]

rng = random.Random(SEED)


def link(name):
    quality = rng.choice(["ffffffff", "ff1eff00", "ff0070dd", "ffa335ee"])
    return "|c%s|Hitem:%d::::::::60:::::::::|h[%s]|h|r" % (quality, ITEM_ID[name], name)


def typo(text):
    """One typing slip inside the longest word of a plain-text item name."""
    words = text.split(" ")
    idx = max(range(len(words)), key=lambda i: len(words[i]))
    word = words[idx]
    if len(word) < 6:
        return text
    i = rng.randrange(1, len(word) - 2)
    kind = rng.choice(["swap", "drop", "double"])
    if kind == "swap":
        word = word[:i] + word[i + 1] + word[i] + word[i + 2:]
    elif kind == "drop":
        word = word[:i] + word[i + 1:]
    else:
        word = word[:i] + word[i] + word[i:]
    words[idx] = word
    return " ".join(words)


def money():
    """Returns (text, copper). The text always names its unit."""
    style = rng.choice(["g", "g", "g", "gold", "gs", "s", "gdec", "k", "gsc", "gcompact"])
    if style == "g":
        g = rng.randint(1, 400)
        return rng.choice(["%dg", "%d g", "%dG"]) % g, g * 10000
    if style == "gold":
        g = rng.randint(1, 300)
        return "%d gold" % g, g * 10000
    if style == "gs":
        g, s = rng.randint(1, 90), rng.randint(1, 99)
        return rng.choice(["%dg %ds", "%dg%ds", "%dg %d s"]) % (g, s), g * 10000 + s * 100
    if style == "s":
        s = rng.randint(1, 99)
        return rng.choice(["%ds", "%d silver"]) % s, s * 100
    if style == "gdec":
        g, d = rng.randint(1, 60), rng.randint(1, 9)
        return "%d%s%dg" % (g, rng.choice([".", ","]), d), g * 10000 + d * 1000
    if style == "k":
        k = rng.randint(1, 5)
        return rng.choice(["%dk", "%dkg"]) % k, k * 1000 * 10000
    if style == "gsc":
        g, s, c = rng.randint(1, 30), rng.randint(1, 99), rng.randint(1, 99)
        return "%dg %ds %dc" % (g, s, c), g * 10000 + s * 100 + c
    g, s = rng.randint(1, 50), rng.randint(10, 99)
    return "%dg%d" % (g, s), g * 10000 + s * 100


PTYPES = {
    "UNIT": ["each", "ea", "/ea", " each", " per", "/each", " apiece"],
    "STACK": ["/stack", " per stack", " a stack", " stack", " per stack"],
    "UNSPECIFIED": [""],
}
SELL_WORDS = ["WTS", "wts", "Wts", "WTS:", "Selling", "selling", "WTSell", "For sale:", "WST", "WTSS"]
BUY_WORDS = ["WTB", "wtb", "Wtb", "Buying", "buying", "LTB", "ISO", "Looking to buy", "WTBB"]
TAILS = ["", "", " pst", " /w me", " PST!", " whisper me", " pst with offers", " cheap!", " msg me", " :)",
         " whipser me", " wisper me"]


def price_text():
    text, copper = money()
    ptype = rng.choice(["UNIT", "UNIT", "STACK", "UNSPECIFIED", "UNSPECIFIED"])
    return text + rng.choice(PTYPES[ptype]), copper, ptype


def qty_text(shown):
    q = rng.choice([2, 3, 5, 10, 20, 40, 100])
    style = rng.choice(["pre", "prex", "post", "paren"])
    if style == "pre" and shown.startswith("|c"):
        return "%d %s" % (q, shown), q
    if style in ("pre", "prex"):
        return "%dx %s" % (q, shown), q
    if style == "post":
        return "%s x%d" % (shown, q), q
    return "%s (%d)" % (shown, q), q


def item_listing(ltype):
    words = SELL_WORDS if ltype == "SELL" else BUY_WORDS
    name = rng.choice(ITEMS)
    linked = rng.random() < 0.7
    exp = {"type": ltype, "price": None, "ptype": None, "qty": None}
    if linked:
        shown = link(name)
        exp["name"] = name.lower()
        exp["item_id"] = ITEM_ID[name]
    else:
        shown = rng.choice([name, name.lower()])
        if rng.random() < 0.25:
            shown = typo(shown)
            exp["typo"] = True
        exp["name"] = shown.lower()      # the parser cannot know the intended spelling
    body = shown
    if rng.random() < 0.4:
        body, exp["qty"] = qty_text(shown)
    msg = rng.choice(words) + " " + body
    r = rng.random()
    if r < 0.75:
        ptxt, copper, ptype = price_text()
        if ltype == "SELL":
            joiner = rng.choice([" ", " - ", " for ", " @ ", ": "])
        else:
            joiner = rng.choice([" ", " paying ", " for "])
        msg += joiner + ptxt
        exp["price"], exp["ptype"] = copper, ptype
        if rng.random() < 0.15:
            msg += rng.choice([" obo", " OBO", " negotiable", " or best offer"])
            exp["negotiable"] = True
    elif r < 0.85 and exp["qty"] is None:
        msg += " " + str(rng.randint(2, 90))     # a bare number is not a price
        exp["bare_number"] = True
    msg += rng.choice(TAILS)
    return msg, [exp]


def multi_item():
    ltype = rng.choice(["SELL", "SELL", "BUY"])
    words = SELL_WORDS if ltype == "SELL" else BUY_WORDS
    names = rng.sample(ITEMS, rng.randint(2, 4))
    mode = rng.choice(["each_priced", "shared_each", "shared_ambiguous", "none"])
    parts, exps = [], []
    for n in names:
        exp = {"type": ltype, "name": n.lower(), "item_id": ITEM_ID[n], "price": None, "ptype": None,
               "qty": None}
        part = link(n)
        if mode == "each_priced":
            ptxt, copper, ptype = price_text()
            part += " " + ptxt
            exp["price"], exp["ptype"] = copper, ptype
        parts.append(part)
        exps.append(exp)
    if mode == "each_priced":
        sep = rng.choice([", ", " , ", " and ", " & "])
    else:
        sep = rng.choice([", ", " ", " and "])
    msg = rng.choice(words) + " " + sep.join(parts)
    if mode == "shared_each":
        text, copper = money()
        msg += " " + text + rng.choice([" each", " ea", "/ea"])
        for e in exps:
            e["price"], e["ptype"] = copper, "UNIT"
    elif mode == "shared_ambiguous":
        text, _ = money()
        msg += " " + text          # one price, several items, no "each": must NOT be assigned
    return msg + rng.choice(TAILS), exps


def trade():
    a, b = rng.sample(ITEMS, 2)
    msg = "%s %s %s %s" % (rng.choice(["WTT", "wtt", "Want to trade"]), link(a),
                           rng.choice(["for", "for your", "->"]), link(b))
    return msg + rng.choice(TAILS), [{"type": "TRADE", "name": a.lower(), "item_id": ITEM_ID[a],
                                     "want": b.lower(), "price": None, "ptype": None, "qty": None}]


def service_offer():
    prof = rng.choice(list(PROFS))
    words, _, services = PROFS[prof]
    exp = {"type": "SERVICE_OFFER", "profession": prof, "price": None, "materials": "UNKNOWN"}
    opener = rng.choice(["LFW", "lfw", "Looking for work", "Offering"])
    msg = "%s %s %s" % (opener, rng.choice(words), rng.choice(services))
    r = rng.random()
    if r < 0.5:
        msg += rng.choice([" your mats", ", your mats", " with your mats", " ur mats"])
        exp["materials"] = "CUSTOMER"
    elif r < 0.6:
        msg += " my mats"
        exp["materials"] = "CRAFTER"
    r = rng.random()
    if r < 0.5:
        text, copper = money()
        msg += rng.choice([" + %s", " %s fee", ", %s", " for %s"]) % text
        exp["price"] = copper
    elif r < 0.7:
        msg += rng.choice([", tips appreciated", " for tips"])
    return msg + rng.choice(TAILS), [exp]


def service_request():
    prof = rng.choice(list(PROFS))
    _, crafters, services = PROFS[prof]
    exp = {"type": "SERVICE_REQUEST", "profession": prof, "price": None, "materials": "UNKNOWN"}
    msg = "%s %s for %s" % (rng.choice(["LF", "lf", "Looking for", "Need", "Any"]), rng.choice(crafters),
                            rng.choice(services))
    if rng.random() < 0.5:
        msg += rng.choice([", have mats", ", i have mats", " my mats", ", got mats"])
        exp["materials"] = "CUSTOMER"
    if rng.random() < 0.4:
        text, copper = money()
        msg += rng.choice([", paying %s", " will tip %s", " + %s tip"]) % text
        exp["price"] = copper
    return msg + rng.choice(TAILS), [exp]


def simple_service():
    key = rng.choice(list(SIMPLE_SERVICES))
    word = rng.choice(SIMPLE_SERVICES[key])
    offer = rng.random() < 0.6
    exp = {"type": "SERVICE_OFFER" if offer else "SERVICE_REQUEST", "profession": key, "price": None,
           "materials": "UNKNOWN"}
    opener = rng.choice(["WTS", "wts", "Selling"]) if offer else rng.choice(["WTB", "wtb"])
    msg = "%s %s" % (opener, word)
    if key in ("Portal", "Summon") and rng.random() < 0.6:
        msg += " to " + rng.choice(["IF", "Stormwind", "Darnassus", "Orgrimmar", "UC", "BRM", "Tanaris"])
    if rng.random() < 0.7:
        text, copper = money()
        msg += " " + text
        exp["price"] = copper
    return msg + rng.choice(TAILS), [exp]


def non_ad():
    r = rng.random()
    if r < 0.5:
        return rng.choice(CHATTER), []
    if r < 0.85:
        return rng.choice(GROUPS), []
    return rng.choice(["i paid %dg for my mount" % rng.randint(40, 900),
                       "just got %s from a chest!" % link(rng.choice(ITEMS)),
                       "how much is %s worth?" % rng.choice(ITEMS).lower(),
                       "the repair bill was %dg lol" % rng.randint(1, 30)]), []


def main():
    makers = [("item", 0.36), ("multi", 0.12), ("trade", 0.05), ("offer", 0.10), ("request", 0.08),
              ("simple", 0.07), ("non", 0.22)]
    fns = {"multi": multi_item, "trade": trade, "offer": service_offer, "request": service_request,
           "simple": simple_service, "non": non_ad}
    rows = []
    for i in range(N_MESSAGES):
        r, acc, kind = rng.random(), 0, "non"
        for name, w in makers:
            acc += w
            if r < acc:
                kind = name
                break
        if kind == "item":
            msg, exp = item_listing(rng.choice(["SELL", "SELL", "BUY"]))
        else:
            msg, exp = fns[kind]()
        rows.append({"id": "gen-%04d" % (i + 1), "kind": kind, "msg": msg, "ad": bool(exp), "listings": exp,
                     "testdata": True})
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
        for row in rows:
            fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    print("wrote %d messages -> %s" % (len(rows), os.path.normpath(OUT)))


if __name__ == "__main__":
    main()
