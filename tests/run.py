"""Forever Marketplace - offline test run.

Runs the parser over every corpus in tests/corpus/ and tests/corpus-manual/, runs the Lua unit tests in
tests/unit/, and writes tests/results/<date>-<version>.json so the numbers can be followed over time.

Usage: python tests/run.py [--show-errors N] [--no-write]
Exit code 1 when a hard limit is broken (a wrong price, a failed unit test).
"""
import argparse
import datetime
import glob
import json
import os
import re
import sys
import time

sys.path.insert(0, os.path.dirname(__file__))
from luaenv import PURE_FILES, ROOT, load_files, new_runtime, to_py  # noqa: E402

HERE = os.path.dirname(__file__)
PERF = {}
LINK_RE = re.compile(r"\{\{([^#}]+)#(\d+)\}\}")   # {{Name#id}} -> item hyperlink


def load_corpus(path):
    rows = []
    with open(path, encoding="utf-8") as fh:
        for n, line in enumerate(fh, 1):
            line = line.strip()
            if not line or line.startswith("//"):
                continue
            row = json.loads(line)
            if row.get("verified") is False:
                continue          # real lines count only once a person has checked the facit
            row["msg"] = LINK_RE.sub(
                lambda m: "|cffffffff|Hitem:%s::::::::60:::::::::|h[%s]|h|r" % (m.group(2), m.group(1)), row["msg"])
            row.setdefault("id", "%s:%d" % (os.path.basename(path), n))
            rows.append(row)
    return rows


def key_of_expected(e):
    if e["type"].startswith("SERVICE"):
        return (e["type"], "prof:" + (e.get("profession") or "").lower())
    return (e["type"], (e.get("name") or "").lower())


def key_of_parsed(p):
    if p["type"].startswith("SERVICE"):
        return (p["type"], "prof:" + (p.get("profession") or "").lower())
    return (p["type"], (p.get("item_name") or "").lower())


def same_listing(e, p):
    """Is parsed listing p the listing the facit entry e describes? Items match on the name as written,
    on an accepted alternative name (the item's proper name), or on the item id."""
    if e["type"] != p["type"]:
        return False
    if e["type"].startswith("SERVICE"):
        return (e.get("profession") or "").lower() == (p.get("profession") or "").lower()
    name = (p.get("item_name") or "").lower()
    if name == (e.get("name") or "").lower():
        return True
    if name in [a.lower() for a in e.get("alt", [])]:
        return True
    return e.get("item_id") is not None and e.get("item_id") == p.get("item_id")


def compare(exp, got):
    """Field-by-field verdict for one matched listing. Returns dict field -> bool."""
    v = {}
    v["price"] = (got.get("price_copper") == exp.get("price"))
    if exp.get("price") is not None and "ptype" in exp and exp.get("ptype"):
        v["price_type"] = got.get("price_type") == exp["ptype"]
    if "qty" in exp:
        v["quantity"] = got.get("quantity") == exp.get("qty")
    if "item_id" in exp:
        v["item_id"] = got.get("item_id") == exp["item_id"]
    if "materials" in exp:
        v["materials"] = (got.get("materials") or "UNKNOWN") == exp["materials"]
    if "negotiable" in exp:
        v["negotiable"] = bool(got.get("negotiable")) == bool(exp["negotiable"])
    if "want" in exp:
        v["want"] = (got.get("want_name") or "").lower() == exp["want"]
    if "price_max" in exp:
        v["price_max"] = got.get("price_max") == exp["price_max"]
    return v


