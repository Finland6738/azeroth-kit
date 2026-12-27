"""Publishes docs/wiki to the GitHub wiki of the repository. docs/wiki/*.md is the only source of the wiki.

It clones the wiki into a temporary folder, copies every page with a "generated" note on top, copies the images the pages
show into images/, removes the pages and images that are gone, and commits and pushes. A link from a page to another file
of the repository is made absolute, because the wiki has no such file.

GitHub makes the wiki only after its first page is saved in the browser: until then the clone fails and the exit code is 2
(0 with --warn-if-missing). In GitHub Actions the token comes from WIKI_TOKEN or GITHUB_TOKEN and goes in an HTTP header,
never in an address; the commits are of github-actions[bot]. Elsewhere the identity is the one of git, and it must be a
noreply address.

Usage: python tools/kit.py sync-wiki [--dry-run] [--no-push] [--wiki-dir <clone>] [--wiki-url <address>] [--warn-if-missing]
  --dry-run          shows what would change: nothing is committed or pushed
  --no-push          commits in the clone and keeps it, without a push
  --wiki-dir <dir>   an existing clone in place of a new one
  --wiki-url <url>   the wiki to clone, in place of the one of the repository

Adapted from tools/sync_wiki.py of Azeroth Accord, Azeroth Prestige, Azeroth Threatwarden, Finland Dragon Credit Points and
Azeroth Unspoken, same author, GPL-3.0.
"""
import argparse
import base64
import glob
import os
import posixpath
import re
import shutil
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import repo  # noqa: E402

SOURCE = "docs/wiki"
BOT = ("github-actions[bot]", "41898282+github-actions[bot]@users.noreply.github.com")
NOTE = ("<!-- Generated from docs/wiki of the repository. Do not edit this page here: changes are overwritten. "
        "Edit docs/wiki and open a pull request. -->\n\n")
# The kinds GitHub shows as wiki pages: those no longer in docs/wiki are removed.
PAGE_EXTENSIONS = (".md", ".markdown", ".mediawiki", ".textile", ".rdoc", ".org", ".creole", ".asciidoc", ".rst", ".pod")
IMAGE = r"\.(?:png|gif|jpe?g|svg|webp)"
IMAGE_LINK = re.compile(r"(!\[[^\]]*\]\()([^)\s]+" + IMAGE + r")(\))", re.IGNORECASE)
HTML_IMAGE = re.compile(r'(\b(?:src|srcset)=")([^"\s]+' + IMAGE + r')(")', re.IGNORECASE)   # <img>, <picture>
OTHER_LINK = re.compile(r"(?<!!)(\[[^\]]*\]\()([^)\s]+)(\))")
ABSOLUTE = re.compile(r"^(?:[a-z][a-z0-9+.-]*:|//|#)", re.IGNORECASE)
IMAGE_DIR = "images"


def token():
    return os.environ.get("WIKI_TOKEN") or os.environ.get("GITHUB_TOKEN") or ""


def scrub(text):
    """The token is never printed, in any of its two forms."""
    secret = token()
    if secret:
        text = text.replace(secret, "***").replace(base64.b64encode(f"x-access-token:{secret}".encode()).decode(), "***")
    return repo.redact(text)


def remote_git(folder, *args):
    """git with the token, when there is one, and never a question."""
    header = []
    if token():
        basic = base64.b64encode(f"x-access-token:{token()}".encode()).decode()
        header = ["-c", "http.https://github.com/.extraheader=AUTHORIZATION: basic " + basic]
    return repo.git(folder, *header, *args, check=False, env=dict(os.environ, GIT_TERMINAL_PROMPT="0"))


def identity(root):
    if os.environ.get("GITHUB_ACTIONS") == "true":
        return BOT
    name = repo.out(root, "config", "user.name", check=False)
    email = repo.out(root, "config", "user.email", check=False)
    if not name or not email.endswith(repo.NOREPLY):
        raise repo.ToolError("the identity of git is not a GitHub noreply address: set user.name and user.email first")
    return name, email


def source_pages(root, name):
    """(pages, images): the text of each page to publish, and {name in images/: path} of the images they show."""
    folder = os.path.join(root, *SOURCE.split("/"))
    pages, images = {}, {}

    def local(target):
        """The path from the root of the repository of what a page links, or None."""
        path = posixpath.normpath(posixpath.join(SOURCE, target))
        full = os.path.join(root, *path.split("/"))
        return path if not path.startswith("..") and os.path.exists(full) and kit.inside(root, full) else None

    for file in sorted(glob.glob(os.path.join(glob.escape(folder), "*.md"))):
        page = os.path.basename(file)
        text = kit.read_text(file)[0].replace("\r\n", "\n")

        def image(m, page=page):
            if ABSOLUTE.match(m.group(2)):
                return m.group(0)
            path = local(m.group(2))
            if not path:
                raise repo.ToolError(f"{page}: the image {m.group(2)} is not a file of the repository")
            short = posixpath.basename(path)
            if images.setdefault(short, os.path.join(root, *path.split("/"))) != os.path.join(root, *path.split("/")):
                raise repo.ToolError(f"{page}: two different images are called {short}")
            return f"{m.group(1)}https://raw.githubusercontent.com/wiki/{name}/{IMAGE_DIR}/{short}{m.group(3)}"

        def link(m):
            target, mark, anchor = m.group(2).partition("#")
            path = None if ABSOLUTE.match(m.group(2)) else local(target)
            if not path or path == SOURCE or path.startswith(SOURCE + "/"):
                return m.group(0)   # another page, an address, or nothing this tool knows
            return f"{m.group(1)}https://github.com/{name}/blob/main/{path}{mark}{anchor}{m.group(3)}"

        pages[page] = NOTE + OTHER_LINK.sub(link, HTML_IMAGE.sub(image, IMAGE_LINK.sub(image, text)))
    if "Home.md" not in pages:
        raise repo.ToolError(f"{SOURCE}/Home.md is missing: nothing to publish")
    return pages, images


