"""Builds the package of an addon on the computer, without the packager: the files check_package works out from .pkgmeta, in
one zip, then checked like a package the packager made.

Usage: python tools/kit.py build-package [--out <zip>] [--root <folder>]

Without --out the zip is build/<package-as>.zip. A .toc with @project-version@ gets the last tag and "+dev", or "dev" without a
tag. It is not a release: the packager also adds CHANGELOG.md and writes the text files with Windows line endings.

Written for the kit.
"""
import argparse
import os
import sys
import tempfile
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_package  # noqa: E402  (what the packager would ship)
import install_addon  # noqa: E402  (the version of a build that is not a release)
import kit  # noqa: E402
import repo  # noqa: E402


def build(root, out):
    """(problems, files) of the zip written at `out`, which is removed when it has a problem."""
    sources = check_package.Sources(root)
    version = (install_addon.dev_version(root) or "dev").encode()
    tocs = {check_package.moved(toc, sources.package, sources.moves) for toc in sources.settings.toc}
    folder = os.path.dirname(os.path.abspath(out))
    os.makedirs(folder, exist_ok=True)
    handle, temporary = tempfile.mkstemp(prefix=".kit-", dir=folder)
    os.close(handle)
    try:
        with zipfile.ZipFile(temporary, "w", zipfile.ZIP_DEFLATED) as archive:
            for place, path in sorted(sources.shipped.items()):
                with open(os.path.join(root, *path.split("/")), "rb") as f:
                    data = f.read()
                if place in tocs:
                    data = data.replace(install_addon.VERSION.encode(), version)
                archive.writestr(place, data)
        problems, files = check_package.check_made(root, temporary)
        if not problems:
            os.replace(temporary, out)
    finally:
        if os.path.exists(temporary):
            os.remove(temporary)
    return problems, files


def main(argv):
    parser = argparse.ArgumentParser(prog="build_package", description="Builds the package of an addon, without the packager.")
    parser.add_argument("--out", help="the zip to write (build/<package>.zip)")
    parser.add_argument("--root", help="the repository of the addon")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        root = repo.root(options.root)
        out = os.path.abspath(options.out) if options.out else \
            os.path.join(root, "build", check_package.layout(root)[0] + ".zip")
        problems, files = build(root, out)
    except (repo.ToolError, kit.KitError, OSError, zipfile.BadZipFile) as e:
        print(f"build_package: {e}", file=sys.stderr)
        return 1
    for problem in problems:
        print(problem)
    if problems:
        print(f"no package: {len(problems)} problem(s).")
        return 1
    print(f"package: {out} ({len(files)} files)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
