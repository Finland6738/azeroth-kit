"""The rule on documents for a pull request of an addon.

A change in a folder that is shipped (the entry `folders` of kit.toml) needs a change of CHANGELOG.md and of at least one
document: docs/, README.md and README.<language>.md, ROADMAP.md, or a Markdown file of a shipped folder, which is not a
change of the addon by itself. The label `no-docs-needed` skips the rule (a refactor, tests only).

Usage: python tools/kit.py check-pr-docs [--base <ref>]                         what differs from the ref (origin/main)
       python tools/kit.py check-pr-docs --files changed.txt [--labels l.txt]   a list of paths and of labels, one per line
Exit code: 0 the rule is kept or does not apply, 1 something to update, 2 it could not be checked.

Adapted from tools/check_pr_docs.py of Azeroth Accord, Azeroth Prestige, Azeroth Threatwarden, Finland Dragon Credit Points
and Azeroth Unspoken, same author, GPL-3.0.
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import repo  # noqa: E402

CHANGELOG = "CHANGELOG.md"
DOC_FILES = re.compile(r"^(README(\.[A-Za-z-]+)?|ROADMAP)\.md$")
SKIP_LABEL = "no-docs-needed"


def evaluate(files, labels, folders):
    """(kept, message). `folders` are those that are shipped, with /."""
    files = [f.strip().replace("\\", "/") for f in files if f.strip()]
    shipped = tuple(folder.rstrip("/") + "/" for folder in folders)
    markdown = [f for f in files if f.startswith(shipped) and f.lower().endswith(".md")]
    addon = [f for f in files if f.startswith(shipped) and f not in markdown]
    if not addon:
        return True, "No file of the addon changed: the rule on documents does not apply."
    if SKIP_LABEL in labels:
        return True, f"The label `{SKIP_LABEL}` is set: the rule on documents is skipped ({len(addon)} files of the addon)."
    missing = []
    if CHANGELOG not in files:
        missing.append(f"{CHANGELOG}: an entry for this change.")
    if not markdown and not any(f.startswith("docs/") or DOC_FILES.match(f) for f in files):
        missing.append("a document that describes what changed: docs/ (docs/wiki/ for what the player sees), README.md "
                       "or ROADMAP.md.")
    if not missing:
        return True, "The addon changed, and so did its changelog and its documents."
    shown = ", ".join(addon[:5]) + (f" and {len(addon) - 5} more" if len(addon) > 5 else "")
    return False, "\n".join([f"The addon changed ({shown}) and the documents did not follow. Please also update:"]
                            + [f"  - {m}" for m in missing]
                            + [f"When nothing needs documenting (a refactor, tests only), use the label `{SKIP_LABEL}`."])


def changed_files(root, base):
    """What differs from where the branch left `base`, committed or not. A file that moved counts with both its names."""
    start = repo.out(root, "merge-base", base, "HEAD")
    tracked = repo.out(root, "diff", "--name-only", "--no-renames", start)
    new = repo.out(root, "ls-files", "--others", "--exclude-standard")
    return (tracked + "\n" + new).splitlines()


def read_lines(path):
    with open(path, encoding="utf-8-sig") as f:
        return [line.strip() for line in f if line.strip()]


def main(argv):
    parser = argparse.ArgumentParser(prog="check_pr_docs", description="The rule on documents for a pull request.")
    parser.add_argument("--base", default="origin/main", help="the ref the branch is compared with (origin/main)")
    parser.add_argument("--files", help="a file with the changed paths, one per line, in place of git")
    parser.add_argument("--labels", help="a file with the labels of the pull request, one per line")
    parser.add_argument("--root", help="the repository")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        root = repo.root(options.root)
        folders = kit.read_settings(root).folders
        files = read_lines(options.files) if options.files else changed_files(root, options.base)
        ok, message = evaluate(files, read_lines(options.labels) if options.labels else [], folders)
    except (repo.ToolError, kit.KitError, OSError) as e:
        print(f"check_pr_docs: {e}", file=sys.stderr)
        return 2
    print(message)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
