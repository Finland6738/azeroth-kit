"""What a run of the release workflow does: the tag, whether something is published, and CurseForge. The workflow
(.github/workflows/release.yml of the kit) asks it before it builds anything.

  a push of a tag vX.Y.Z (also -alpha, -beta, -rc with .N)     publishes the release of that tag
  --draft-tag vX.Y.Z                                           a draft release of that name, the tag is not pushed
  anything else                                                builds and checks, publishes nothing

A tag that is not a version is refused, and so is a release or a draft of a commit that is not on the main branch.
CurseForge takes a release only when a .toc of kit.toml has "## X-Curse-Project-ID: <number>", and no release candidate:
the packager would mark it as stable. Whether the secret CF_API_KEY is there is seen by the job that publishes.

Usage: python tools/kit.py release-plan --event <name> --ref <ref> [--draft-tag <tag>] [--main <branch>] [--root <folder>]
In GitHub Actions the answers also go in the outputs of the step: tag, publish (release, draft or none), prerelease,
curseforge.

Adapted from the step "Decide what to publish" of the release workflows of Azeroth Accord, Azeroth Prestige, Azeroth
Threatwarden and Finland Dragon Credit Points, same author, GPL-3.0.
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import repo  # noqa: E402

TAG = re.compile(r"v\d+\.\d+\.\d+(-(alpha|beta|rc)(\.\d+)?)?", re.ASCII)
CURSE_ID = re.compile(r"^## X-Curse-Project-ID:[ \t]*\d+[ \t]*$", re.M | re.ASCII)


def on_main(root, main):
    """Whether the commit that is checked out is on the main branch of origin."""
    ref = f"refs/remotes/origin/{main}"
    if repo.git(root, "rev-parse", "--verify", "-q", ref, check=False).returncode != 0:
        raise repo.ToolError(f"origin/{main} is not known: check out the whole history (fetch-depth: 0)")
    return repo.git(root, "merge-base", "--is-ancestor", "HEAD", ref, check=False).returncode == 0


def curseforge(root, publish, tag):
    """(whether to upload, why not)."""
    if publish != "release":
        return False, "this run does not publish a release"
    if "-rc" in tag:
        return False, "release candidates are not uploaded (the packager would mark them as stable)"
    tocs = kit.read_settings(root).toc
    if not any(CURSE_ID.search(kit.read_text(os.path.join(root, *t.split("/")))[0].replace("\r", "")) for t in tocs):
        return False, "no .toc has a line '## X-Curse-Project-ID: <number>'"
    return True, ""


def plan(root, event, ref, draft_tag="", main="main"):
    """The answers, as {name: text}."""
    tag, publish = "", "none"
    if event == "push" and ref.startswith("refs/tags/"):
        tag, publish = ref.removeprefix("refs/tags/"), "release"
    elif draft_tag:
        tag, publish = draft_tag, "draft"
    if publish != "none":
        if not TAG.fullmatch(tag):
            raise repo.ToolError(f"'{tag}' is not a version tag: vX.Y.Z, and -alpha, -beta or -rc with .N for a pre-release")
        if not on_main(root, main):
            raise repo.ToolError(f"the commit of {tag} is not on {main}: only what is on {main} is released")
    upload, why = curseforge(root, publish, tag)
    return {"tag": tag, "publish": publish, "prerelease": "true" if "-" in tag else "false",
            "curseforge": "true" if upload else "false", "why": why}


def main(argv):
    parser = argparse.ArgumentParser(prog="release_plan", description="What a run of the release does.")
    parser.add_argument("--event", required=True, help="the event of the run (push, workflow_dispatch...)")
    parser.add_argument("--ref", required=True, help="the ref of the run (refs/tags/v1.0.0)")
    parser.add_argument("--draft-tag", default="", help="make a draft release of this name")
    parser.add_argument("--main", default="main", help="the main branch (main)")
    parser.add_argument("--root", help="the repository of the addon")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        found = plan(repo.root(options.root), options.event, options.ref, options.draft_tag, options.main)
    except (repo.ToolError, kit.KitError, OSError) as e:
        print(f"release_plan: {e}", file=sys.stderr)
        return 1
    why = found.pop("why")
    output = os.environ.get("GITHUB_OUTPUT")
    if output:
        with open(output, "a", encoding="utf-8", newline="\n") as f:
            f.writelines(f"{name}={value}\n" for name, value in found.items())
    print(f"tag: {found['tag'] or 'none'}; publishes: {found['publish']}; "
          + (f"CurseForge: skipped, {why}" if why else "CurseForge: when the secret CF_API_KEY is there"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
