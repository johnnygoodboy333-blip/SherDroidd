#!/usr/bin/env python3
"""Sync SherDroidd with its upstream (Elixir) and re-apply the SherDroidd rebrand.

SherDroidd is a rebranded derivative of Elixir (Apache License 2.0). This tool
pulls a fresh copy of the upstream source, runs the same rename/rebrand
transform that produced this tree, and merges the result into the working
tree with a three-way comparison, so branding survives every update:

  * files you never touched are updated (or added / removed) to match upstream
  * files you edited are kept; if upstream also changed them, the new upstream
    version is saved to .sherdroidd-sync/conflicts/ for you to merge by hand
  * SherDroidd icons, logo and NOTICE are never overwritten

Default is a dry run. Pass --apply to write changes.

    python tools/sync_upstream.py                  # show what would change
    python tools/sync_upstream.py --apply          # update the tree
    python tools/sync_upstream.py --set-github-user YOUR_NAME

Fetching uses `git clone --recurse-submodules` when git is installed, which
also fills third_party/libjnivm and third_party/Vulkan-Headers at the commits
upstream pins. Without git it falls back to the GitHub zip (submodules empty).

Copyright 2026 Elixir Project Authors (original work), modified for SherDroidd.
Licensed under the Apache License, Version 2.0
"""
import argparse
import fnmatch
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / ".sherdroidd-sync"
CONFIG_PATH = STATE_DIR / "config.json"
BASE_PATH = STATE_DIR / "base.json"
CONFLICT_DIR = STATE_DIR / "conflicts"

OLD, NEW = "Elixir", "SherDroidd"
PLACEHOLDER_USER = "YOUR-GITHUB-USER"
DEFAULT_CONFIG = {"upstream": "angie-74/Elixir", "ref": "main", "github_user": PLACEHOLDER_USER}

# Paths (after renaming) that belong to SherDroidd: never imported, never deleted.
LOCAL_ONLY = [
    "NOTICE",
    "assets/branding/sherdroidd*.png",
    "assets/branding/sherdroidd.ico",
    "launcher/desktop/public/sherdroidd.png",
    "launcher/desktop/src-tauri/icons/icon.ico",
]
# Upstream files SherDroidd replaced with something else (SVG logos -> PNG/ICO).
DROP_FROM_UPSTREAM = [
    "assets/branding/sherdroidd-icon.svg",
    "assets/branding/sherdroidd-logo.svg",
]

# ---------------------------------------------------------------- transform --

_WORD_PAIRS = [(OLD.encode(), NEW.encode()), (OLD.lower().encode(), NEW.lower().encode()),
               (OLD.upper().encode(), NEW.upper().encode())]
# "an Elixir" -> "a SherDroidd" (ASCII context only, so "acan Elixir" in Turkish text is untouched)
_AN_RE = re.compile(rb"(?<![A-Za-z0-9_\x80-\xff])([Aa])n " + OLD.encode())
# The upstream copyright holder line must stay (Apache-2.0 section 4(c)).
_COPYRIGHT_RE = re.compile(rb"Copyright (\d{4}) " + NEW.encode() + rb" Project Authors")

_CMAKE_BRANDING_BLOCK = '''set(SHERDROIDD_BRANDING_DIR "${CMAKE_BINARY_DIR}/branding")
set(SHERDROIDD_BRANDING_SRC "${CMAKE_SOURCE_DIR}/assets/branding")
set(SHERDROIDD_ICON_ICO "${SHERDROIDD_BRANDING_DIR}/sherdroidd.ico")
# Branding is shipped as prebuilt PNG/ICO files (transparent, dark-theme friendly)
# instead of being rasterized from SVG at build time.
set(_sherdroidd_branding_files
  sherdroidd.ico
  sherdroidd-icon-256.png
  sherdroidd-icon-64.png
  sherdroidd-logo-886x320.png
  sherdroidd-logo-443x160.png)
set(_sherdroidd_branding_outputs "")
set(_sherdroidd_branding_inputs "")
set(_sherdroidd_branding_copy_cmds "")
foreach(_f IN LISTS _sherdroidd_branding_files)
  list(APPEND _sherdroidd_branding_outputs "${SHERDROIDD_BRANDING_DIR}/${_f}")
  list(APPEND _sherdroidd_branding_inputs "${SHERDROIDD_BRANDING_SRC}/${_f}")
  list(APPEND _sherdroidd_branding_copy_cmds
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${SHERDROIDD_BRANDING_SRC}/${_f}" "${SHERDROIDD_BRANDING_DIR}/${_f}")
endforeach()
add_custom_command(
  OUTPUT ${_sherdroidd_branding_outputs}
  COMMAND ${CMAKE_COMMAND} -E make_directory "${SHERDROIDD_BRANDING_DIR}"
  ${_sherdroidd_branding_copy_cmds}
  DEPENDS ${_sherdroidd_branding_inputs}
  COMMENT "Staging SherDroidd branding assets"
  VERBATIM)
'''

