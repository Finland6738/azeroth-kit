"""The notes of a release, from CHANGELOG.md, and the step from "Unreleased" to a version.

The changelog has one `## Unreleased` section and one `## x.y.z - date` section per version, with or without [brackets].

Usage: python tools/kit.py release-notes v1.0.0 [--out notes.md]     the notes of a tag
       python tools/kit.py release-notes --promote 1.0.0 [--date 2026-12-01]

The notes of a tag are its section; for a pre-release (v0.9.0-beta.1) the section of that name, else of 0.9.0, else
Unreleased. Without any of them they point to CHANGELOG.md: a missing section does not stop a release.
They are read on the page of the release, outside the repository, so every link into it is made absolute at the tag. GitHub
refuses a body of more than 125000 characters: longer notes are cut at the end of a line, with a link to the changelog.

--promote renames Unreleased to the version and puts a new empty Unreleased above it; a version that is there is refused.
In the kit it also writes the number in UI/Version.lua and in the first file of each list of a family (ADR 0001, point 16).

Adapted from tools/release_notes.py of Azeroth Accord, Azeroth Prestige, Azeroth Threatwarden and Finland Dragon Credit
Points, same author, GPL-3.0.
"""
import argparse
import datetime
import os
import posixpath
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import repo  # noqa: E402

CHANGELOG = "CHANGELOG.md"
MAX_NOTES = 125000   # characters of the body of a release on GitHub
HEADING = re.compile(r"^## +(?:\[([^\]\n]+)\]|v?(\d+\.\d+\.\d+[\w.-]*|Unreleased))([^\n]*)$", re.M)
TAG = re.compile(r"^v(\d+\.\d+\.\d+)(-(?:alpha|beta|rc)(?:\.\d+)?)?$")
FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})", re.M)
# Code first, so that what is written in it is left alone; then `](target "title")` and `[name]: target`.
LINK = re.compile(r"(?P<code>^ {0,3}(?P<fence>`{3,}|~{3,}).*?^ {0,3}(?P=fence)|`[^`\n]*`)"
                  r"|(?P<open>(?P<image>!)?\[(?:[^\[\]]|\[[^\[\]]*\])*\]\(\s*)(?P<target>[^)\s]+)"
                  r"|(?P<define>^ {0,3}\[[^\]\n]+\]:[ \t]+)(?P<defined>\S+)", re.M | re.S)
OUTSIDE = re.compile(r"^(?:[a-z][a-z0-9+.-]*:|//)", re.I)


def sections(text):
    """{name: body} of every `## name` section, the body without its heading."""
    found = list(HEADING.finditer(text))
    result = {}
    for i, heading in enumerate(found):
        end = found[i + 1].start() if i + 1 < len(found) else len(text)
        result.setdefault(heading.group(1) or heading.group(2), text[heading.end():end].strip("\n"))
    return result


def absolute_links(text, url, ref):
    """The text with every link into the repository made absolute at `ref` (a tag or a branch)."""
    def address(target, image):
        if OUTSIDE.match(target):
            return target
        path, mark, anchor = target.partition("#")
        if not path:
            return f"{url}/blob/{ref}/{CHANGELOG}{mark}{anchor}"   # an anchor of the changelog itself
        path = posixpath.normpath(path.lstrip("/"))   # on GitHub a first / is the root of the repository
        if path == ".." or path.startswith("../"):
            return target
        return f"{url}/{'raw' if image else 'blob'}/{ref}/{path}{mark}{anchor}"

    def fix(m):
        if m["code"]:
            return m["code"]
        if m["define"]:
            return m["define"] + address(m["defined"], False)
        return m["open"] + address(m["target"], bool(m["image"]))

    return LINK.sub(fix, text)


def cut(body, full, limit=MAX_NOTES):
    """The body, or its first lines and a link to the whole list, never longer than `limit`."""
    if len(body) <= limit:
        return body
    ending = f"\n\n...\n\nThe list is long: the complete notes are in [{CHANGELOG}]({full}).\n"
    kept = body[:limit - len(ending) - 8].rsplit("\n", 1)[0].rstrip()   # 8 is room to close a block of code
    open_fence = None
    for mark in FENCE.findall(kept):
        if open_fence is None:
            open_fence = mark
        elif mark[0] == open_fence[0] and len(mark) >= len(open_fence):
            open_fence = None
    return kept + (f"\n{open_fence[:4]}" if open_fence else "") + ending


def notes_for(tag, text, url):
    """(notes, the section used or None) of a version tag."""
    found = TAG.match(tag)
    if not found:
        raise repo.ToolError(f"'{tag}' is not a version tag: vX.Y.Z, and -alpha, -beta or -rc with .N for a pre-release")
    have = sections(text.replace("\r\n", "\n"))
    full = f"{url}/blob/{tag}/{CHANGELOG}"
    for name in (tag[1:], found.group(1), "Unreleased"):
        body = have.get(name, "").strip()
        if body:
            return cut(absolute_links(body, url, tag) + "\n", full), name
    return f"See [{CHANGELOG}]({full}) for what changed.\n", None


def promote(text, version, date):
    """The changelog with Unreleased renamed to the version and a new empty Unreleased above it."""
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise repo.ToolError(f"'{version}' is not MAJOR.MINOR.PATCH")
    have = sections(text)
    if version in have:
        raise repo.ToolError(f"{CHANGELOG} already has a section {version}")
    if not have.get("Unreleased", "").strip():
        raise repo.ToolError(f"{CHANGELOG} has no Unreleased changes to promote")
    heading = next(h for h in HEADING.finditer(text) if (h.group(1) or h.group(2)) == "Unreleased")
    name = f"[{version}]" if heading.group(1) else version
    return text[:heading.end()] + f"\n\n## {name} - {date}" + text[heading.end():]


def main(argv):
    parser = argparse.ArgumentParser(prog="release_notes", description="The notes of a release, from CHANGELOG.md.")
    parser.add_argument("tag", nargs="?", help="a version tag such as v1.0.0")
    parser.add_argument("--out", help="write the notes in this file in place of printing them")
    parser.add_argument("--promote", metavar="VERSION", help="rename Unreleased to VERSION in CHANGELOG.md")
    parser.add_argument("--date", help="the date of the promoted version (today)")
    parser.add_argument("--root", help="the repository")
    options = parser.parse_args(argv)
    if bool(options.tag) == bool(options.promote):
        parser.error("give a tag, or --promote VERSION")
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        root = repo.root(options.root)
        path = os.path.join(root, CHANGELOG)
        with open(path, encoding="utf-8-sig", newline="") as f:
            text = f.read().replace("\r\n", "\n")
        if options.promote:
            date = options.date or datetime.date.today().isoformat()
            text = promote(text, options.promote, date)
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(text)
            print(f"{CHANGELOG}: Unreleased is now {options.promote} - {date}")
            import check_structure   # it reads this module too
            if check_structure.version_of(root) is not None:      # the kit
                check_structure.set_version(root, options.promote)
                print(f"UI/: the version is now {options.promote}")
            return 0
        notes, used = notes_for(options.tag, text, f"https://github.com/{repo.repository(root)}")
        if options.out:
            with open(options.out, "w", encoding="utf-8", newline="\n") as f:
                f.write(notes)
        else:
            sys.stdout.write(notes)
    except (repo.ToolError, OSError, UnicodeDecodeError) as e:
        print(f"release_notes: {e}", file=sys.stderr)
        return 1
    print(f"release notes: {'section ' + used if used else 'no section, pointing to ' + CHANGELOG}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
