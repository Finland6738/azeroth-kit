"""The rules of the workflows of the kit (.github/workflows), read from the files: no network and no package.
Usage: python -X utf8 Tests/test_workflows.py
"""
import os
import re
import unittest

import repos

FOLDER = os.path.join(repos.KIT, ".github", "workflows")
EXAMPLE = os.path.join(repos.KIT, "Tests", "example_addon", ".github", "workflows")
REUSABLE = ("docs.yml", "release.yml", "wiki.yml")
# The actions the workflows may use, each with the commit and the version it is pinned to.
ACTIONS = {
    "actions/checkout": ("11bd71901bbe5b1630ceea73d27597364c9af683", "v4.2.2"),
    "actions/setup-python": ("a26af69be951a213d495a4c3e4e4022e16d87065", "v5.6.0"),
    "actions/upload-artifact": ("ea165f8d65b6e75b540449e92b4886f43607fa02", "v4.6.2"),
    "actions/download-artifact": ("d3f86a106a0bac45b974a628896c90dbdf5c8093", "v4.3.0"),
    "BigWigsMods/packager": ("01e8631a69c69d7654c788d152630d5fed9e3812", "v2.7.0"),
}
# What a `run:` may hold between ${{ }}: nothing. A value reaches the shell through `env`.
SECRETS = {"CF_API_KEY"}


def read(folder, name):
    with open(os.path.join(folder, name), encoding="utf-8") as f:
        return f.read()


def indent(line):
    return len(line) - len(line.lstrip(" "))


def block(lines, start):
    """The lines under `lines[start]` that are indented more than it."""
    out = []
    for line in lines[start + 1:]:
        if line.strip() and indent(line) <= indent(lines[start]):
            break
        out.append(line)
    return out


def under(lines, key, depth):
    """The block of the key written at the indentation `depth`, or None; the value on its own line is returned apart."""
    for n, line in enumerate(lines):
        if indent(line) == depth and re.match(rf"{key}:(\s|$)", line.strip()):
            return line.strip()[len(key) + 1:].strip(), block(lines, n)
    return None


def jobs(text):
    """{name: lines} of the jobs of a workflow."""
    lines = [line for line in text.splitlines() if not line.lstrip().startswith("#")]
    inside = under(lines, "jobs", 0)[1]
    return {line.strip()[:-1]: block(inside, n) for n, line in enumerate(inside) if indent(line) == 2 and line.strip()}


def entries(lines):
    return [line.split("#")[0].strip() for line in lines if line.split("#")[0].strip()]


def scripts(text):
    """The text of every `run:`."""
    lines, out = text.splitlines(), []
    for n, line in enumerate(lines):
        found = re.match(r"^(\s*)(- )?run:\s*(.*)$", line)
        if found:
            column = len(found.group(1)) + len(found.group(2) or "")
            body = [found.group(3)]
            for after in lines[n + 1:]:
                if after.strip() and indent(after) <= column:
                    break
                body.append(after)
            out.append("\n".join(body))
    return out