_README_CREDIT = ("SherDroidd is a modified, rebranded derivative of "
                  "[Elixir](https://github.com/angie-74/Elixir) by angie-74 (Apache License 2.0), "
                  "which is built on [Mocktail]")


def rebrand_bytes(data: bytes, upstream_slug: str) -> bytes:
    data = data.replace(upstream_slug.encode(), f"{PLACEHOLDER_USER}/{NEW}".encode())
    data = _AN_RE.sub(rb"\1 " + NEW.encode(), data)
    for old, new in _WORD_PAIRS:
        data = data.replace(old, new)
    return _COPYRIGHT_RE.sub(rb"Copyright \1 " + OLD.encode() + rb" Project Authors", data)


def rename_path(rel: str) -> str:
    for old, new in _WORD_PAIRS:
        rel = rel.replace(old.decode(), new.decode())
    return rel


def apply_file_patches(rel: str, data: bytes, warnings: list) -> bytes:
    """Local edits SherDroidd makes on top of the mechanical rename."""
    text = data.decode("utf-8")

    def need(cond, what):
        if not cond:
            warnings.append(f"{rel}: could not apply patch ({what}); upstream layout changed, check by hand")
        return cond

    if rel == "cmake/SherDroiddWindows.cmake":
        a = text.find("set(SHERDROIDD_BRANDING_DIR")
        b = text.find("add_custom_target(sherdroidd_branding ALL")
        if need(a != -1 and b > a, "branding block markers"):
            text = text[:a] + _CMAKE_BRANDING_BLOCK + text[b:]
    elif rel == "README.md":
        if need("assets/branding/sherdroidd-logo.svg" in text, "README logo"):
            text = text.replace("assets/branding/sherdroidd-logo.svg",
                                "assets/branding/sherdroidd-logo-886x320.png")
        if need("SherDroidd is built on [Mocktail]" in text, "README credits"):
            text = text.replace("SherDroidd is built on [Mocktail]", _README_CREDIT)
    elif rel == "THIRD_PARTY_NOTICES.txt":
        s1 = "Lucide (SherDroidd icon)\n--------------------"
        s2 = ("The flask in assets/branding/sherdroidd-icon.svg and sherdroidd-logo.svg is\n"
              "adapted from Lucide's flask-round icon (https://lucide.dev/icons/flask-round).")
        if need(s1 in text and s2 in text, "Lucide notice"):
            text = text.replace(s1, "Lucide (launcher UI icons)\n--------------------------")
            text = text.replace(s2, "Launcher UI glyphs (launcher/ui/lucide.cc) are adapted from Lucide\n"
                                    "(https://lucide.dev).")
    return text.encode("utf-8")


def is_text(data: bytes) -> bool:
    return b"\0" not in data[:8192]


def matches(rel: str, patterns) -> bool:
    return any(fnmatch.fnmatchcase(rel, p) for p in patterns)


def build_canonical(src: Path, upstream_slug: str, warnings: list) -> dict:
    """Map renamed path -> canonical bytes (placeholder GitHub user, LF endings)."""
    out = {}
    for dp, dn, fn in os.walk(src):
        dn[:] = [d for d in dn if d != ".git"]
        for f in fn:
            if f == ".git":
                continue
            p = Path(dp) / f
            if p.is_symlink():
                continue
            rel = p.relative_to(src).as_posix()
            data = p.read_bytes()
            new_rel = rename_path(rel)
            if matches(new_rel, LOCAL_ONLY) or new_rel in DROP_FROM_UPSTREAM:
                continue
            if is_text(data):
                data = rebrand_bytes(data.replace(b"\r\n", b"\n"), upstream_slug)
                data = apply_file_patches(new_rel, data, warnings)
            out[new_rel] = data
    return out


