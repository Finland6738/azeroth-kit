"""The check of a package, offline: it holds the game files and the licences, and nothing of the tests, tools and documents.

  check-package                      what the BigWigs packager would put in it, worked out from .pkgmeta, the files git
                                     tracks and the libraries and the kit fetched in the addon (`fetch` first)
  check-package --package <path>     a package the packager made: its zip, or the folder that holds its folders (.release).
                                     It is also compared with what was worked out, so run it on the same commit
  --list                             prints the files of the package

The rules:
  * only the shipped folders of kit.toml are at the top, and what their .toc and XML files load is inside;
  * the .toc of each shipped folder ends in a folder of its name at the top: the game sees no addon inside another, so a
    second folder needs its line in `move-folders`;
  * the kit is at one tag: every external of it, also those with `path:`;
  * every .lua, .xml, .toc, picture, font and sound of the shipped folders, of the libraries and of the kit is there: the
    `ignore:` list of the addon takes none away by mistake. What the list of a library or of the kit leaves out is its own
    choice, but what the .toc loads has to be there;
  * the licence of the addon, those of the libraries and of the kit, and one for each font (<Family>-OFL.txt);
  * nothing of the tests, tools and documents, in the addon and in the kit (a library ships as its authors made it);
  * .pkgmeta has no comment at the end of a line: the packager reads it as part of the value (but of `url:`);
  * a made package has its version filled in.

An exception is `[allow.package] "<path in the package>" = "why"` in kit.toml; a path ending in / is a folder.

How the packager reads .pkgmeta is from its release.sh, v2.7.0, and was tried with it: an `ignore:` entry of a folder or of a name that is not
there ends in /*, so one written with a slash at its end takes nothing away; an entry of the addon also applies to the
libraries; the list of a library is the one at the root of its repository, and with `path:` only its entries under that
path count.

It starts from tools/check_package.py of Azeroth Threatwarden and Azeroth Accord, same owner, GPL-3.0.
"""
import argparse
import fnmatch
import os
import re
import sys
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import install_addon  # noqa: E402  (the one reading of `ignore:`)
import kit  # noqa: E402
import lua_source as source  # noqa: E402
import repo  # noqa: E402

GAME = (".lua", ".xml", ".toc", ".tga", ".blp", ".ttf", ".otf", ".ogg", ".mp3")
FONTS = (".ttf", ".otf")
LICENCE = re.compile(r"(?i)^(?:(?:licen[cs]e|licensing|copying)(?:-[\w-]+)?(?:\.(?:txt|md))?|[\w-]+-(?:ofl|licen[cs]e)\.txt)$")
NOT_FOR_PLAYERS = {"tests", "docs", "tools", "mock", "gallery", "__pycache__"}
NOT_FOR_PLAYERS_SUFFIXES = (".md", ".py", ".pyc", ".ini", ".toml", ".sh", ".ps1", ".bat")


def licence(path):
    return bool(LICENCE.match(path.rpartition("/")[2]))


# --- as the packager reads .pkgmeta --------------------------------------------------------------------------------------

def packager_patterns(items, base, prefix="", path=""):
    """The shell patterns release.sh makes of an `ignore:` list (parse_ignore). Of the addon: base is its root. Of a
    library or of the kit: base is the root of its repository, prefix its folder in the addon, path its `path:`."""
    out, start = [], prefix + "/" if prefix else ""
    under = path.rstrip("/") + "/" if path else ""
    for item in items:
        if not item.startswith(under):
            continue
        item = item.removesuffix("/*")
        rest = item[len(under):]
        full = os.path.join(base, *item.split("/"))
        if os.path.isdir(full):
            out.append(f"{start}{rest}/*")
        elif os.path.isfile(full):
            out.append(start + rest)
        else:
            out += [start + rest, f"{start}{rest}/*"]
    return out


def matches(path, patterns):
    return any(fnmatch.fnmatchcase(path, pattern) for pattern in patterns)


def ignored_by(root):
    """A function of a path of the addon: whether its own `ignore:` list takes it out of the package."""
    patterns = packager_patterns(install_addon.ignore_list(root), root)
    return lambda path: matches(path, patterns)


def layout(root):
    """(package-as, [(folder, where it goes)]) of .pkgmeta."""
    path = os.path.join(root, ".pkgmeta")
    if not os.path.isfile(path):
        raise repo.ToolError(".pkgmeta is missing at the root of the addon")
    package, moves, section = None, [], None
    for line in kit.read_text(path)[0].splitlines():
        line = re.sub(r"(^|\s)#.*$", "", line).rstrip()
        if not line:
            continue
        if not line[0].isspace():
            section, _, value = line.partition(":")
            if section == "package-as":
                package = kit.unquote(value)
        elif section == "move-folders" and ":" in line:
            folder, _, target = line.strip().partition(":")
            moves.append((kit.unquote(folder).rstrip("/"), kit.unquote(target).rstrip("/")))
    if not package:
        raise repo.ToolError(".pkgmeta has no package-as")
    return package, moves


