"""The package of the example addon made by the real packager (release.sh of BigWigsMods/packager), and the check of a
package held against it. Local copies take the place of GitHub: no network, no tag.

  KIT_PACKAGER=<path of release.sh> python -X utf8 Tests/test_packager.py

Without KIT_PACKAGER it is skipped: nothing downloads the packager. It was tried with v2.7.0, the one the release workflows of
the addons pin. On Windows it runs with the bash that comes with Git.
"""
import os
import shutil
import subprocess
import sys
import unittest

import repos
import check_package
import kit
import lua_source

PACKAGER = os.environ.get("KIT_PACKAGER", "")     # read before repos.Case takes the variables of the tools away
COPY = "ExampleAddon/Libs/AzerothKit"
ALPHABETS = "ExampleAddon/Libs/AzerothKitAlphabets"


def bash():
    if os.name != "nt":
        return shutil.which("bash")
    core = subprocess.run(["git", "--exec-path"], capture_output=True, encoding="utf-8", check=True).stdout.strip()
    return os.path.normpath(os.path.join(core, "..", "..", "..", "bin", "bash.exe"))    # not the one of WSL


@unittest.skipUnless(PACKAGER, "KIT_PACKAGER does not name a release.sh of the packager")
class Package(repos.Case):
    def make(self):
        """The example addon, packaged: (its repository, the files of the kit that git knows or would add)."""
        kit_files = [p for p in self.git(repos.KIT, "ls-files", "-z", "-co", "--exclude-standard").split("\0")
                     if p and os.path.isfile(os.path.join(repos.KIT, p))]
        source = self.path("kit")
        for path in kit_files:
            os.makedirs(os.path.dirname(self.path("kit", path)), exist_ok=True)
            shutil.copyfile(os.path.join(repos.KIT, path), self.path("kit", path))
        self.git(source, "init", "-q", "-b", "v0.1.0")     # a branch with the name of the tag the example takes: no tag
        self.git(source, "config", "user.name", repos.NAME)
        self.git(source, "config", "user.email", repos.EMAIL)
        self.commit(source, {}, "the kit as it is")
        ace = self.repository("ace3", {"Ace3.toc": "LibStub.lua\n", "LibStub.lua": "-- LibStub\n"})
        self.git(ace, "branch", "Release-r1403")

        addon = self.path("addon")
        shutil.copytree(os.path.join(repos.KIT, "Tests", "example_addon"), addon)
        self.write(addon, {"README.md": "# Example\n", "docs/design.md": "# Design\n", "Tests/test_core.lua": "-- test\n",
                           "ExampleAddon/Media/icon.tga": b"\0\0\2"})
        os.makedirs(os.path.join(addon, "tools"))
        shutil.copyfile(os.path.join(repos.TOOLS, "kit.py"), os.path.join(addon, "tools", "kit.py"))
        self.git(addon, "init", "-q", "-b", "main")
        self.git(addon, "config", "user.name", repos.NAME)
        self.git(addon, "config", "user.email", repos.EMAIL)
        self.commit(addon, {}, "start")

        here = self.tmp.replace("\\", "/").lstrip("/")
        redirected = {"https://github.com/Finland6738/azeroth-kit": f"file:///{here}/kit",
                      "https://github.com/WoWUIDev/Ace3": f"file:///{here}/ace3"}
        env = dict(os.environ, GIT_CONFIG_COUNT=str(len(redirected)),
                   http_proxy="http://127.0.0.1:9", https_proxy="http://127.0.0.1:9")    # nothing may leave the computer
        for n, (url, local) in enumerate(redirected.items()):
            env[f"GIT_CONFIG_KEY_{n}"], env[f"GIT_CONFIG_VALUE_{n}"] = f"url.{local}.insteadOf", url
        done = subprocess.run([bash(), os.path.abspath(PACKAGER).replace("\\", "/"), "-d", "-z", "-l"], cwd=addon, env=env,
                              capture_output=True, encoding="utf-8", errors="replace", timeout=600)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

        for name, ref, at in (("Finland6738/azeroth-kit", "v0.1.0", source), ("WoWUIDev/Ace3", "Release-r1403", ace)):
            archive = self.path("archives", name, ref + ".zip")
            os.makedirs(os.path.dirname(archive))
            self.git(at, "archive", "--format=zip", f"--prefix={name.split('/')[1]}-{ref}/", "-o", archive, ref)
        fetch = subprocess.run([sys.executable, "-X", "utf8", "-B", os.path.join(addon, "tools", "kit.py"), "fetch"],
                               env=dict(os.environ, KIT_ARCHIVES=self.path("archives")), capture_output=True,
                               encoding="utf-8", timeout=120)
        self.assertEqual(fetch.returncode, 0, fetch.stdout + fetch.stderr)
        return addon, kit_files

    def test_the_package_of_the_example(self):
        addon, kit_files = self.make()
        release = os.path.join(addon, ".release")
        made = {p.removeprefix(".release/") for p in lua_source.walk(addon, ".release")}

        def under(folder):
            return {p[len(folder) + 1:] for p in made if p.startswith(folder + "/")}

        # Of the kit: its game files and licences, and nothing else.
        def shipped(path):
            game = path.lower().endswith(check_package.GAME) or check_package.licence(path)
            return game and (path in ("Kit.xml", "LICENSE") or path.startswith(("UI/", "Media/")))

        ignored = tuple(f"{folder}/" for folder in ("Media/Alphabets", "Mock", "Gallery", "Tests", "tools", "docs"))
        self.assertEqual(under(COPY), {p for p in kit_files if shipped(p) and not p.startswith(ignored)})
        self.assertEqual(under(ALPHABETS), {p.rpartition("/")[2] for p in kit_files if p.startswith("Media/Alphabets/")})
        self.assertEqual({p for p in made if not p.startswith("ExampleAddon/Libs/")},
                         {f"ExampleAddon/{p}" for p in ("CHANGELOG.md", "ExampleAddon.toc", "KitSettings.lua", "LICENSE",
                                                        "Locales/enUS.lua", "Locales/itIT.lua", "Media/icon.tga")})

        # And the check says the same as the packager, from the sources and on what it made.
        self.assertEqual(kit.read_settings(addon).skip, {})
        problems, files = check_package.check_sources(addon)
        self.assertEqual(problems, [])
        self.assertEqual(set(files), made - {"ExampleAddon/CHANGELOG.md"})
        self.assertEqual(check_package.check_made(addon, release)[0], [])


if __name__ == "__main__":
    unittest.main()