# ------------------------------------------------------------------- fetch --

def fetch_upstream(cfg: dict, args, tmp: Path):
    """Return (source_dir, commit_or_None, notes)."""
    notes = []
    if args.src:
        return Path(args.src), None, notes
    if args.zip:
        return unzip_to(Path(args.zip), tmp), None, notes
    slug, ref = cfg["upstream"], cfg["ref"]
    if shutil.which("git"):
        dest = tmp / "clone"
        cmd = ["git", "-c", "core.autocrlf=false", "clone", "--depth", "1", "--branch", ref,
               "--recurse-submodules", "--shallow-submodules", f"https://github.com/{slug}.git", str(dest)]
        print("fetching:", " ".join(cmd[4:]))
        subprocess.run(cmd, check=True)
        commit = subprocess.run(["git", "-C", str(dest), "rev-parse", "HEAD"], check=True,
                                capture_output=True, text=True).stdout.strip()
        return dest, commit, notes
    url = f"https://github.com/{slug}/archive/refs/heads/{ref}.zip"
    print("git not found, downloading", url)
    zpath = tmp / "upstream.zip"
    with urllib.request.urlopen(url) as r:
        zpath.write_bytes(r.read())
    notes.append("git not found: third_party/libjnivm and third_party/Vulkan-Headers were NOT fetched "
                 "(GitHub zips omit submodules). Install git and run this tool again.")
    return unzip_to(zpath, tmp), None, notes


def unzip_to(zpath: Path, tmp: Path) -> Path:
    dest = tmp / "unzipped"
    with zipfile.ZipFile(zpath) as z:
        z.extractall(dest)
    entries = [e for e in dest.iterdir()]
    return entries[0] if len(entries) == 1 and entries[0].is_dir() else dest


# ------------------------------------------------------------ local helpers --

def load_json(path: Path, default):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return default


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def user_slug(user: str) -> bytes:
    return f"{user}/{NEW}".encode()


def local_canonical(data: bytes, user: str) -> bytes:
    """Local file bytes -> canonical form used for hashing."""
    if not is_text(data):
        return data
    data = data.replace(b"\r\n", b"\n")
    if user != PLACEHOLDER_USER:
        data = data.replace(user_slug(user), user_slug(PLACEHOLDER_USER))
    return data


def to_local(data: bytes, user: str) -> bytes:
    if is_text(data) and user != PLACEHOLDER_USER:
        return data.replace(user_slug(PLACEHOLDER_USER), user_slug(user))
    return data


def set_github_user(cfg: dict, new_user: str):
    if not re.fullmatch(r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})", new_user):
        sys.exit(f"invalid GitHub user name: {new_user!r}")
    old_user = cfg["github_user"]
    changed = 0
    for dp, dn, fn in os.walk(ROOT):
        dn[:] = [d for d in dn if d not in (".git", ".sherdroidd-sync", "node_modules", "build")]
        for f in fn:
            p = Path(dp) / f
            if p.is_symlink():
                continue
            data = p.read_bytes()
            if not is_text(data) or user_slug(old_user) not in data:
                continue
            p.write_bytes(data.replace(user_slug(old_user), user_slug(new_user)))
            changed += 1
    cfg["github_user"] = new_user
    STATE_DIR.mkdir(exist_ok=True)
    CONFIG_PATH.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
    print(f"replaced {old_user}/{NEW} -> {new_user}/{NEW} in {changed} files; config updated")


# --------------------------------------------------------------------- main --

