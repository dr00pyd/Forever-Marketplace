"""Checks that every text key the addon uses exists in Localization/enUS.lua, and lists unused keys.

A missing key would show as its own name in the game (for example "BTN_EDIT"), so this is part of the
build checks.

Every other language file must have the same keys, with the same blanks to fill in (%d, %s) in the same
order. The texts written to another player stay English and must not be translated.

Usage: python tools/check_locale.py     (exit code 1 when a key is missing)
"""
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "ForeverMarketplace"))
OTHER_LANGUAGES = ("svSE", "esES")
TEXT = re.compile(r'^L\.([A-Z0-9_]+)\s*=\s*"((?:[^"\\]|\\.)*)"', re.M)


def english_only(key):
    return key == "TITLE" or key.startswith("WHISPER_TEMPLATE_")


def slots(text):
    return re.findall(r"%[-\d.]*([a-zA-Z%])", text)


def check_languages():
    with open(os.path.join(ROOT, "Localization", "enUS.lua"), encoding="utf-8") as fh:
        english = dict(TEXT.findall(fh.read()))
    problems = 0
    for code in OTHER_LANGUAGES:
        with open(os.path.join(ROOT, "Localization", code + ".lua"), encoding="utf-8") as fh:
            own = dict(TEXT.findall(fh.read()))
        for key, text in sorted(english.items()):
            if english_only(key):
                if key in own:
                    print("%s: %s is written to another player and stays English" % (code, key))
                    problems += 1
            elif key not in own:
                print("%s: MISSING %s" % (code, key))
                problems += 1
            elif slots(own[key]) != slots(text):
                print("%s: %s has other blanks than the English text" % (code, key))
                problems += 1
            elif len(own[key]) > 60 and len(own[key]) > 1.25 * len(text):
                print("%s: note, %s is %d characters, the English text %d" % (code, key, len(own[key]), len(text)))
        for key in sorted(own):
            if key not in english:
                print("%s: %s is not a key of the English file" % (code, key))
                problems += 1
        print("%s: %d texts" % (code, len(own)))
    return problems


def main():
    with open(os.path.join(ROOT, "Localization", "enUS.lua"), encoding="utf-8") as fh:
        defined = set(re.findall(r"^L\.([A-Z0-9_]+)\s*=", fh.read(), re.M))
    used, dynamic = {}, set()
    for base, _dirs, names in os.walk(ROOT):
        for name in names:
            if not name.endswith(".lua") or name == "enUS.lua" or name[:-4] in OTHER_LANGUAGES:
                continue
            with open(os.path.join(base, name), encoding="utf-8") as fh:
                src = fh.read()
            for key in re.findall(r"\bL\.([A-Z][A-Z0-9_]+)\b", src):
                used.setdefault(key, name)
            # keys named in tables and looked up as L[...]: label = "KEY", or "KEY" inside a table of labels
            for key in re.findall(r'(?:label|title)\s*=\s*"([A-Z][A-Z0-9_]+)"', src):
                used.setdefault(key, name)
            for prefix in re.findall(r'L\["([A-Z_]+)"\s*\.\.', src):
                dynamic.add(prefix)
            for key in re.findall(r'=\s*"([A-Z]+_[A-Z0-9_]+)"', src):
                if key in defined:
                    used.setdefault(key, name)
    missing = sorted(k for k in used if k not in defined)
    for k in missing:
        print("MISSING %-28s used in %s" % (k, used[k]))
    for prefix in sorted(dynamic):
        found = sorted(k for k in defined if k.startswith(prefix))
        print("dynamic %s*: %s" % (prefix, ", ".join(found) or "NONE DEFINED"))
    unused = sorted(k for k in defined if k not in used and not any(k.startswith(p) for p in dynamic))
    if unused:
        print("unused: " + ", ".join(unused))
    print("%d keys defined, %d used, %d missing" % (len(defined), len(used), len(missing)))
    return 1 if missing or check_languages() else 0


if __name__ == "__main__":
    sys.exit(main())
