"""What the tools share: the repository they work on, git, and the git-ignored tools/local.ini. It is not a command.

The repository is the addon's when tools/kit.py runs a tool (KIT_ADDON_ROOT), else the one of the current folder.
"""
import configparser
import os
import re
import subprocess

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NOREPLY = "@users.noreply.github.com"


class ToolError(Exception):
    """A message for the person who runs the tool: no stack is shown with it."""


def git(folder, *args, check=True, env=None):
    done = subprocess.run(["git", "-c", "core.quotepath=off", *args], cwd=folder, capture_output=True, encoding="utf-8",
                          errors="replace", env=env)
    if check and done.returncode != 0:
        words = (done.stderr or done.stdout).strip()
        raise ToolError(redact(f"git {' '.join(args)} failed: {words}"))
    return done


def redact(text):
    """No token in a message: not the one of a URL, not one that looks like a GitHub token."""
    text = re.sub(r"(https?://)[^/\s'\"]*@", r"\1***@", str(text))
    return re.sub(r"gh[pousr]_[A-Za-z0-9]{16,}|github_pat_\w{16,}", "***", text)


def out(folder, *args, check=True):
    return git(folder, *args, check=check).stdout.strip()


def root(given=None):
    """The repository to work on: the given folder, KIT_ADDON_ROOT, the working copy of the current folder, or the kit."""
    named = given or os.environ.get("KIT_ADDON_ROOT")
    if named:
        return os.path.abspath(named)
    try:
        found = out(os.getcwd(), "rev-parse", "--show-toplevel", check=False)
    except OSError:
        return KIT
    return os.path.abspath(found) if found else KIT


def main_copy(folder):
    """The main working copy of the repository, also when `folder` is a second one (git worktree), or None."""
    found = out(folder, "rev-parse", "--path-format=absolute", "--git-common-dir", check=False)
    common = os.path.normpath(found) if found else ""
    return os.path.dirname(common) if os.path.basename(common) == ".git" else None


def local_ini(folder):
    """tools/local.ini of this working copy, else the one of the main copy (git does not copy an ignored file), or None."""
    for place in (folder, main_copy(folder)):
        path = os.path.join(place, "tools", "local.ini") if place else ""
        if os.path.isfile(path):
            return path
    return None


def local_value(folder, section, key):
    """A value of tools/local.ini, or "". The file may begin with a BOM, and a % is only a %."""
    path = local_ini(folder)
    if not path:
        return ""
    config = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        config.read(path, encoding="utf-8-sig")
    except (configparser.Error, UnicodeDecodeError):
        raise ToolError("tools/local.ini cannot be read: it is not a UTF-8 file of [sections] and key = value lines") from None
    return config.get(section, key, fallback="").strip()


def repository(folder):
    """"owner/name" on GitHub: GITHUB_REPOSITORY, else from the address of origin."""
    named = os.environ.get("GITHUB_REPOSITORY")
    if named:
        return named
    url = out(folder, "remote", "get-url", "origin", check=False)
    found = re.search(r"github\.com[:/]([\w.-]+)/([\w.-]+?)(?:\.git)?/?$", url)
    if not found:
        raise ToolError("the repository on GitHub is not known: origin is not an address of github.com (or set GITHUB_REPOSITORY)")
    return f"{found.group(1)}/{found.group(2)}"
