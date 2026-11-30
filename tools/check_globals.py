"""Lists every global the addon creates while it loads, logs in, reads a chat line and opens its window.

An addon shares one global table with the game and every other addon, so each global must be deliberate.
Expected: the saved variable, the window and minimap button frames (named so Esc and other addons can find
them), the tab frames, the slash command names and the addon list click handler.

Usage: python tools/check_globals.py     (exit code 1 when an unexpected global appears)
"""
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tests"))
from luaenv import ROOT, new_runtime  # noqa: E402

EXPECTED = re.compile(
    r"^(ForeverMarketplaceDB|ForeverMarketplaceFrame|ForeverMarketplaceFrameTab\d+|ForeverMarketplaceMinimapButton|"
    r"ForeverMarketplaceEditFrame|ForeverMarketplacePostFrame|ForeverMarketplaceNotice|"
    r"ForeverMarketplace_OnCompartmentClick|SLASH_FOREVERMARKETPLACE\d)$")


def main():
    lua = new_runtime()
    with open(os.path.join(ROOT, "tests", "mock.lua"), encoding="utf-8") as fh:
        lua.execute(fh.read())
    lua.globals().FM_TEST_ROOT = ROOT.replace("\\", "/")
    lua.execute("FM.installScrollBox()")
    before = set(lua.globals().keys())
    lua.execute("""
        local ns, frame = FM.boot(nil)
        FM.chat(frame, "WTS " .. FM.link(14046, "Runecloth Bag") .. " 5g each", "Seller One")
        FM.tick(2)
        SlashCmdList.FOREVERMARKETPLACE("")
        for i = 1, #ForeverMarketplaceFrame.tabButtons do
          ForeverMarketplaceFrame.tabButtons[i]._scripts.OnClick(ForeverMarketplaceFrame.tabButtons[i])
        end
        SlashCmdList.FOREVERMARKETPLACE("test WTS x 5g")
        FM_ERRORS = ns.Log.count
    """)
    new = sorted(set(lua.globals().keys()) - before - {"FM_ERRORS"})
    unexpected = [g for g in new if not EXPECTED.match(g)]
    print("globals created: %s" % ", ".join(new))
    print("errors logged by the addon: %d" % lua.globals().FM_ERRORS)
    if unexpected:
        print("UNEXPECTED: %s" % ", ".join(unexpected))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