def evaluate(parse, rows):
    m = {
        "messages": len(rows), "ads_expected": 0, "ads_detected": 0,
        "true_positive": 0, "false_positive": 0, "false_negative": 0, "true_negative": 0,
        "listings_expected": 0, "listings_parsed": 0, "listings_matched": 0, "listings_fully_correct": 0,
        "listings_spurious": 0, "listings_missed": 0,
        "wrong_price": 0, "missed_price": 0, "prices_expected": 0, "prices_correct": 0,
        "fields": {},
    }
    errors = []
    t0 = time.perf_counter()
    parsed_all = [to_py(parse(r["msg"])) for r in rows]
    elapsed = time.perf_counter() - t0
    for row, res in zip(rows, parsed_all):
        got = res.get("listings") or []
        if isinstance(got, dict):
            got = list(got.values())
        exp = row.get("listings") or []
        is_ad, said_ad = bool(row["ad"]), bool(res.get("isAd"))
        m["ads_expected"] += is_ad
        m["ads_detected"] += said_ad
        if is_ad and said_ad:
            m["true_positive"] += 1
        elif is_ad:
            m["false_negative"] += 1
            errors.append((row["id"], "MISSED AD", row["msg"], res.get("reason")))
        elif said_ad:
            m["false_positive"] += 1
            errors.append((row["id"], "FALSE AD", row["msg"], [key_of_parsed(p) for p in got]))
        else:
            m["true_negative"] += 1
        m["listings_expected"] += len(exp)
        m["listings_parsed"] += len(got)

        remaining = list(got)
        for e in exp:
            if e.get("price") is not None:
                m["prices_expected"] += 1
            k = key_of_expected(e)
            hit = next((p for p in remaining if same_listing(e, p)), None)
            if hit is None:
                m["listings_missed"] += 1
                if e.get("price") is not None:
                    m["missed_price"] += 1
                if is_ad and said_ad:
                    errors.append((row["id"], "MISSED LISTING %s" % (k,), row["msg"],
                                   [key_of_parsed(p) for p in got]))
                continue
            remaining.remove(hit)
            m["listings_matched"] += 1
            verdict = compare(e, hit)
            for f, ok in verdict.items():
                slot = m["fields"].setdefault(f, {"right": 0, "total": 0})
                slot["total"] += 1
                slot["right"] += bool(ok)
            if all(verdict.values()):
                m["listings_fully_correct"] += 1
            else:
                bad = [f for f, ok in verdict.items() if not ok]
                errors.append((row["id"], "FIELDS %s" % ",".join(bad), row["msg"],
                               {f: hit.get({"price": "price_copper", "quantity": "quantity",
                                            "price_type": "price_type", "want": "want_name"}.get(f, f))
                                for f in bad}))
            gp, ep = hit.get("price_copper"), e.get("price")
            if ep is not None and gp == ep:
                m["prices_correct"] += 1
            if gp is not None and gp != ep:
                m["wrong_price"] += 1
                errors.append((row["id"], "WRONG PRICE got %s expected %s" % (gp, ep), row["msg"], None))
            elif gp is None and ep is not None:
                m["missed_price"] += 1
        for p in remaining:
            if exp or not is_ad:
                m["listings_spurious"] += 1
                if p.get("price_copper") is not None:
                    m["wrong_price"] += 1     # a price on a listing that should not exist
                if is_ad:
                    errors.append((row["id"], "SPURIOUS LISTING %s" % (key_of_parsed(p),), row["msg"], None))

    def ratio(a, b):
        return round(a / b, 4) if b else None

    tp, fp, fn = m["true_positive"], m["false_positive"], m["false_negative"]
    m["ad_precision"] = ratio(tp, tp + fp)
    m["ad_recall"] = ratio(tp, tp + fn)
    m["listing_recall"] = ratio(m["listings_matched"], m["listings_expected"])
    m["listing_precision"] = ratio(m["listings_matched"], m["listings_matched"] + m["listings_spurious"])
    m["fully_correct_share"] = ratio(m["listings_fully_correct"], m["listings_expected"])
    m["price_recall"] = ratio(m["prices_correct"], m["prices_expected"])
    for f, slot in m["fields"].items():
        slot["accuracy"] = ratio(slot["right"], slot["total"])
    m["parse_ms_per_message"] = round(elapsed * 1000 / max(1, len(rows)), 4)
    return m, errors


