"""Small git repositories in temporary folders, for the tests of the tools. No test reaches the network, GitHub, the
configuration of git of the computer, its tools/local.ini or its game folder.

A test of a tool is a subclass of Case."""
import contextlib
import io
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(KIT, "tools")
sys.path.insert(0, TOOLS)
sys.dont_write_bytecode = True

NAME = "Finland6738"
EMAIL = "200480737+Finland6738@users.noreply.github.com"
SETTINGS = """name = "Example Addon"
prefix = "ExampleAddon"
folders = ["ExampleAddon"]
toc = ["ExampleAddon/ExampleAddon.toc"]
languages = ["enUS"]
"""
ADDON = {"kit.toml": SETTINGS, "ExampleAddon/ExampleAddon.toc": "## Version: @project-version@\nCore.lua\n",
         "ExampleAddon/Core.lua": "-- core\n"}


def environment(folder):
    """The environment of the tests: no variable of the tools or of git from outside, no configuration of the computer."""
    kept = {k: v for k, v in os.environ.items()
            if not k.startswith(("GIT_", "KIT_", "GITHUB_", "GH_")) and k != "WIKI_TOKEN"}
    empty = os.path.join(folder, "gitconfig")
    open(empty, "a").close()
    kept.update(GIT_CONFIG_GLOBAL=empty, GIT_CONFIG_NOSYSTEM="1", GIT_TERMINAL_PROMPT="0")
    return kept


class Case(unittest.TestCase):
    """A temporary folder for each test, and the helpers to make repositories in it."""

    def setUp(self):
        temporary = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)   # git makes read-only files
        self.addCleanup(temporary.cleanup)
        self.tmp = os.path.realpath(temporary.name)
        patch = mock.patch.dict(os.environ, environment(self.tmp), clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def path(self, *parts):
        return os.path.join(self.tmp, *"/".join(parts).split("/"))

    def write(self, folder, files):
        for name, text in files.items():
            path = os.path.join(folder, *name.split("/"))
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(text.encode("utf-8") if isinstance(text, str) else text)

    def read(self, *parts):
        with open(self.path(*parts), encoding="utf-8") as f:
            return f.read()

    def git(self, folder, *args):
        done = subprocess.run(["git", *args], cwd=folder, capture_output=True, encoding="utf-8")
        self.assertEqual(done.returncode, 0, f"git {args}: {done.stderr}")
        return done.stdout.strip()

    def commit(self, folder, files, message="a change"):
        self.write(folder, files)
        self.git(folder, "add", "-A")
        self.git(folder, "commit", "-m", message)
        return self.git(folder, "rev-parse", "HEAD")

    def repository(self, name, files, bare_origin=False):
        """A repository on main with one commit, the noreply identity and, if asked, a bare repository as origin."""
        folder = self.path(name)
        os.makedirs(folder)
        self.git(folder, "init", "-b", "main")
        self.git(folder, "config", "user.name", NAME)
        self.git(folder, "config", "user.email", EMAIL)
        self.commit(folder, files, "start")
        if bare_origin:
            origin = self.path(name + ".git")
            self.git(self.tmp, "init", "--bare", "-b", "main", origin)
            self.git(folder, "remote", "add", "origin", origin)
            self.git(folder, "push", "origin", "main")
        return folder

    def run_main(self, module, *arguments):
        """(exit code, everything printed) of module.main(arguments), in this process."""
        buffer = io.StringIO()
        buffer.reconfigure = lambda **_: None
        with contextlib.redirect_stdout(buffer), contextlib.redirect_stderr(buffer):
            try:
                code = module.main(list(arguments))
            except SystemExit as e:
                code = e.code
        return code, buffer.getvalue()
