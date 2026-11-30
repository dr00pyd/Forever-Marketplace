"""Checks that no button label is wider than its button.

Found in the game on 2026-11-26: "120 minutes" ran over a 70 pixel button. The game's button font takes about
6.5 pixels per character on average, and a label needs a few pixels of air on each side. This is an estimate,
not a measurement: it catches labels that are clearly too long, the game decides the rest.

Every Skin.button(...) call in UI/ must be listed in BUTTONS with the labels it can show, so a new button
cannot be added without being checked.
"""
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "ForeverMarketplace"))
PER_CHAR, AIR = 6.5, 8

LANGUAGES = ("enUS", "svSE", "esES")

# (file, width) -> label keys ("KEY%240" fills a %d in), or "=text" for a label that is no key
BUTTONS = {
    ("BrowseView.lua", 60): ["RESET_FILTERS"],
    ("GroupsView.lua", 90): ["BTN_WHISPER"],
    ("EditListing.lua", 90): ["FORM_READ", "FORM_SAVE", "FORM_CANCEL"],
    ("EditListing.lua", 150): ["FORM_SAVE_POST"],
    ("ListingDetails.lua", "BW"): ["BTN_EDIT", "BTN_POST", "BTN_CONFIRM", "BTN_RENEW", "BTN_RESERVE", "BTN_UNRESERVE",
                                   "BTN_PAUSE", "BTN_RESUME", "BTN_SOLD", "BTN_CANCEL", "BTN_DUPLICATE", "BTN_DELETE",
                                   "BTN_WHISPER", "BTN_WATCH", "BTN_SELLER", "BTN_DISMISS", "BTN_IGNORE", "BTN_WRONG"],
    ("MyListings.lua", 130): ["MY_CREATE"],
    ("MyListings.lua", 84): ["MY_ACTIVE", "MY_PENDING", "MY_RESERVED", "MY_PAUSED", "MY_SOLD", "MY_EXPIRED", "MY_ARCHIVE"],
    ("PostDialog.lua", 120): ["POST_SEND"],
    ("PostDialog.lua", 110): ["FORM_CANCEL"],
    ("ReputationView.lua", 96): ["REP_SAVE_NOTE"],
    ("ReputationView.lua", 110): ["BTN_SELLER"],
    ("SettingsView.lua", 70): ["SET_MINUTES%240"],
    ("SettingsView.lua", 68): ["SET_LANG_AUTO", "=English", "=Svenska", "=Español"],
    ("SettingsView.lua", 170): ["SET_MARKET_JOIN", "SET_MARKET_LEAVE"],
    ("SettingsView.lua", 190): ["SET_CLEAR"],
    ("SettingsView.lua", 230): ["SET_AD"],
    ("WatchlistView.lua", 90): ["WATCH_ADD"],
    ("WatchlistView.lua", 80): ["WATCH_REMOVE"],
    ("WatchlistView.lua", 110): ["WATCH_SHOW"],
}


def main():
    languages = {}
    for code in LANGUAGES:
        with open(os.path.join(ROOT, "Localization", code + ".lua"), encoding="utf-8") as fh:
            languages[code] = {m.group(1): m.group(2) for m in
                               re.finditer(r'^L\.([A-Z0-9_]+)\s*=\s*"((?:[^"\\]|\\.)*)"', fh.read(), re.M)}
    texts = languages["enUS"]
    problems, seen = [], set()
    for name in sorted(os.listdir(os.path.join(ROOT, "UI"))):
        if name == "Skin.lua":      # where the button is defined
            continue
        src = open(os.path.join(ROOT, "UI", name), encoding="utf-8").read()
        consts = {m.group(1): int(m.group(2)) for m in re.finditer(r"\b([A-Z]{2,})\s*,?[^=\n]*=\s*(\d+)", src)}
        for m in re.finditer(r"Skin\.button\(\s*\w+\s*,\s*(.+?),\s*(\w+)\s*,\s*function|Skin\.button\(\s*\w+\s*,\s*(.+?),\s*(\w+)\s*,\s*\w+\)", src):
            width = m.group(2) or m.group(4)
            key = (name, int(width) if width.isdigit() else width)
            seen.add(key)
            if key not in BUTTONS:
                problems.append("%s: a button of width %s is not listed in tools/check_buttons.py" % (name, width))
                continue
            pixels = int(width) if width.isdigit() else consts.get(width)
            if not pixels:
                problems.append("%s: width %s could not be read" % (name, width))
                continue
            for label in BUTTONS[key]:
                if label.startswith("="):
                    shown = {"": label[1:]}
                else:
                    label, _, arg = label.partition("%")
                    if label not in texts:
                        problems.append("%s: text key %s does not exist" % (name, label))
                        continue
                    shown = {}
                    for code in LANGUAGES:
                        text = languages[code].get(label, texts[label])
                        shown[code] = text.replace("%d", arg) if arg else text
                for code, text in shown.items():
                    need = len(text) * PER_CHAR + AIR
                    if need > pixels:
                        problems.append('%s: %s "%s" needs about %d pixels, the button is %d'
                                        % (name, code, text, need, pixels))
    for key in BUTTONS:
        if key not in seen:
            problems.append("%s: no button of width %s any more (remove it from tools/check_buttons.py)" % key)
    for p in problems:
        print("BUTTON TEXT:", p)
    print("button labels: %d buttons checked, %d problems" % (len(seen), len(problems)))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