def read(path):
    if not os.path.isfile(path):
        return None
    with open(path, "rb") as f:
        return f.read()


def apply(pages, images, wiki):
    """Writes the pages and images in the clone, removes what is gone. Returns (written, removed)."""
    wanted = {name: text.encode("utf-8") for name, text in pages.items()}
    wanted.update({f"{IMAGE_DIR}/{name}": read(path) for name, path in images.items()})
    there = [n for n in os.listdir(wiki) if n.lower().endswith(PAGE_EXTENSIONS)]
    folder = os.path.join(wiki, IMAGE_DIR)
    if os.path.isdir(folder):
        there += [f"{IMAGE_DIR}/{n}" for n in os.listdir(folder)]
    removed = sorted(n for n in there if n not in wanted and os.path.isfile(os.path.join(wiki, *n.split("/"))))
    for name in removed:
        os.remove(os.path.join(wiki, *name.split("/")))
    written = []
    for name, data in sorted(wanted.items()):
        path = os.path.join(wiki, *name.split("/"))
        if read(path) != data:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
            written.append(name)
    return written, removed


def publish(root, options, temporary):
    author, email = identity(root)
    name = repo.repository(root)
    pages, images = source_pages(root, name)
    wiki = os.path.abspath(options.wiki_dir) if options.wiki_dir else os.path.join(temporary, "wiki")
    if not options.wiki_dir:
        url = options.wiki_url or f"https://github.com/{name}.wiki.git"
        done = remote_git(root, "clone", "--depth", "1", url, wiki)
        if done.returncode != 0:
            words = (done.stderr + done.stdout).lower()
            if "not found" not in words and "does not exist" not in words:
                raise repo.ToolError(scrub("git clone failed:\n" + done.stderr))
            how = (f"The wiki does not exist yet. GitHub makes it after the first page is saved: open "
                   f"https://github.com/{name}/wiki, create that page, then run this again.")
            if options.warn_if_missing:
                actions = os.environ.get("GITHUB_ACTIONS") == "true"
                print(("::warning title=Wiki not published yet::" if actions else "WARNING: ") + how)
                return 0
            print(how)
            return 2
    elif options.dry_run:
        shutil.copytree(wiki, os.path.join(temporary, "wiki"), ignore=shutil.ignore_patterns(".git"))
        wiki = os.path.join(temporary, "wiki")

    written, removed = apply(pages, images, wiki)
    for file in written:
        print("  write  " + file)
    for file in removed:
        print("  remove " + file)
    if not written and not removed:
        print("The wiki is already up to date.")
        return 0
    if options.dry_run:
        print(f"Dry run: {len(written)} files to write, {len(removed)} to remove. Nothing committed.")
        return 0
    head = (os.environ.get("GITHUB_SHA") or "")[:7] or repo.out(root, "rev-parse", "--short", "HEAD", check=False) or "unknown"
    repo.git(wiki, "add", "-A")
    env = dict(os.environ, GIT_AUTHOR_NAME=author, GIT_AUTHOR_EMAIL=email, GIT_COMMITTER_NAME=author, GIT_COMMITTER_EMAIL=email)
    repo.git(wiki, "commit", "-m", f"Sync from {SOURCE} at {head}", env=env)
    if options.no_push:
        print(f"Committed in {wiki}, not pushed (--no-push).")
        return 0
    done = remote_git(wiki, "push", "origin", "HEAD")
    if done.returncode != 0:
        raise repo.ToolError(scrub("git push failed:\n" + done.stderr))
    print(f"Published {len(written)} files, removed {len(removed)}: https://github.com/{name}/wiki")
    return 0


def main(argv):
    parser = argparse.ArgumentParser(prog="sync_wiki", description="Publishes docs/wiki to the GitHub wiki.")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--no-push", action="store_true")
    parser.add_argument("--wiki-dir")
    parser.add_argument("--wiki-url")
    parser.add_argument("--warn-if-missing", action="store_true")
    parser.add_argument("--root", help="the repository")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    temporary = tempfile.mkdtemp(prefix="kit-wiki-")
    keep = options.no_push and not options.dry_run and not options.wiki_dir   # the clone is what there is to look at
    try:
        return publish(repo.root(options.root), options, temporary)
    except (repo.ToolError, kit.KitError, OSError) as e:
        keep = False
        print(scrub(f"sync_wiki: {e}"), file=sys.stderr)
        return 1
    finally:
        if not keep:
            after = {"onexc": writable} if sys.version_info >= (3, 12) else {"onerror": writable}
            shutil.rmtree(temporary, **after)


def writable(function, path, error):
    """git makes read-only files, which Windows does not delete."""
    try:
        os.chmod(path, 0o700)
        function(path)
    except OSError:
        pass


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
