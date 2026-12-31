"""Ships a finished step in two calls: the pull request, then main moved to the commit that was reviewed.

GitHub's merge buttons and `gh pr merge` write the commit with the personal address of the account, so they are never used:
main moves only by `git push origin <sha>:refs/heads/main`, a fast-forward.

1. python tools/kit.py ship-step --title "K1: words" --body-file pr.md [--commit "message"]
   Refuses main, changes that are not committed (without --commit) and any commit of the branch whose author or committer
   is not the noreply identity. Merges origin/main when it moved, runs the documentation check, the whole suite of the tests
   if the user chose so and, in an addon, the rule on documents, makes one commit on top of origin/main, pushes the branch, opens the pull request and waits for
   its checks. It does not move main.
     --commit "message"   first commits every pending change (git add -A) with this message
     --co-author "Name <email>"   the Co-Authored-By line, when no commit of the step has one
     --suite, --no-suite  the whole suite runs, or not: it is the user's choice. With neither it asks in a terminal, where Enter
                          is no; where nobody can answer it ships without the suite, and its last line says to ask the user
     --no-docs-needed     the rule on documents does not apply (a refactor, tests only)
2. python tools/kit.py ship-step --merge <sha>
   After the review: moves main to exactly that commit. It refuses a commit that is not the head of an open pull request,
   that is not one commit on top of origin/main, that the identity did not make, or whose checks are not green.

  --no-checks   for a repository whose pull requests have no check on GitHub
  --dry-run     says what would be done, changes nothing

Adapted from tools/ship_step.py of Azeroth Accord, Azeroth Prestige, Azeroth Threatwarden and Finland Dragon Credit Points,
same author, GPL-3.0.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import repo  # noqa: E402

NAME = "Finland6738"
EMAIL = "200480737+Finland6738" + repo.NOREPLY
# The variables win over every configuration of git, and over the same variables left in the shell.
IDENTITY = {"GIT_AUTHOR_NAME": NAME, "GIT_AUTHOR_EMAIL": EMAIL, "GIT_COMMITTER_NAME": NAME, "GIT_COMMITTER_EMAIL": EMAIL}
PAUSE = 10   # seconds between two looks at what GitHub has not registered yet
TRAILER = re.compile(r"^[A-Za-z]+(-[A-Za-z]+)+: ")


def stop(words):
    raise repo.ToolError(words)


def git(root, *args, check=True):
    return repo.git(root, *args, check=check, env=dict(os.environ, **IDENTITY))


def out(root, *args, check=True):
    return git(root, *args, check=check).stdout.strip()


def gh(root, *args, check=True, capture=True):
    try:
        done = subprocess.run(["gh", *args], cwd=root, capture_output=capture, encoding="utf-8", errors="replace")
    except FileNotFoundError:
        stop("`gh`, the command of GitHub, is not installed")
    if check and done.returncode != 0:
        stop(repo.redact(f"gh {' '.join(args[:2])} failed: {(done.stderr or done.stdout or '').strip()}"))
    return done


def commit_message(text, trailers_of=(), title=None, co_author=None):
    """`title` above `text`, then every Co-Authored-By of `text` and of `trailers_of`, each once, as the last lines."""
    found = {}

    def take(message):
        kept = []
        for line in (message or "").replace("\r\n", "\n").strip().split("\n"):
            if re.match(r"co-authored-by:", line, re.IGNORECASE):
                found.setdefault(" ".join(line.lower().split()), line.strip())
            else:
                kept.append(line.rstrip())
        return re.sub(r"\n{3,}", "\n\n", "\n".join(kept).strip("\n"))

    body = take(text)
    for other in trailers_of:
        take(other)
    if not found and co_author:
        take(co_author if co_author.lower().startswith("co-authored-by:") else "Co-Authored-By: " + co_author)
    if title:
        lines = body.split("\n")
        if lines[0].strip() == title.strip():
            body = "\n".join(lines[1:]).strip("\n")
        body = title + ("\n\n" + body if body else "")
    if not found:
        return body
    last = body.split("\n\n")[-1]
    joined = "\n\n" in body and all(TRAILER.match(line) for line in last.split("\n"))
    return body + ("\n" if joined else "\n\n") + "\n".join(found.values())


def commits(root, span):
    return out(root, "rev-list", "--reverse", span).split()


def require_identity(root, shas):
    """Refuses a commit that another identity made: it is never rewritten without a word. No address is printed."""
    for sha in shas:
        if out(root, "log", "-1", "--format=%an%x00%ae%x00%cn%x00%ce", sha).split("\0") != [NAME, EMAIL, NAME, EMAIL]:
            stop(f"commit {sha[:7]}: author or committer is not the noreply identity ({NAME}, see CLAUDE.md). Make it again "
                 "with that identity (`git commit --amend --reset-author` after setting user.name and user.email)")


def is_ancestor(root, old, new):
    return git(root, "merge-base", "--is-ancestor", old, new, check=False).returncode == 0


def run_tool(root, tool):
    """A tool of this copy of the kit, on the repository."""
    print(f"-- {tool}", flush=True)
    done = subprocess.run([sys.executable, "-X", "utf8", "-B", os.path.join(repo.KIT, "tools", tool + ".py")], cwd=root,
                          env=dict(os.environ, KIT_ADDON_ROOT=root))
    if done.returncode != 0:
        stop(f"{tool} failed: nothing was pushed")


def has_tests(root):
    tests = os.path.join(root, "Tests")
    return os.path.isdir(tests) and any(re.fullmatch(r"test_\w+\.(lua|py)", n) for n in os.listdir(tests))


def suite_wanted(root, options):
    """Whether the whole suite runs: only when the user says so. A session has no terminal: the step does not wait for an answer."""
    if options.suite is not None or not has_tests(root):
        return bool(options.suite)
    try:
        if sys.stdin and sys.stdin.isatty():
            return input("Run the whole suite of the tests? It can take many minutes. [y/N] ").strip().lower() in ("y", "yes")
    except EOFError:   # the null device of Windows says it is a terminal
        pass
    return False


def local_checks(root, no_docs_needed=False, suite=False):
    run_tool(root, "check_docs")
    if suite and has_tests(root):
        run_tool(root, "run_tests")
    elif has_tests(root):
        print("-- the whole suite of the tests was not run: say it in the pull request", flush=True)
    if os.path.isfile(os.path.join(root, "kit.toml")) and not no_docs_needed:
        run_tool(root, "check_pr_docs")


def open_pulls(root):
    return json.loads(gh(root, "pr", "list", "--state", "open", "--limit", "100", "--json",
                         "number,headRefName,headRefOid").stdout or "[]")


def wait_for_checks(root, number, without):
    if without:
        return
    for attempt in range(12):   # a check needs a few seconds to be registered after the push
        listed = gh(root, "pr", "checks", number, "--json", "name", "--jq", "length", check=False).stdout.strip()
        if listed not in ("", "0"):
            break
        if attempt < 11:
            time.sleep(PAUSE)
    else:
        stop(f"pull request {number} has no check on GitHub: it stays open. When the repository has none, use --no-checks")
    if gh(root, "pr", "checks", number, "--watch", "--fail-fast", "--interval", "15", check=False, capture=False).returncode:
        stop(f"the checks of pull request {number} are not green: it stays open")


def prepare(root, options):
    branch = out(root, "branch", "--show-current")
    if branch in ("", "main"):
        stop("run this on the branch of a step (step/..., fix/..., docs/...), never on main")
    body = os.path.abspath(options.body_file)
    if not os.path.isfile(body):
        stop(f"{options.body_file} not found")
    pending = out(root, "status", "--porcelain")
    if pending and not options.commit:
        stop("there are changes that are not committed: commit them, or pass --commit \"message\"")
    if not options.dry_run:
        out(root, "fetch", "origin", "main")
    require_identity(root, commits(root, "origin/main..HEAD"))
    if options.dry_run:
        print(f"dry run: {branch} would be committed, checked, made one commit on origin/main, pushed, and its pull request "
              "opened. Nothing was changed.")
        return
    suite = suite_wanted(root, options)   # before anything is changed
    if pending:
        git(root, "add", "-A")
        git(root, "commit", "-m", commit_message(options.commit, co_author=options.co_author))
    if not is_ancestor(root, "origin/main", "HEAD"):
        if git(root, "merge", "--no-edit", "origin/main", check=False).returncode != 0:
            git(root, "merge", "--abort", check=False)
            stop("merging origin/main gives conflicts: resolve them by hand, then ship again")
    if git(root, "diff", "--quiet", "origin/main", "HEAD", check=False).returncode == 0:
        stop("the branch changes nothing of origin/main")
    local_checks(root, options.no_docs_needed, suite)
    if out(root, "status", "--porcelain"):
        stop("the checks changed files of the repository: look at them, then ship again")

    shas = commits(root, "origin/main..HEAD")
    if len(shas) != 1 or out(root, "rev-parse", "HEAD^") != out(root, "rev-parse", "origin/main"):
        messages = [out(root, "log", "-1", "--format=%B", sha) for sha in shas
                    if len(out(root, "log", "-1", "--format=%P", sha).split()) == 1]   # not the merges of main
        text = options.commit or "\n\n".join(messages)
        message = commit_message(text, messages, options.title, options.co_author)
        git(root, "reset", "--soft", "origin/main")
        git(root, "commit", "-m", message)
    sha = out(root, "rev-parse", "HEAD")
    require_identity(root, [sha])

    out(root, "push", "--force-with-lease", "-u", "origin", branch)
    number = next((str(p["number"]) for p in open_pulls(root) if p["headRefName"] == branch), None)
    if number:
        print(f"pull request {number} is already open: it now holds the new commit")
    else:
        gh(root, "pr", "create", "--base", "main", "--head", branch, "--title", options.title, "--body-file", body)
        number = str(json.loads(gh(root, "pr", "view", branch, "--json", "number").stdout)["number"])
    wait_for_checks(root, number, options.no_checks)
    print(f"pull request {number} is ready for review, commit {sha}\n"
          f"After the review: python tools/kit.py ship-step --merge {sha}")
    if options.suite is None and not suite and has_tests(root):
        print("The whole suite of the tests did not run: it is the user's choice, ask them (--suite runs it)")


def main_worktree(root):
    """The working copy that has main checked out, or None."""
    path = None
    for line in out(root, "worktree", "list", "--porcelain").splitlines():
        if line.startswith("worktree "):
            path = line[len("worktree "):]
        elif line == "branch refs/heads/main":
            return path
    return None


def tidy(root, branch, sha):
    """The branch of the step goes, the local main follows. Nothing here can undo or fail what was shipped."""
    # Only if it is still where it was reviewed.
    git(root, "push", f"--force-with-lease=refs/heads/{branch}:{sha}", "origin", f":refs/heads/{branch}", check=False)
    owner = main_worktree(root)
    if owner is None:
        git(root, "fetch", "origin", "main:main", check=False)
    elif os.path.normcase(os.path.realpath(owner)) == os.path.normcase(os.path.realpath(root)):
        git(root, "merge", "--ff-only", "origin/main", check=False)
    else:   # the checkout of somebody else: it takes the commit with its next pull
        print("main is checked out in another working copy: it was left as it is")
    git(root, "fetch", "origin", check=False)
    git(root, "branch", "-d", branch, check=False)   # only a branch that is whole in main, and not checked out


def merge(root, options):
    sha = git(root, "rev-parse", "--verify", "--quiet", options.merge + "^{commit}", check=False).stdout.strip()
    if not sha:
        stop(f"'{options.merge}' is not a commit of this repository")
    out(root, "fetch", "origin", "main")
    pull = next((p for p in open_pulls(root) if p["headRefOid"] == sha), None)
    if not pull:
        stop(f"commit {sha[:7]} is not the head of an open pull request: only what was reviewed there moves main")
    number = str(pull["number"])
    parents = out(root, "log", "-1", "--format=%P", sha).split()
    if parents != [out(root, "rev-parse", "origin/main")]:
        stop(f"commit {sha[:7]} is not one commit on top of origin/main: ship the step again, and have it reviewed again")
    require_identity(root, [sha])
    wait_for_checks(root, number, options.no_checks)
    if options.dry_run:
        print(f"dry run: main would move to {sha} (pull request {number}). Nothing was changed.")
        return
    if git(root, "push", "origin", f"{sha}:refs/heads/main", check=False).returncode != 0:
        stop("main could not be moved: it moved meanwhile, or the server refused the push")
    for _ in range(6):   # GitHub needs a moment to see that the head of the pull request is on main
        if '"MERGED"' in gh(root, "pr", "view", number, "--json", "state", check=False).stdout:
            break
        time.sleep(PAUSE / 2)
    else:
        print(f"pull request {number} is not shown as merged yet: look at it on GitHub")
    tidy(root, pull["headRefName"], sha)
    print(f"shipped pull request {number}: main is now {sha}")


def main(argv):
    parser = argparse.ArgumentParser(prog="ship_step", description="Ships a finished step.")
    parser.add_argument("--title", help="the title of the pull request and of the commit")
    parser.add_argument("--body-file", help="the text of the pull request")
    parser.add_argument("--commit", help="commit every pending change first, with this message")
    parser.add_argument("--co-author")
    parser.add_argument("--suite", action=argparse.BooleanOptionalAction, help="run the whole suite of the tests, or not; else it asks")
    parser.add_argument("--no-docs-needed", action="store_true")
    parser.add_argument("--merge", metavar="SHA", help="move main to the reviewed commit")
    parser.add_argument("--no-checks", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--root", help="the repository")
    options = parser.parse_args(argv)
    if options.merge:
        if options.title or options.body_file or options.commit:
            parser.error("--merge takes the reviewed commit and nothing to commit or to open")
    elif not options.title or not options.body_file:
        parser.error("--title and --body-file are needed (or --merge SHA)")
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        root = repo.root(options.root)
        (merge if options.merge else prepare)(root, options)
    except (repo.ToolError, OSError) as e:
        print(f"Stopped: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
