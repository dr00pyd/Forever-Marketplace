"""Release steps for Forever Marketplace, one command per step. Used by .github/workflows/release.yml and
runnable by hand. Standard library only.

The Git tag is the only source of the version:
    vX.Y.Z          -> version X.Y.Z,        CurseForge release type "release"
    vX.Y.Z-beta.N   -> version X.Y.Z-beta.N, CurseForge release type "beta"
Any other tag is refused.

    python tools/release.py plan --tag v1.2.3-beta.1     validate the tag; print version and channel
    python tools/release.py stamp --version 1.2.3        write the version into every packaged .toc and the code
    python tools/build_zip.py                            tests, checks, dist/ForeverMarketplace-<version>.zip
    python tools/release.py notes --version 1.2.3 --out notes.md     the version's section of CHANGELOG.md
    python tools/release.py check --version 1.2.3        zip, .toc, code and changelog all say the same version
    python tools/release.py upload --version 1.2.3 --channel release --notes notes.md [--dry-run]

upload reads CURSEFORGE_PROJECT_ID and CURSEFORGE_API_TOKEN from the environment. It never prints the token.
With --dry-run nothing is sent to the project; the game version is still looked up, so a dry run shows
exactly which CurseForge version id a real run would use.
"""
import argparse
import hashlib
import io
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid
import zipfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
ADDON = "ForeverMarketplace"
TAG = re.compile(r"^v(\d+\.\d+\.\d+)(?:-beta\.(\d+))?$")
VERSION = re.compile(r"^\d+\.\d+\.\d+(?:-beta\.\d+)?$")
UPLOAD_API = "https://wow.curseforge.com/api"
# The public file list of a project, as the CurseForge website reads it. Used to see what is already
# uploaded and how an upload was labelled. It is not part of the documented Upload API.
FILES_API = "https://www.curseforge.com/api/v1/mods/%s/files?pageIndex=%d&pageSize=50"
GAME_TYPE_SLUG = "wow-forever"
RELEASE_TYPE_CODE = {"release": 1, "beta": 2}
USER_AGENT = "forever-marketplace-release/1"


def annotate(level, message):
    """On GitHub the message also becomes an annotation of the run, readable without opening the log."""
    if os.environ.get("GITHUB_ACTIONS") == "true":
        print("::%s::%s" % (level, message.replace("%", "%25").replace("\r", "").replace("\n", "%0A")))


def fail(message):
    print("ERROR: " + message, file=sys.stderr)
    annotate("error", message)
    sys.exit(1)


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read().replace("\r\n", "\n")


def write(path, text):
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)


def output(**values):
    """Prints key=value lines and hands them to the next workflow steps."""
    lines = ["%s=%s" % kv for kv in values.items()]
    print("\n".join(lines))
    target = os.environ.get("GITHUB_OUTPUT")
    if target:
        with open(target, "a", encoding="utf-8") as fh:
            fh.write("\n".join(lines) + "\n")


def summary(text):
    print(text)
    annotate("notice", text)
    target = os.environ.get("GITHUB_STEP_SUMMARY")
    if target:
        with open(target, "a", encoding="utf-8") as fh:
            fh.write(text + "\n")


def packaged_tocs():
    folder = os.path.join(ROOT, ADDON)
    return sorted(os.path.join(folder, name) for name in os.listdir(folder) if name.lower().endswith(".toc"))


def zip_path(version):
    return os.path.join(ROOT, "dist", "%s-%s.zip" % (ADDON, version))


# ------------------------------------------------------------------------------------------------- steps
def cmd_plan(args):
    m = TAG.match(args.tag or "")
    if not m:
        fail('"%s" is not a release tag. Use vX.Y.Z for a release or vX.Y.Z-beta.N for a beta.' % args.tag)
    version = args.tag[1:]
    channel = "beta" if m.group(2) else "release"
    output(version=version, channel=channel, zip="%s-%s.zip" % (ADDON, version))


def cmd_stamp(args):
    if not VERSION.match(args.version):
        fail("not a version: %s" % args.version)
    tocs = packaged_tocs()
    if not tocs:
        fail("no .toc file in %s/" % ADDON)
    for path in tocs:
        text = read(path)
        new, n = re.subn(r"(?m)^## Version:.*$", "## Version: " + args.version, text)
        if n != 1:
            fail("%s has %d '## Version:' lines, expected 1" % (os.path.basename(path), n))
        write(path, new)
        print("stamped %s" % os.path.relpath(path, ROOT))
    code = os.path.join(ROOT, ADDON, "Core", "Constants.lua")
    new, n = re.subn(r'ns\.VERSION = "[^"]*"', 'ns.VERSION = "%s"' % args.version, read(code))
    if n != 1:
        fail("Constants.lua has %d ns.VERSION lines, expected 1" % n)
    write(code, new)
    print("stamped %s" % os.path.relpath(code, ROOT))