def moved(path, package, moves):
    """Where a file of the repository ends in the package."""
    inside = f"{package}/{path}"
    for folder, target in moves:
        if inside == folder or inside.startswith(folder + "/"):
            return target + inside[len(folder):]
    return inside


class Sources:
    """What the sources of an addon give: the files of the package as worked out, and those it has to hold."""

    def __init__(self, root):
        self.root = root
        self.settings = kit.read_settings(root)
        self.package, self.moves = layout(root)
        lines = kit.read_text(os.path.join(root, ".pkgmeta"))[0].splitlines()
        self.comments = [n for n, line in enumerate(lines, 1) if re.match(r"\s*[^\s#].*\s#", line)]
        self.externals = kit.read_externals(root)
        self.shipped = {}       # path in the package -> path in the addon
        self.wanted = {}        # path in the package -> why it has to be there
        targets = [e.target for e in self.externals]
        own = packager_patterns(install_addon.ignore_list(root), root)

        def add(path, why=None):
            place = moved(path, self.package, self.moves)
            if why:
                self.wanted[place] = why
            return place

        tracked = repo.git(root, "ls-files", "-z").stdout.split("\0")
        for path in tracked:
            if not path or any(part.startswith(".") for part in path.split("/")):
                continue
            if any(path.startswith(t + "/") for t in targets) or not os.path.isfile(os.path.join(root, path)):
                continue
            if not matches(path, own):
                self.shipped[add(path)] = path
        for folder in (f.rstrip("/") for f in self.settings.folders):
            for path in source.walk(root, folder):
                if path.lower().endswith(GAME) and not any(path.startswith(t + "/") for t in targets):
                    add(path, "a file of the addon")
        for path in tracked:    # the licences of the addon are at its root
            if path and "/" not in path and licence(path):
                add(path, "a licence of the addon")
        self.has_licence = any(path and "/" not in path and licence(path) for path in tracked)

        whole_kit = next((e for e in self.externals if e.is_kit and e.path is None), None)
        for external in self.externals:
            folder = os.path.join(root, external.target)
            if not os.path.isdir(folder) or not os.listdir(folder):
                raise repo.ToolError(f"{external.target} is missing: run `python tools/kit.py fetch` first")
            base = folder
            if external.path:      # the list is at the root of the repository: only the kit's can be read from here
                base = os.path.join(root, whole_kit.target) if external.is_kit and whole_kit else None
            theirs = packager_patterns(install_addon.ignore_list(base), base, external.target, external.path or "") \
                if base else []
            files = source.walk(root, external.target)
            keeps = [p for p in files if not matches(p, theirs)]
            for path in files:
                if not matches(path, own + theirs):
                    self.shipped[add(path)] = path
            folders = {p.rpartition("/")[0] for p in keeps if p.lower().endswith(GAME)}
            for path in keeps:
                if path.lower().endswith(GAME):
                    add(path, f"a file of {external.target}")
                elif licence(path) and (path.rpartition("/")[0] in folders or path.rpartition("/")[0] == external.target):
                    add(path, f"a licence of {external.target}")

    def read(self, place):
        return source.reader(self.root)(self.shipped[place])


# --- the rules -------------------------------------------------------------------------------------------------------------

def covers(allow, path):
    return any(path == key or key.endswith("/") and path.startswith(key) for key in allow)


