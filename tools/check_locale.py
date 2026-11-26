"""Checks that every text key the addon uses exists in Localization/enUS.lua, and lists unused keys.

A missing key would show as its own name in the game (for example "BTN_EDIT"), so this is part of the
build checks.

Usage: python tools/check_locale.py     (exit code 1 when a key is missing)
"""
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "ForeverMarketplace"))


def main():
    with open(os.path.join(ROOT, "Localization", "enUS.lua"), encoding="utf-8") as fh:
        defined = set(re.findall(r"^L\.([A-Z0-9_]+)\s*=", fh.read(), re.M))
    used, dynamic = {}, set()
    for base, _dirs, names in os.walk(ROOT):
        for name in names:
            if not name.endswith(".lua") or name == "enUS.lua":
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
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