def changelog_section(text, version):
    """The body of the '## <version> ...' section, or None. A beta may use the section of its base version."""
    wanted = [version]
    if "-beta." in version:
        wanted.append(version.split("-beta.")[0])
    sections, current = {}, None
    for line in text.split("\n"):
        m = re.match(r"^## (\S+)", line)
        if m:
            current = m.group(1)
            sections[current] = [line]
        elif current:
            sections[current].append(line)
    for name in wanted:
        if name in sections:
            body = "\n".join(sections[name][1:]).strip()
            if body:
                return name, sections[name][0][3:].strip(), body
    return None


def cmd_notes(args):
    found = changelog_section(read(os.path.join(ROOT, "CHANGELOG.md")), args.version)
    if not found:
        fail("CHANGELOG.md has no section for %s (a heading '## %s ...' with text under it). Nothing is uploaded "
             "without release notes." % (args.version, args.version.split("-beta.")[0]))
    name, heading, body = found
    write(args.out, body + "\n")
    print("release notes: section '%s' (%d lines) -> %s" % (heading, body.count("\n") + 1, args.out))


def toc_field(text, field):
    m = re.search(r"(?m)^## %s:\s*(\S+)" % re.escape(field), text)
    return m.group(1) if m else None


def inspect_zip(version):
    """Checks the package and returns facts about it. Every mismatch stops the release."""
    path = zip_path(version)
    if not os.path.isfile(path):
        fail("missing %s" % os.path.relpath(path, ROOT))
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        bad = [n for n in names if not n.startswith(ADDON + "/")]
        if bad:
            fail("the zip must hold the folder %s/ at its root and nothing else; found %s" % (ADDON, bad[:3]))
        tocs = [n for n in names if n.lower().endswith(".toc")]
        if ADDON + "/" + ADDON + ".toc" not in tocs:
            fail("the zip has no %s/%s.toc" % (ADDON, ADDON))
        interfaces = set()
        for name in tocs:
            text = z.read(name).decode("utf-8")
            if toc_field(text, "Version") != version:
                fail("%s says version %s, the tag says %s" % (name, toc_field(text, "Version"), version))
            interfaces.add(toc_field(text, "Interface"))
            for rel in [l.strip() for l in text.split("\n") if l.strip() and not l.startswith("#")]:
                if ADDON + "/" + rel.replace("\\", "/") not in names:
                    fail("%s lists %s, which is not in the zip" % (name, rel))
        code = z.read(ADDON + "/Core/Constants.lua").decode("utf-8")
        m = re.search(r'ns\.VERSION = "([^"]*)"', code)
        if not m or m.group(1) != version:
            fail("the code says version %s, the tag says %s" % (m and m.group(1), version))
        if ADDON + "/CHANGELOG.md" not in names:
            fail("the zip has no CHANGELOG.md")
        if not changelog_section(z.read(ADDON + "/CHANGELOG.md").decode("utf-8").replace("\r\n", "\n"), version):
            fail("the CHANGELOG.md inside the zip has no section for %s" % version)
    if len(interfaces) != 1 or None in interfaces:
        fail("the .toc files do not agree on '## Interface:': %s" % sorted(str(i) for i in interfaces))
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    return {"path": path, "tocs": tocs, "interface": interfaces.pop(), "sha256": digest,
            "size": os.path.getsize(path), "files": len(names)}


def cmd_check(args):
    info = inspect_zip(args.version)
    summary("Package `%s`: %d files, %d bytes, sha256 `%s`. Version %s in %d .toc file(s), in the code and in "
            "CHANGELOG.md. Interface %s." % (os.path.basename(info["path"]), info["files"], info["size"],
                                             info["sha256"], args.version, len(info["tocs"]), info["interface"]))
    output(interface=info["interface"], sha256=info["sha256"])


