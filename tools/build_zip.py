"""Builds the installable zip files, the same bytes every time for the same source.

  dist/ForeverMarketplace-<version>.zip   the addon (folder ForeverMarketplace/)
  dist/FMProbe-<version>.zip              the development probe (folder FMProbe/)

Checks before packing: the two .toc files are identical, the version in the .toc equals ns.VERSION, every
file listed in the .toc exists, only expected file types are included, and the offline tests pass.

Usage: python tools/build_zip.py [--skip-tests] [--copy-to DIR]
"""
import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import zipfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
DIST = os.path.join(ROOT, "dist")
ALLOWED = {".lua", ".toc", ".xml", ".md", ".txt"}
FIXED_TIME = (2026, 1, 1, 0, 0, 0)


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read().replace("\r\n", "\n")


def toc_info(folder, toc):
    text = read(os.path.join(ROOT, folder, toc))
    version = re.search(r"^## Version: (\S+)", text, re.M).group(1)
    files = [l.strip() for l in text.split("\n") if l.strip() and not l.startswith("#")]
    for rel in files:
        if not os.path.isfile(os.path.join(ROOT, folder, rel.replace("\\", os.sep))):
            sys.exit("%s lists a file that does not exist: %s" % (toc, rel))
    return version, files, text


def pack(folder, version, extra=()):
    os.makedirs(DIST, exist_ok=True)
    out = os.path.join(DIST, "%s-%s.zip" % (folder, version))
    entries = []
    for base, _dirs, names in os.walk(os.path.join(ROOT, folder)):
        for name in names:
            full = os.path.join(base, name)
            if os.path.splitext(name)[1].lower() not in ALLOWED:
                sys.exit("unexpected file type in %s: %s" % (folder, full))
            entries.append((os.path.relpath(full, ROOT).replace(os.sep, "/"), full))
    for arc, full in extra:
        entries.append((folder + "/" + arc, full))
    entries.sort()
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for arc, full in entries:
            with open(full, "rb") as fh:
                data = fh.read().replace(b"\r\n", b"\n")
            info = zipfile.ZipInfo(arc, FIXED_TIME)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            z.writestr(info, data)
    digest = hashlib.sha256(open(out, "rb").read()).hexdigest()
    print("%s  %d files  %.0f kB  sha256 %s" % (os.path.relpath(out, ROOT), len(entries),
                                                 os.path.getsize(out) / 1024, digest[:16]))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--skip-tests", action="store_true")
    ap.add_argument("--copy-to", help="also copy the zip files to this folder")
    args = ap.parse_args()

    version, _files, toc = toc_info("ForeverMarketplace", "ForeverMarketplace.toc")
    _, _, toc_forever = toc_info("ForeverMarketplace", "ForeverMarketplace_Forever.toc")
    if toc != toc_forever:
        sys.exit("ForeverMarketplace.toc and ForeverMarketplace_Forever.toc differ")
    code_version = re.search(r'ns\.VERSION = "([^"]+)"', read(os.path.join(ROOT, "ForeverMarketplace", "Core",
                                                                           "Constants.lua"))).group(1)
    if code_version != version:
        sys.exit("version mismatch: toc %s, code %s" % (version, code_version))
    # The addon works inside the game only: no web address in it. More words that must not appear can be
    # listed, one per line, in tools/forbidden_words.local.txt (a file that is not part of the repository).
    words = ["http://", "https://"]
    extra = os.path.join(ROOT, "tools", "forbidden_words.local.txt")
    if os.path.isfile(extra):
        words += [w.strip() for w in read(extra).split("\n") if w.strip()]
    for word in words:
        for base, _d, names in os.walk(os.path.join(ROOT, "ForeverMarketplace")):
            for name in names:
                if word in read(os.path.join(base, name)):
                    sys.exit('"%s" found in %s: the addon must not point outside the game' % (word, name))

    if not args.skip_tests:
        for script, name in (("tests/run.py", "tests"), ("tools/check_locale.py", "text keys"),
                             ("tools/check_globals.py", "globals"), ("tools/check_buttons.py", "button labels")):
            cmd = [sys.executable, os.path.join(ROOT, *script.split("/"))]
            if name == "tests":
                cmd += ["--show-errors", "5"]
            result = subprocess.run(cmd, capture_output=(name != "tests"), text=True)
            if result.returncode != 0:
                if name != "tests":
                    print(result.stdout)
                sys.exit("%s check failed: nothing was packed" % name)

    docs = [(name, os.path.join(ROOT, name)) for name in ("README.md", "CHANGELOG.md", "LICENSE.txt", "PRIVACY.md", "SUPPORT.md")
            if os.path.isfile(os.path.join(ROOT, name))]
    built = [pack("ForeverMarketplace", version, docs)]
    probe_version, _, _ = toc_info("FMProbe", "FMProbe.toc")
    built.append(pack("FMProbe", probe_version))
    if args.copy_to:
        os.makedirs(args.copy_to, exist_ok=True)
        for path in built:
            shutil.copy2(path, args.copy_to)
            print("copied to %s" % os.path.join(args.copy_to, os.path.basename(path)))


if __name__ == "__main__":
    main()