class Rules(unittest.TestCase):
    def setUp(self):
        self.all = {name: read(FOLDER, name) for name in sorted(os.listdir(FOLDER)) if name.endswith((".yml", ".yaml"))}

    def test_the_three_are_reusable(self):
        for name in REUSABLE:
            self.assertRegex(self.all[name], r"(?m)^on:\n  workflow_call:$", name)

    def test_actions_are_pinned_to_a_commit_with_its_version(self):
        for name, text in self.all.items():
            for line in text.splitlines():
                found = re.match(r"^\s*(?:- )?uses:\s*(\S+)(.*)$", line)
                if not found or found.group(1).startswith("./"):
                    continue
                action, _, commit = found.group(1).partition("@")
                self.assertIn(action, ACTIONS, name)
                self.assertEqual((commit, found.group(2).strip()), (ACTIONS[action][0], "# " + ACTIONS[action][1]),
                                 f"{name}: {line}")

    def test_no_permission_at_the_top_and_each_job_says_its_own(self):
        for name, text in self.all.items():
            self.assertRegex(text, r"(?m)^permissions: \{\}$", name)
            for job, lines in jobs(text).items():
                self.assertIsNotNone(under(lines, "permissions", 4), f"{name}: {job}")

    def test_the_only_jobs_that_write_are_those_that_publish(self):
        wanted = {("release.yml", "publish"): ["contents: write"], ("wiki.yml", "publish"): ["contents: write"],
                  ("docs.yml", "rule"): ["contents: read", "pull-requests: read"]}
        for name, text in self.all.items():
            if name == "trial.yml":      # the caller only gives the ceiling of what the called jobs ask
                continue
            for job, lines in jobs(text).items():
                self.assertEqual(entries(under(lines, "permissions", 4)[1]), wanted.get((name, job), ["contents: read"]),
                                 f"{name}: {job}")

    def test_a_publication_is_only_outside_a_trial(self):
        for name in ("release.yml", "wiki.yml"):
            lines = jobs(self.all[name])["publish"]
            value, rest = under(lines, "if", 4)
            condition = " ".join([value] + [line.strip() for line in rest])
            self.assertIn("!inputs.trial", condition, name)
            self.assertIn("inputs.example == ''", condition, name)

    def test_every_job_has_a_timeout_and_a_concurrency_group(self):
        for name, text in self.all.items():
            top = under(text.splitlines(), "concurrency", 0) is not None
            for job, lines in jobs(text).items():
                if under(lines, "uses", 4):          # GitHub takes no timeout on a call; the called jobs have theirs
                    self.assertTrue(top, f"{name}: no concurrency group")
                    continue
                self.assertIsNotNone(under(lines, "timeout-minutes", 4), f"{name}: {job}")
                self.assertTrue(top or under(lines, "concurrency", 4), f"{name}: {job}")

    def test_no_job_runs_the_tests(self):
        forbidden = re.compile(r"(?i)run_tests|kit\.py[\"']?\s+test\b|\bTests/|\bpytest\b|\bunittest\b|\blua(?:5\.1)?\s+\S+\.lua")
        for name, text in self.all.items():
            for script in scripts(text):
                self.assertNotRegex(script, forbidden, name)

    def test_no_expression_in_a_script(self):
        for name, text in self.all.items():
            for script in scripts(text):
                self.assertNotIn("${{", script, name)

    def test_a_checkout_keeps_no_credential(self):
        for name, text in self.all.items():
            lines = text.splitlines()
            for n, line in enumerate(lines):
                if "actions/checkout@" in line:
                    step = []
                    for after in lines[n + 1:]:
                        if re.match(r"^\s*- ", after):
                            break
                        step.append(after.strip())
                    self.assertIn("persist-credentials: false", step, f"{name}:{n + 1}")

    def test_a_secret_is_read_only_where_something_is_published(self):
        for name, text in self.all.items():
            for job, lines in jobs(text).items():
                used = set(re.findall(r"secrets\.(\w+)", "\n".join(lines)))
                self.assertTrue(used <= SECRETS, f"{name}: {job}")
                if used:
                    self.assertEqual((name, job), ("release.yml", "publish"))

    def test_the_trial_asks_no_secret_and_publishes_nothing(self):
        trial = self.all["trial.yml"]
        self.assertNotIn("secrets", trial)
        for name, lines in jobs(trial).items():
            given = entries(under(lines, "with", 4)[1])
            self.assertIn("example: Tests/example_addon", given, name)
            if name != "documents":
                self.assertIn("trial: true", given, name)

    def test_no_name_of_an_addon(self):
        for name in REUSABLE:
            self.assertNotRegex(self.all[name], r"(?i)accord|threatwarden|unspoken|prestige|chronicle|fdcp|finlanddragon", name)


class TheCallsOfTheExample(unittest.TestCase):
    """The callers in Tests/example_addon are the example an addon copies: they ask what the called workflow takes."""

    def test_inputs_secrets_and_permissions(self):
        called = 0
        for name in sorted(os.listdir(EXAMPLE)):
            for job, lines in jobs(read(EXAMPLE, name)).items():
                found = re.fullmatch(r"Finland6738/azeroth-kit/\.github/workflows/(\S+)@v\S+", under(lines, "uses", 4)[0])
                self.assertIsNotNone(found, f"{name}: {job}")
                target = read(FOLDER, found.group(1))
                call = under(under(target.splitlines(), "on", 0)[1], "workflow_call", 2)[1]
                for part, where in (("with", "inputs"), ("secrets", "secrets")):
                    given = under(lines, part, 4)
                    known = under(call, where, 4)
                    names = {line.strip()[:-1] for line in (known[1] if known else []) if indent(line) == 6}
                    for entry in entries(given[1] if given else []):
                        self.assertIn(entry.split(":")[0], names, f"{name}: {part}")
                granted = dict(e.split(": ") for e in entries(under(lines, "permissions", 4)[1]))
                for asked in jobs(target).values():
                    for entry in entries(under(asked, "permissions", 4)[1]):
                        scope, level = entry.split(": ")
                        self.assertIn(granted.get(scope), ("write",) if level == "write" else ("read", "write"),
                                      f"{name}: {scope}: {level}")
                called += 1
        self.assertEqual(called, len(REUSABLE))


if __name__ == "__main__":
    unittest.main()