def run_unit_tests():
    """Each tests/unit/*.lua file returns a table of name -> function. Returns (passed, failures)."""
    files = sorted(glob.glob(os.path.join(HERE, "unit", "*.lua")))
    passed, failures = 0, []
    for path in files:
        lua = new_runtime()
        with open(os.path.join(HERE, "mock.lua"), encoding="utf-8") as fh:
            lua.execute(fh.read())
        lua.globals().FM_TEST_ROOT = ROOT.replace("\\", "/")
        with open(path, encoding="utf-8") as fh:
            src = fh.read()
        try:
            suite = lua.execute(src)
        except Exception as exc:  # noqa: BLE001
            failures.append((os.path.basename(path), "load", str(exc)))
            continue
        runner = lua.eval("function(f) local ok, err = pcall(f) return ok, err and tostring(err) end")
        for name in sorted(suite.keys()):
            ok, err = runner(suite[name])
            if ok:
                passed += 1
                perf = lua.globals().FM_PERF
                if perf is not None:
                    PERF.update({k: float(v) for k, v in perf.items()})
            else:
                failures.append((os.path.basename(path), name, err))
    return passed, failures


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--show-errors", type=int, default=15)
    ap.add_argument("--no-write", action="store_true")
    args = ap.parse_args()

    lua = new_runtime()
    ns = load_files(lua, PURE_FILES)
    parse = ns.ChatParser.parse
    version = ns.VERSION

    report = {"date": datetime.date.today().isoformat(), "version": version, "corpora": {}}
    hard_fail = False
    corpora = []
    for folder in ("corpus", "corpus-manual", "corpus-real", "corpus-holdout"):
        corpora += sorted(glob.glob(os.path.join(HERE, folder, "*.jsonl")))
    by_category = {"synthetic": [], "real": [], "ambiguous": [], "non-trade": [], "holdout": []}
    for path in corpora:
        name = os.path.relpath(path, HERE).replace("\\", "/")
        rows = load_corpus(path)
        for r in rows:
            if r.get("cat") == "ambiguous":
                by_category["ambiguous"].append(r)
            elif not r["ad"]:
                by_category["non-trade"].append(r)
            elif name.startswith("corpus/"):
                by_category["synthetic"].append(r)
            elif name.startswith("corpus-real/"):
                by_category["real"].append(r)
            if name.startswith("corpus-holdout/") or name == "corpus-real/holdout.jsonl":
                by_category["holdout"].append(r)
        m, errors = evaluate(parse, rows)
        report["corpora"][name] = m
        print("\n== %s (%d messages)" % (name, m["messages"]))
        print("   is-an-ad      precision %s  recall %s   FP %d  FN %d" % (
            m["ad_precision"], m["ad_recall"], m["false_positive"], m["false_negative"]))
        print("   listings      precision %s  recall %s   fully correct %s  (%d of %d)" % (
            m["listing_precision"], m["listing_recall"], m["fully_correct_share"],
            m["listings_fully_correct"], m["listings_expected"]))
        print("   prices        correct %d of %d (recall %s)   WRONG %d   missed %d" % (
            m["prices_correct"], m["prices_expected"], m["price_recall"], m["wrong_price"],
            m["missed_price"]))
        print("   fields        " + "  ".join("%s %s" % (f, s["accuracy"]) for f, s in sorted(m["fields"].items())))
        print("   speed         %s ms per message" % m["parse_ms_per_message"])
        if m["wrong_price"] > 0:
            hard_fail = True
        for e in errors[:args.show_errors]:
            print("   - %s | %s | %s | %s" % (e[0], e[1], e[2].replace("|", "¦")[:150], e[3]))
        if len(errors) > args.show_errors:
            print("   ... %d more" % (len(errors) - args.show_errors))

    # Quality targets (unambiguous trade messages): ad precision >= 98 %, ad recall >= 95 %,
    # price recall >= 95 %, no wrongly assigned price anywhere.
    print("\n== by category")
    report["categories"] = {}
    clear_rows = [r for f in ("corpus", "corpus-manual", "corpus-real", "corpus-holdout")
                  for p in sorted(glob.glob(os.path.join(HERE, f, "*.jsonl")))
                  for r in load_corpus(p) if r.get("cat") != "ambiguous"]
    by_category["all unambiguous"] = clear_rows
    for cat in ("synthetic", "real", "ambiguous", "non-trade", "holdout", "all unambiguous"):
        rows = by_category[cat]
        if not rows:
            print("   %-16s (no messages yet)" % cat)
            report["categories"][cat] = None
            continue
        m, _ = evaluate(parse, rows)
        report["categories"][cat] = m
        print("   %-16s %5d msgs | ad precision %s recall %s | listings fully correct %s | price recall %s "
              "| WRONG prices %d | false ads %d" % (cat, m["messages"], m["ad_precision"], m["ad_recall"],
                                                   m["fully_correct_share"], m["price_recall"],
                                                   m["wrong_price"], m["false_positive"]))
    t = report["categories"]["all unambiguous"]
    targets = {
        "ad precision >= 0.98": (t["ad_precision"] or 0) >= 0.98,
        "ad recall >= 0.95": (t["ad_recall"] or 0) >= 0.95,
        "price recall >= 0.95": (t["price_recall"] or 0) >= 0.95,
        "no wrong prices": sum((c or {}).get("wrong_price", 0) for c in report["categories"].values()) == 0,
    }
    report["targets"] = targets
    print("== quality targets: " + "  ".join("%s: %s" % (k, "ok" if v else "MISSED") for k, v in targets.items()))

    if os.path.isdir(os.path.join(HERE, "unit")):
        passed, failures = run_unit_tests()
        report["unit"] = {"passed": passed, "failed": len(failures)}
        if PERF:
            report["performance"] = PERF
            print("   performance: " + "  ".join("%s %.3f" % kv for kv in sorted(PERF.items())))
        print("\n== unit tests: %d passed, %d failed" % (passed, len(failures)))
        for f in failures:
            print("   - %s :: %s :: %s" % f)
        if failures:
            hard_fail = True

    # Lines that were read from a chat log, corrected and stored with the reading they must have ("locked"):
    # every one of them must still be read fully right. A rule added for a new line must never undo an
    # old one without anybody noticing.
    locked = [r for p in sorted(glob.glob(os.path.join(HERE, "corpus-real", "*.jsonl")))
              for r in load_corpus(p) if r.get("seen_in_paste") and (r.get("batch") or 0) >= 8]
    undone = []
    for r in locked:
        m, _ = evaluate(parse, [r])
        if (m["false_positive"] or m["false_negative"] or m["wrong_price"] or m["listings_spurious"]
                or m["listings_fully_correct"] != m["listings_expected"]):
            undone.append(r["msg"])
    if locked:
        report["locked"] = {"lines": len(locked), "undone": len(undone)}
        print("\n== locked lines: %d, no longer read as they were: %d" % (len(locked), len(undone)))
        for msg in undone[:args.show_errors]:
            print("   - %s" % msg[:150])
        if undone:
            hard_fail = True

    if not args.no_write:
        out_dir = os.path.join(HERE, "results")
        os.makedirs(out_dir, exist_ok=True)
        out = os.path.join(out_dir, "%s-%s.json" % (report["date"], version))
        with open(out, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(report, fh, indent=2, sort_keys=True)
        print("\nresult file: %s" % os.path.normpath(out))
    print("RESULT: %s" % ("FAIL" if hard_fail else "PASS"))
    return 1 if hard_fail else 0


if __name__ == "__main__":
    sys.exit(main())