# ------------------------------------------------------------------------------------------- CurseForge
def http_json(url, token=None, data=None, content_type=None, attempts=3):
    headers = {"User-Agent": USER_AGENT, "Accept": "application/json"}
    if token:
        headers["X-Api-Token"] = token
    if content_type:
        headers["Content-Type"] = content_type
    last = None
    for attempt in range(attempts):
        try:
            req = urllib.request.Request(url, data=data, headers=headers)
            with urllib.request.urlopen(req, timeout=120) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as err:
            body = err.read().decode("utf-8", "replace")[:500]
            last = "HTTP %d from %s: %s" % (err.code, url.split("?")[0], body)
            if err.code < 500 or data is not None:
                break                      # our mistake, or an upload: never sent twice on its own
        except (urllib.error.URLError, TimeoutError, ValueError) as err:
            last = "%s: %s" % (url.split("?")[0], err)
            if data is not None:
                break
        time.sleep(3 * (attempt + 1))
    raise RuntimeError(last)


def game_version(token, interface):
    """The CurseForge game version for WoW Forever with this interface number: (id, name, type id)."""
    types = http_json(UPLOAD_API + "/game/version-types", token)
    forever = [t for t in types if t.get("slug") == GAME_TYPE_SLUG]
    if len(forever) != 1:
        fail("CurseForge lists %d game version types with slug '%s', expected 1" % (len(forever), GAME_TYPE_SLUG))
    type_id = forever[0]["id"]
    versions = http_json(UPLOAD_API + "/game/versions", token)
    match = [v for v in versions if v.get("gameVersionTypeID") == type_id and str(v.get("apiVersion")) == interface]
    if len(match) != 1:
        known = sorted("%s (interface %s)" % (v.get("name"), v.get("apiVersion")) for v in versions
                       if v.get("gameVersionTypeID") == type_id)
        fail("CurseForge has %d %s versions for interface %s. Known: %s. Update '## Interface:' in the .toc "
             "files, or wait until CurseForge lists the new game version." % (len(match), forever[0]["name"],
                                                                              interface, ", ".join(known) or "none"))
    return match[0]["id"], match[0]["name"], type_id, forever[0]["name"]


def listed_files(project):
    """Every file the project shows publicly. Raises when the list cannot be read."""
    out, page = [], 0
    while page < 20:
        data = http_json(FILES_API % (project, page))
        rows = data.get("data") or []
        out += rows
        if len(out) >= (data.get("pagination") or {}).get("totalCount", 0) or not rows:
            break
        page += 1
    return out


def labelled_right(row, version_name, type_id, channel):
    problems = []
    if version_name not in (row.get("gameVersions") or []):
        problems.append("game versions %s do not include %s" % (row.get("gameVersions"), version_name))
    if type_id not in (row.get("gameVersionTypeIds") or []):
        problems.append("game version types %s do not include %s" % (row.get("gameVersionTypeIds"), type_id))
    if row.get("releaseType") != RELEASE_TYPE_CODE[channel]:
        problems.append("release type %s, expected %s (%s)" % (row.get("releaseType"), RELEASE_TYPE_CODE[channel],
                                                              channel))
    return problems


def multipart(fields, file_field, file_name, file_bytes):
    boundary = "----fm" + uuid.uuid4().hex
    buf = io.BytesIO()
    for name, value in fields.items():
        buf.write(("--%s\r\nContent-Disposition: form-data; name=\"%s\"\r\n\r\n" % (boundary, name)).encode())
        buf.write(value.encode("utf-8"))
        buf.write(b"\r\n")
    buf.write(("--%s\r\nContent-Disposition: form-data; name=\"%s\"; filename=\"%s\"\r\n"
               "Content-Type: application/zip\r\n\r\n" % (boundary, file_field, file_name)).encode())
    buf.write(file_bytes)
    buf.write(("\r\n--%s--\r\n" % boundary).encode())
    return buf.getvalue(), "multipart/form-data; boundary=" + boundary


