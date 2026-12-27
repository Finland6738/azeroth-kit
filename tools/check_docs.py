"""Documentation checks, run before every pull request. No package to install, no network, about a second.

  1. Every relative link in a Markdown file points to a file that exists, and its #anchor to a heading of that file.
  2. docs/adr/README.md lists every ADR; docs/roadmap/README.md and ROADMAP.md list every milestone.
  3. Every step of a milestone (### K1.2 — ...) says when it is done ("Done when") and has at least one box.
  4. Privacy: no email address except noreply ones, no personal path, none of the names listed in the git-ignored
     tools/local.ini. Every commit and tag of the history was made with a GitHub noreply address.
  5. Text files use LF line endings and are UTF-8.

It checks the addon when tools/kit.py runs it, else the repository of the current folder (tools/repo.py). From a second working
copy, the names are those of tools/local.ini of the main one, when it has none of its own.

Adapted from tools/check_docs.py of azeroth-lib and Azeroth Prestige, same author.
Usage: python -I -X utf8 tools/check_docs.py             in the kit (exit code 0 = all good, 1 = problems, one per line)
       python -I -X utf8 tools/kit.py check-docs         in an addon
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))   # -I hides the folder of the script
import repo  # noqa: E402

ROOT = repo.root()
TEXT_EXT = (".md", ".py", ".yml", ".yaml", ".lua", ".toc", ".xml", ".html", ".css", ".js", ".sh", ".json", ".toml",
            ".ini", ".txt", ".gitignore", ".gitattributes", ".pkgmeta")
LINK = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)\)")
EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")
PERSONAL_PATH = re.compile(r"(?<![A-Za-z])[A-Za-z]:[\\/]+(?:Users|Documents|repository|Program|Blizzard|SteamLibrary)"
                           r"|/home/[a-z]|/Users/[A-Za-z]", re.IGNORECASE)
NOREPLY = ("@users.noreply.github.com",)
ALLOWED_EMAIL = NOREPLY + ("@example.com", "noreply@anthropic.com")
# The licence text of a font is kept as its author wrote it, address included.
THIRD_PARTY_LICENCE = re.compile(r"^Media/.*(?:OFL|LICEN[CS]E)[^/]*\.txt$")
# These two files hold the patterns themselves, or examples of what must be refused.
OWN_PATTERNS = ("tools/check_docs.py", "Tests/test_check_docs.py")


def git(*args):
    return repo.git(ROOT, *args).stdout


def tracked_files():
    listed = git("ls-files", "--cached", "--others", "--exclude-standard").splitlines()
    return sorted({f for f in listed if f and os.path.isfile(os.path.join(ROOT, f))})


def read(path):
    with open(os.path.join(ROOT, path), "rb") as f:
        return f.read().decode("utf-8", errors="replace")


def without_code(text):
    """The text without fenced blocks and inline code, with as many lines as before."""
    text = re.sub(r"```.*?```", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)
    return re.sub(r"`[^`\n]*`", "", text)


def anchors(text):
    """The anchors GitHub gives the headings of a page: lower case, no punctuation, hyphens, -1 for a repeated one."""
    found, seen = set(), {}
    body = re.sub(r"```.*?```", "", text, flags=re.S)
    for m in re.finditer(r"^#{1,6}\s+(.+?)\s*#*$", body, re.M):
        name = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", m.group(1).lower())
        name = re.sub(r"[^\w\- ]", "", re.sub(r"[`*]", "", name)).replace(" ", "-")
        count = seen.get(name, 0)
        seen[name] = count + 1
        found.add(name if count == 0 else f"{name}-{count}")
    return found


def link_problems(pages, exists):
    """pages: {path: text} of the Markdown files; exists(path): whether the repository has that file or folder."""
    problems = []
    for path in sorted(pages):
        body = without_code(pages[path])
        for m in LINK.finditer(body):
            target, line = m.group(1), body.count("\n", 0, m.start()) + 1
            if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I):
                continue
            name, _, anchor = target.partition("#")
            full = os.path.normpath(os.path.join(os.path.dirname(path), name)).replace("\\", "/") if name else path
            if full.startswith("..") or not exists(full):
                problems.append(f"{path}:{line}: broken link -> {target}")
            elif anchor and full in pages and anchor not in anchors(pages[full]):
                problems.append(f"{path}:{line}: no such heading -> {target}")
    return problems


def index_problems(index, text, files, pattern):
    """Every file of `files` is linked from the text of `index`, and nothing else that looks like one."""
    listed = set(re.findall(pattern, text))
    return [f"{index} does not list {f}" for f in sorted(set(files) - listed)] + \
           [f"{index} lists a missing file: {f}" for f in sorted(listed - set(files))]


def step_problems(path, text):
    problems = []
    for block in re.split(r"^(?=### )", text, flags=re.M)[1:]:
        title = block.splitlines()[0][4:]
        if re.match(r"K\d+\.\w+ ", title):
            if "Done when" not in block or not re.search(r"^\s*- \[[ x]\] ", block, re.M):
                problems.append(f"{path}: step '{title}' does not say when it is done")
    return problems


def private_names():
    """The names of tools/local.ini, [privacy] names: lower case, three letters or more. Empty without the file."""
    raw = repo.local_value(ROOT, "privacy", "names")
    return [n.strip().lower() for n in re.split(r"[,\n]", raw) if len(n.strip()) >= 3]


def privacy_problems(path, text, names=()):
    problems = []
    if not THIRD_PARTY_LICENCE.match(path):
        for m in EMAIL.finditer(text):
            if not m.group(0).lower().endswith(ALLOWED_EMAIL):
                problems.append(f"{path}:{text.count(chr(10), 0, m.start()) + 1}: email address")
    for m in PERSONAL_PATH.finditer(text):
        problems.append(f"{path}:{text.count(chr(10), 0, m.start()) + 1}: personal path")
    low = text.lower()
    if any(re.search(r"(?<!\w)" + re.escape(n) + r"(?!\w)", low) for n in names):
        problems.append(f"{path}: a name listed in tools/local.ini")   # the name is not printed
    return problems


def identity_problems():
    """What is found is not printed: the output may be posted."""
    problems = []
    for line in git("log", "--all", "--format=%h%x09%ae%x09%ce").splitlines():
        commit, *emails = line.split("\t")
        if not all(e.lower().endswith(NOREPLY) for e in emails):
            problems.append(f"commit {commit}: author or committer is not a noreply address")
    for line in git("for-each-ref", "refs/tags", "--format=%(refname:short)%09%(taggeremail)").splitlines():
        tag, _, email = line.partition("\t")
        if email and not email.strip("<>").lower().endswith(NOREPLY):
            problems.append(f"tag {tag}: the tagger is not a noreply address")
    return problems


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    files = tracked_files()
    pages = {f: read(f) for f in files if f.endswith(".md")}
    problems = link_problems(pages, lambda p: os.path.exists(os.path.join(ROOT, p)))

    adrs = [os.path.basename(f) for f in files if re.match(r"^docs/adr/\d{4}-.+\.md$", f)]
    problems += index_problems("docs/adr/README.md", pages.get("docs/adr/README.md", ""), adrs, r"\((\d{4}-[^)#]+\.md)")
    milestones = [os.path.basename(f) for f in files if re.match(r"^docs/roadmap/K\d+-.+\.md$", f)]
    if milestones:
        problems += index_problems("docs/roadmap/README.md", pages.get("docs/roadmap/README.md", ""), milestones,
                                   r"\((K\d+-[^)#]+\.md)")
        problems += index_problems("ROADMAP.md", pages.get("ROADMAP.md", ""), milestones,
                                   r"\(docs/roadmap/(K\d+-[^)#]+\.md)")
    for name in milestones:
        problems += step_problems("docs/roadmap/" + name, pages["docs/roadmap/" + name])

    names = private_names()
    for path in files:
        if not path.endswith(TEXT_EXT) and path != "LICENSE":
            continue
        with open(os.path.join(ROOT, path), "rb") as f:
            data = f.read()
        if b"\r\n" in data:
            problems.append(f"{path}: CRLF line endings (use LF)")
        try:
            data.decode("utf-8")
        except UnicodeDecodeError:
            problems.append(f"{path}: not UTF-8")
        if path not in OWN_PATTERNS:
            problems += privacy_problems(path, read(path), names)
    problems += identity_problems()

    for p in problems:
        print(p)
    print(f"{len(files)} files checked, {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except repo.ToolError as e:
        sys.exit(f"check_docs: {e}")
