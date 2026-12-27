"""Installs the addon in the AddOns folder of the game, to try it: each folder of the entry `folders` of kit.toml, with the
libraries and the kit fetched in it, as the package would hold them.

The folder is `addons` of [paths] in tools/local.ini (git-ignored, see local.example.ini of the kit). A second working copy
without a tools/local.ini takes the one of the main copy.

What stays out: files whose name begins with a dot, Markdown files, and what the `ignore:` list of .pkgmeta names, the one of
the addon and the one of each external. A toc with @project-version@ gets the last tag and "+dev" (v0.16.0+dev).
The folders are replaced once every new one is whole, all of them or none: when one cannot be, the old ones are put back, and if
that fails too they are kept and the message says where. A link is never touched. The saved settings (WTF) stay.

Usage: python tools/kit.py install-addon [--addons <folder>]

Adapted from tools/install_addon.py of Azeroth Accord, Azeroth Prestige, Azeroth Threatwarden, Finland Dragon Credit Points
and Azeroth Unspoken, same author, GPL-3.0.
"""
import argparse
import fnmatch
import os
import re
import shutil
import sys
import tempfile
from typing import NamedTuple

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import repo  # noqa: E402

VERSION = "@project-version@"


def ignore_list(folder):
    """The patterns of `ignore:` in the .pkgmeta of a folder."""
    path = os.path.join(folder, ".pkgmeta")
    if not os.path.isfile(path):
        return []
    patterns, inside = [], False
    for line in kit.read_text(path)[0].splitlines():
        line = re.sub(r"(^|\s)#.*$", "", line).rstrip()
        item = re.match(r"^\s*-\s+(.+)$", line)
        if inside and item:
            patterns.append(kit.unquote(item.group(1)))
        elif line and not line[0].isspace():
            inside = line == "ignore:"
    return patterns


def what_stays_out(root):
    """A function of a path from the root, with /: whether the package would leave it out."""
    externals = kit.read_externals(root) if os.path.isfile(os.path.join(root, ".pkgmeta")) else []
    for external in externals:
        folder = os.path.join(root, external.target)
        if not os.path.isdir(folder) or not os.listdir(folder):
            raise repo.ToolError(f"{external.target} is missing: run `python tools/kit.py fetch` first")
    targets = [e.target for e in externals]
    lists = [("", ignore_list(root))] + [(t + "/", ignore_list(os.path.join(root, t))) for t in targets]

    def out(path):
        # What an external brings, and the way to it, is never left out by a pattern of a folder around it.
        if any(t == path or t.startswith(path + "/") for t in targets):
            return False
        name = path.rsplit("/", 1)[-1]
        if name.startswith(".") or name.lower().endswith(".md"):
            return True
        for start, patterns in lists:
            if path.startswith(start):
                here = path[len(start):]
                # As in the packager: an entry with a / at its end leaves nothing out.
                if any(fnmatch.fnmatchcase(here, p) for p in patterns if not p.endswith("/")):
                    return True
        return False

    return out


def dev_version(root):
    """"v<last tag>+dev", or None without a tag of a release."""
    tag = repo.out(root, "describe", "--tags", "--abbrev=0", "--match", "v*", check=False)
    return tag + "+dev" if re.fullmatch(r"v\d+\.\d+\.\d+[\w.-]*", tag) else None


def copy(root, folder, destination, out):
    def ignore(here, names):
        base = os.path.relpath(here, root).replace(os.sep, "/")
        return [n for n in names if out(f"{base}/{n}")]

    shutil.copytree(os.path.join(root, folder), destination, ignore=ignore)


def stamp(root, folder, destination, tocs, version):
    for toc in tocs:
        if not toc.startswith(folder + "/"):
            continue
        path = os.path.join(destination, *toc[len(folder) + 1:].split("/"))
        if os.path.isfile(path):
            with open(path, "rb") as f:
                data = f.read()
            if VERSION.encode() in data:
                with open(path, "wb") as f:
                    f.write(data.replace(VERSION.encode(), version.encode()))


class Folder(NamedTuple):
    target: str          # what kit.swap() reads of an entry: the folder to replace, here a whole path


def replace(addons, staging, targets):
    """Puts staging/<index>/new in the place of each target, as kit.py puts its copies: all of them or none."""
    try:
        kit.swap(addons, [Folder(t) for t in targets], staging)
    except kit.KitError as e:
        if os.path.isfile(os.path.join(staging, kit.STAGING_MARKER)):
            raise repo.ToolError(f"{e}") from None
        raise repo.ToolError(f"{e}\nThe old copies are kept in {staging}: move them back by hand") from None


def install(root, addons):
    """Puts every shipped folder in `addons`. Returns the paths installed."""
    settings = kit.read_settings(root)
    folders = [f.rstrip("/") for f in settings.folders]
    names = [f.rsplit("/", 1)[-1] for f in folders]
    if len({n.casefold() for n in names}) != len(names):
        raise repo.ToolError("two folders of kit.toml have the same name: in the game they would be one")
    for folder, name in zip(folders, names):
        target = os.path.join(addons, name)
        if kit.is_link(target):
            raise repo.ToolError(f"{target} is a link, not a copy: remove the link by hand")
        if os.path.isfile(target):
            raise repo.ToolError(f"{target} is a file: move it away")
        if kit.inside(root, target) or kit.inside(target, os.path.join(root, folder)):
            raise repo.ToolError("the AddOns folder leads into the repository: nothing was changed")
    out, version = what_stays_out(root), dev_version(root)
    staging = tempfile.mkdtemp(prefix=".kit-install-", dir=addons)
    marker = os.path.join(staging, kit.STAGING_MARKER)   # kit.swap() removes it when the folder holds what must be kept
    try:
        kit.write_bytes(marker, b"")
        for index, folder in enumerate(folders):          # everything is copied before anything is replaced
            new = os.path.join(staging, str(index), "new")
            copy(root, folder, new, out)
            if version:
                stamp(root, folder, new, settings.toc, version)
        installed = [os.path.join(addons, name) for name in names]
        replace(addons, staging, installed)
    finally:
        if os.path.isfile(marker) or not os.listdir(staging):
            shutil.rmtree(staging, ignore_errors=True)
    return installed, version


def main(argv):
    parser = argparse.ArgumentParser(prog="install_addon", description="Installs the addon in the AddOns folder of the game.")
    parser.add_argument("--addons", help="the AddOns folder, in place of the one of tools/local.ini")
    parser.add_argument("--root", help="the repository")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        root = repo.root(options.root)
        addons = (options.addons or repo.local_value(root, "paths", "addons")).strip().strip('"')
        if not addons or "<" in addons:
            raise repo.ToolError("set `addons` of [paths] in tools/local.ini to the AddOns folder of the game")
        if not os.path.isdir(addons):
            raise repo.ToolError(f"the AddOns folder does not exist: {addons}")
        installed, version = install(root, os.path.abspath(addons))
    except (repo.ToolError, kit.KitError, OSError, shutil.Error) as e:
        print(f"install_addon: {e}", file=sys.stderr)
        return 1
    for target in installed:
        print(f"installed {target}")
    print(f"Version {version or 'as written in the toc'}. In game: /reload.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