def cmd_upload(args):
    if args.channel not in RELEASE_TYPE_CODE:
        fail("channel must be release or beta")
    info = inspect_zip(args.version)
    file_name = os.path.basename(info["path"])
    notes = read(args.notes).strip()
    if not notes:
        fail("the release notes are empty")
    project = (os.environ.get("CURSEFORGE_PROJECT_ID") or "").strip()
    token = (os.environ.get("CURSEFORGE_API_TOKEN") or "").strip()
    if not project.isdigit():
        fail("CURSEFORGE_PROJECT_ID is not set (a repository variable holding the project's number)")
    if not token:
        if args.dry_run:
            summary("Dry run without CURSEFORGE_API_TOKEN: the CurseForge game version could not be looked up. "
                    "Nothing was sent.")
            return
        fail("CURSEFORGE_API_TOKEN is not set (a repository secret)")

    version_id, version_name, type_id, type_name = game_version(token, info["interface"])
    summary("CurseForge game version for interface %s: **%s %s** (version id %d, type id %d), read from the "
            "CurseForge API." % (info["interface"], type_name, version_name, version_id, type_id))

    # Already there? (a job that is run again must not upload a second copy)
    marker = args.marker and os.path.isfile(args.marker) and read(args.marker).strip()
    if marker:
        summary("Already uploaded by an earlier run of this job: CurseForge file id **%s**. Nothing was sent." % marker)
        output(file_id=marker, uploaded="false")
        return
    try:
        existing = [r for r in listed_files(project) if r.get("fileName") == file_name]
    except RuntimeError as err:
        if args.dry_run:
            summary("Dry run: the project's file list could not be read (%s)." % err)
            existing = []
        else:
            fail("could not read the project's file list, so it is not known whether %s is already uploaded. "
                 "Nothing was sent. (%s)" % (file_name, err))
    if existing:
        row = existing[0]
        problems = labelled_right(row, version_name, type_id, args.channel)
        summary("%s is already on CurseForge: file id **%s**. Nothing was sent." % (file_name, row.get("id")))
        if problems:
            fail("the file that is already there is labelled differently: " + "; ".join(problems))
        output(file_id=row.get("id"), uploaded="false")
        return

    metadata = {"changelog": notes, "changelogType": "markdown", "displayName": args.version,
                "gameVersions": [version_id], "releaseType": args.channel}
    if args.dry_run:
        shown = dict(metadata, changelog="(%d characters from CHANGELOG.md)" % len(notes))
        summary("Dry run: would upload `%s` (%d bytes) to project %s with %s. Nothing was sent."
                % (file_name, info["size"], project, json.dumps(shown)))
        output(uploaded="false")
        return

    body, content_type = multipart({"metadata": json.dumps(metadata)}, "file", file_name,
                                   open(info["path"], "rb").read())
    try:
        answer = http_json("%s/projects/%s/upload-file" % (UPLOAD_API, project), token, body, content_type)
    except RuntimeError as err:
        fail("the upload was refused: %s" % err)
    file_id = answer.get("id")
    if not file_id:
        fail("CurseForge answered without a file id: %s" % json.dumps(answer)[:300])
    if args.marker:
        os.makedirs(os.path.dirname(os.path.abspath(args.marker)), exist_ok=True)
        write(args.marker, str(file_id) + "\n")
    summary("Uploaded `%s` as %s for %s %s: CurseForge file id **%s**." % (file_name, args.channel, type_name,
                                                                         version_name, file_id))
    output(file_id=file_id, uploaded="true")

    # How CurseForge labelled it. A new file is listed once CurseForge has processed it, which can take
    # longer than this waits; then the label is the one that was sent, checked against the API above.
    deadline = time.time() + args.verify_seconds
    while True:
        try:
            row = next((r for r in listed_files(project) if r.get("id") == file_id), None)
        except RuntimeError:
            row = None
        if row:
            problems = labelled_right(row, version_name, type_id, args.channel)
            if problems:
                fail("file %s is on CurseForge but labelled wrongly: %s" % (file_id, "; ".join(problems)))
            summary("Read back from CurseForge: file %s is labelled %s %s, %s." % (file_id, type_name, version_name,
                                                                                 args.channel))
            return
        if time.time() >= deadline:
            summary("File %s is not in the project's public list yet (new files appear when CurseForge has "
                    "processed them), so its label could not be read back. It was sent with game version id %d."
                    % (file_id, version_id))
            return
        time.sleep(15)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("plan"); p.add_argument("--tag", required=True); p.set_defaults(fn=cmd_plan)
    p = sub.add_parser("stamp"); p.add_argument("--version", required=True); p.set_defaults(fn=cmd_stamp)
    p = sub.add_parser("notes"); p.add_argument("--version", required=True); p.add_argument("--out", required=True)
    p.set_defaults(fn=cmd_notes)
    p = sub.add_parser("check"); p.add_argument("--version", required=True); p.set_defaults(fn=cmd_check)
    p = sub.add_parser("upload")
    p.add_argument("--version", required=True)
    p.add_argument("--channel", required=True)
    p.add_argument("--notes", required=True)
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--marker", help="file that remembers the CurseForge file id between runs of the same job")
    p.add_argument("--verify-seconds", type=int, default=120)
    p.set_defaults(fn=cmd_upload)
    args = ap.parse_args()
    args.fn(args)


if __name__ == "__main__":
    main()
