"""Makes an addon out of an example folder of the kit, to try the workflows (and the packager) without a tag and without a
change anywhere: local copies take the place of GitHub.

In <out> it makes:
  addon/       the example with tools/kit.py, a repository of one commit, which is also its origin/main
  kit/         a copy of the kit as it is now, with a branch of the name of the tag the example takes: no tag is made
  kit.wiki.git the wiki of that copy, with one old page
  libs/        a stand-in for each library of the .pkgmeta
  archives/    the zip of each of them, for KIT_ARCHIVES

and gives the environment in which `kit.py fetch`, git and the packager take those in place of GitHub. In GitHub Actions
it writes it, and ADDON (the folder of the addon), for the steps that follow.

It works only in the kit, and nothing it makes is published.

Usage: python -I -X utf8 tools/trial_addon.py <example folder> <out>
"""
import argparse
import os
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import repo  # noqa: E402

BOT = ("github-actions[bot]", "41898282+github-actions[bot]@users.noreply.github.com")


def repository(folder, branch, files=None):
    """A repository of one commit in `folder`, with `files` ({path: text or bytes}) added to what is there."""
    os.makedirs(folder, exist_ok=True)
    for name, content in (files or {}).items():
        path = os.path.join(folder, *name.split("/"))
        os.makedirs(os.path.dirname(path), exist_ok=True)
        kit.write_bytes(path, content.encode("utf-8") if isinstance(content, str) else content)
    repo.git(folder, "init", "-q", "-b", branch)
    for name, value in (("user.name", BOT[0]), ("user.email", BOT[1]), ("core.autocrlf", "false")):
        repo.git(folder, "config", name, value)
    repo.git(folder, "add", "-A")
    repo.git(folder, "commit", "-q", "-m", "trial")


def copy_of_the_kit(destination):
    listed = repo.git(repo.KIT, "ls-files", "-z", "--cached", "--others", "--exclude-standard").stdout.split("\0")
    for path in listed:
        if path and os.path.isfile(os.path.join(repo.KIT, path)):
            os.makedirs(os.path.dirname(os.path.join(destination, path)), exist_ok=True)
            shutil.copyfile(os.path.join(repo.KIT, path), os.path.join(destination, path))


def url(folder):
    return "file:///" + folder.replace("\\", "/").lstrip("/")


def make(example, out, files=None):
    """(folder of the addon, environment to add) made of the folder `example`; `files` are added to the addon."""
    out = os.path.abspath(out)
    if not os.path.isfile(os.path.join(example, "kit.toml")):
        raise repo.ToolError(f"no example addon at {example}: it has no kit.toml")
    if os.path.isdir(out) and os.listdir(out):
        raise repo.ToolError(f"{out} is not empty")
    addon, archives = os.path.join(out, "addon"), os.path.join(out, "archives")
    shutil.copytree(example, addon)
    os.makedirs(os.path.join(addon, "tools"), exist_ok=True)
    shutil.copyfile(os.path.join(repo.KIT, "tools", "kit.py"), os.path.join(addon, "tools", "kit.py"))
    repository(addon, "main", files)
    repo.git(addon, "update-ref", "refs/remotes/origin/main", "HEAD")

    redirected, made = {}, set()
    for external in kit.read_externals(addon):
        key = (external.owner, external.repo, external.tag)
        if key in made:
            continue
        made.add(key)
        if external.is_kit:
            source = os.path.join(out, "kit")
            if not os.path.isdir(source):
                copy_of_the_kit(source)
                repository(source, external.tag)
                repository(source + ".wiki", "master", {"Home.md": "an older page\n"})
                repo.git(out, "clone", "-q", "--bare", source + ".wiki", source + ".wiki.git")
            elif external.tag not in repo.out(source, "branch", "--format=%(refname:short)").split():
                repo.git(source, "branch", external.tag)
        else:
            source = os.path.join(out, "libs", external.owner, external.repo)
            repository(source, external.tag, {f"{external.repo}.toc": f"{external.repo}.lua\n",
                                              f"{external.repo}.lua": "-- a stand-in for the trial\n"})
        zip_file = os.path.join(archives, external.owner, external.repo, *(external.tag + ".zip").split("/"))
        os.makedirs(os.path.dirname(zip_file), exist_ok=True)
        repo.git(source, "archive", "--format=zip", f"--prefix={external.repo}-{external.tag.replace('/', '-')}/",
                 "-o", zip_file, external.tag)
        redirected[f"https://github.com/{external.owner}/{external.repo}"] = url(source)

    environment = {"KIT_ARCHIVES": archives, "GIT_CONFIG_COUNT": str(len(redirected))}
    for n, (from_url, to_url) in enumerate(redirected.items()):
        environment[f"GIT_CONFIG_KEY_{n}"] = f"url.{to_url}.insteadOf"
        environment[f"GIT_CONFIG_VALUE_{n}"] = from_url
    return addon, environment


def main(argv):
    parser = argparse.ArgumentParser(prog="trial_addon", description="An addon made of an example, to try the workflows.")
    parser.add_argument("example", help="the folder of the example addon")
    parser.add_argument("out", help="an empty folder, or one that is not there")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        addon, environment = make(os.path.abspath(options.example), options.out)
    except (repo.ToolError, kit.KitError, OSError, subprocess.SubprocessError) as e:
        print(f"trial_addon: {e}", file=sys.stderr)
        return 1
    lines = [f"ADDON={addon}", *(f"{name}={value}" for name, value in environment.items())]
    github = os.environ.get("GITHUB_ENV")
    if github:
        with open(github, "a", encoding="utf-8", newline="\n") as f:
            f.writelines(line + "\n" for line in lines)
    for line in lines:
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