def problems_of(sources, files, read):
    """The problems of a package: `files` is the set of its paths, read(path) gives a text."""
    settings, allow = sources.settings, sources.settings.allow.get("package", {})
    problems = [f".pkgmeta:{n}: a comment at the end of the line: the packager reads it as part of the value, "
                "give it a line of its own" for n in sources.comments]
    tags = {e.tag for e in sources.externals if e.is_kit}
    if len(tags) > 1:
        problems.append(f".pkgmeta: the externals of the kit name different tags ({', '.join(sorted(tags))}): they are one kit")
    tops = {f.rstrip("/").rsplit("/", 1)[-1] for f in settings.folders}
    for top in sorted({f.split("/", 1)[0] for f in files} - tops):
        first = min(f for f in files if f.startswith(top + "/") or f == top)
        if not covers(allow, top + "/"):
            problems.append(f"{top}/ is not a shipped folder of kit.toml (it holds {first})")
    for toc in settings.toc:
        place = moved(toc, sources.package, sources.moves)
        if place not in files:
            problems.append(f"{place}: the .toc is not in the package")
            continue
        folder = max((f.rstrip("/") for f in settings.folders if toc.startswith(f.rstrip("/") + "/")), key=len)
        seen = f"{folder.rsplit('/', 1)[-1]}{toc[len(folder):]}"
        if place != seen:
            problems.append(f"{place}: the game would not see it, its folder is not at the top: `move-folders` of .pkgmeta "
                            f"has to bring it to {seen}")
        for where, written, why in source.load(place, files, read)[1]:
            problems.append(f"{where}: loads {written}: {why}")
    if not sources.has_licence:
        problems.append("the addon has no LICENSE at its root")
    for place, why in sorted(sources.wanted.items()):
        if place not in files and not covers(allow, place):
            problems.append(f"{place} is not in the package: {why}")
    for place in sorted(files):
        folder, _, name = place.rpartition("/")
        if name.lower().endswith(FONTS):
            text = f"{folder}/{name.rsplit('.', 1)[0].split('-')[0]}-OFL.txt"
            if text not in files and not covers(allow, place):
                problems.append(f"{place}: the font has no licence ({text})")

    # Where each external ends: the rules on documents are for the addon and the kit.
    places = sorted(((moved(e.target, sources.package, sources.moves) + "/", e.is_kit) for e in sources.externals),
                    key=lambda p: -len(p[0]))
    for place in sorted(files):
        start, is_kit = next(((s, k) for s, k in places if place.startswith(s)), (None, None))
        if start and not is_kit:
            continue
        inside = place[len(start):] if start else place.split("/", 1)[-1]
        parts = inside.split("/")
        if licence(place) or covers(allow, place):
            continue
        folder = next((p for p in parts[:-1] if p.lower() in NOT_FOR_PLAYERS), None)
        if folder:
            problems.append(f"{place} would ship: of the folder {folder}/")
        elif parts[-1].lower().endswith(NOT_FOR_PLAYERS_SUFFIXES):
            problems.append(f"{place} would ship: a document or a tool")
    return problems


def check_sources(root):
    """(problems, files) of the package as .pkgmeta describes it."""
    sources = Sources(root)
    files = set(sources.shipped)
    return problems_of(sources, files, sources.read), sorted(files)


def made_package(path):
    """(files, read) of a zip, or of a folder that holds the folders of a package."""
    if os.path.isfile(path):
        with zipfile.ZipFile(path) as archive:
            data = {n: archive.read(n) for n in archive.namelist() if not n.endswith("/")}
        return set(data), lambda p: data[p].decode("utf-8-sig", errors="replace")
    if not os.path.isdir(path):
        raise repo.ToolError(f"no package at {path}")
    files = set()
    for top in sorted(os.listdir(path)):
        if os.path.isdir(os.path.join(path, top)) and not top.startswith("."):
            for here, _, names in os.walk(os.path.join(path, top)):
                files.update(os.path.relpath(os.path.join(here, n), path).replace(os.sep, "/") for n in names)
    if not files:
        raise repo.ToolError(f"no folder of a package in {path}")
    return files, source.reader(path)


def check_made(root, path):
    """(problems, files) of a package the packager made."""
    sources = Sources(root)
    files, read = made_package(path)
    changelog = f"{sources.package}/CHANGELOG.md"      # the packager writes this one itself
    problems = problems_of(sources, files - {changelog}, read)
    for toc in sources.settings.toc:
        place = moved(toc, sources.package, sources.moves)
        if place in files and "@project-version@" in read(place):
            problems.append(f"{place}: the version is not filled in")
    problems += [f"{p} is not in the package, the sources would ship it" for p in sorted(set(sources.shipped) - files)]
    problems += [f"{p} is in the package, the sources would not ship it"
                 for p in sorted(files - set(sources.shipped) - {changelog})]
    return problems, sorted(files)


def main(argv):
    parser = argparse.ArgumentParser(prog="check_package", description="The check of a package.")
    parser.add_argument("--package", help="a made package: its zip, or the folder that holds its folders")
    parser.add_argument("--list", action="store_true", help="print the files of the package")
    parser.add_argument("--root", help="the repository of the addon")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        root = repo.root(options.root)
        if options.package:
            problems, files = check_made(root, os.path.abspath(options.package))
        else:
            problems, files = check_sources(root)
    except (repo.ToolError, kit.KitError, OSError, zipfile.BadZipFile) as e:
        print(f"check_package: {e}", file=sys.stderr)
        return 1
    if options.list:
        for name in files:
            print(name)
    for problem in problems:
        print(problem)
    print(f"Package check: {len(files)} files, {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