def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--apply", action="store_true", help="write changes (default is a dry run)")
    ap.add_argument("--init-baseline", action="store_true",
                    help="record the fetched upstream as the baseline without changing any file")
    ap.add_argument("--ref", help="upstream branch or tag (default from config, main)")
    ap.add_argument("--upstream", help="upstream owner/repo (default from config)")
    ap.add_argument("--zip", help="use a local upstream zip instead of downloading")
    ap.add_argument("--src", help="use an already checked-out upstream directory")
    ap.add_argument("--set-github-user", metavar="NAME",
                    help="replace the placeholder GitHub user in this tree and remember it")
    args = ap.parse_args()

    cfg = {**DEFAULT_CONFIG, **load_json(CONFIG_PATH, {})}
    if args.set_github_user:
        set_github_user(cfg, args.set_github_user)
        return
    if args.ref:
        cfg["ref"] = args.ref
    if args.upstream:
        cfg["upstream"] = args.upstream
    user = cfg["github_user"]

    warnings, notes = [], []
    with tempfile.TemporaryDirectory(prefix="sherdroidd-sync-") as t:
        tmp = Path(t)
        src, commit, notes = fetch_upstream(cfg, args, tmp)
        canon = build_canonical(src, cfg["upstream"], warnings)
        # drop empty-submodule noise: nothing to do, files simply do not exist

    new_hash = {p: sha(d) for p, d in canon.items()}
    base = load_json(BASE_PATH, {"files": {}})
    base_files = base.get("files", {})

    if args.init_baseline:
        diffs = []
        for p, d in canon.items():
            lp = ROOT / p
            if not lp.exists() or sha(local_canonical(lp.read_bytes(), user)) != new_hash[p]:
                diffs.append(p)
        STATE_DIR.mkdir(exist_ok=True)
        BASE_PATH.write_text(json.dumps({"upstream": cfg["upstream"], "commit": commit,
                                         "files": new_hash}, indent=0, sort_keys=True) + "\n",
                             encoding="utf-8")
        if not CONFIG_PATH.exists():
            CONFIG_PATH.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
        print(f"baseline written: {len(new_hash)} files; {len(diffs)} differ from this tree")
        for p in diffs[:50]:
            print("  differs:", p)
        for w in warnings:
            print("warning:", w)
        return

    add, update, delete, conflict, keep, same = [], [], [], [], [], 0
    for p, data in canon.items():
        lp = ROOT / p
        nh, bh = new_hash[p], base_files.get(p)
        if not lp.exists():
            if bh is None:
                add.append(p)
            elif nh != bh:
                conflict.append(p)          # you deleted it, upstream changed it
            continue
        lh = sha(local_canonical(lp.read_bytes(), user))
        if lh == nh:
            same += 1
        elif bh is None:
            conflict.append(p)              # exists locally, never synced, differs
        elif lh == bh:
            update.append(p)
        elif nh == bh:
            keep.append(p)                  # only you changed it
        else:
            conflict.append(p)              # both changed
    for p, bh in base_files.items():
        if p in canon or matches(p, LOCAL_ONLY):
            continue
        lp = ROOT / p
        if lp.exists():
            if sha(local_canonical(lp.read_bytes(), user)) == bh:
                delete.append(p)
            else:
                keep.append(p)

    def show(title, items, limit=40):
        if items:
            print(f"{title} ({len(items)}):")
            for p in sorted(items)[:limit]:
                print("  ", p)
            if len(items) > limit:
                print(f"   ... and {len(items) - limit} more")

    print(f"upstream: {cfg['upstream']}@{cfg['ref']}" + (f" ({commit[:10]})" if commit else ""))
    print(f"unchanged: {same}")
    show("add", add); show("update", update); show("delete", delete)
    show("kept (your local edits)", keep)
    show("CONFLICT - upstream version saved to .sherdroidd-sync/conflicts/", conflict)
    for n in notes:
        print("note:", n)
    for w in warnings:
        print("warning:", w)

    if not args.apply:
        print("\ndry run: nothing written. Re-run with --apply to update the tree.")
        return

    for p in add + update:
        lp = ROOT / p
        lp.parent.mkdir(parents=True, exist_ok=True)
        lp.write_bytes(to_local(canon[p], user))
    for p in delete:
        (ROOT / p).unlink()
    if conflict:
        shutil.rmtree(CONFLICT_DIR, ignore_errors=True)
        for p in conflict:
            dest = CONFLICT_DIR / p
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(to_local(canon[p], user))
    STATE_DIR.mkdir(exist_ok=True)
    BASE_PATH.write_text(json.dumps({"upstream": cfg["upstream"], "commit": commit,
                                     "files": new_hash}, indent=0, sort_keys=True) + "\n",
                         encoding="utf-8")
    if not CONFIG_PATH.exists():
        CONFIG_PATH.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
    print(f"\napplied: {len(add)} added, {len(update)} updated, {len(delete)} deleted, "
          f"{len(conflict)} conflicts. Rebuild with tools\\build.ps1.")


if __name__ == "__main__":
    main()
