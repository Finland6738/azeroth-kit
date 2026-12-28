"""The check of an addon, offline. What differs from one addon to another is in its kit.toml.

  files      what each .toc and the XML files it includes load is there, with the same capital letters, and no .lua, .xml or
             .toc of the shipped folders is forgotten (Bindings.xml is loaded by the game by itself). Nothing is loaded twice:
             the client says "Duplicate File Load Detected" to the player;
  families   the .toc names, for each family of the components of the kit it uses, those that family needs, before it
             (the line `needs:` of its list), and all of them after Kit.xml;
  globals    no global is written, but a name that begins with the prefix of the addon and the saved variables of the .toc.
             A file that does not compile with Lua 5.1 is said here;
  colours    no colour is written as a value (a hex text, |c, numbers given to the game): the looks are in the kit. White and
             what cannot be seen are not colours;
  texts      no text the player reads is written in the code, but the name of the addon: it is in the language files;
  languages  every language of kit.toml has its file, with the keys of English and, in each text, the same placeholders
             (%s, %d…) in the same order; numbered ones (%1$s) may change place;
  links      the only link is the one of Ko-fi.

What is fetched by .pkgmeta (the libraries, the kit) and what its `ignore:` list keeps out is not read, except to see that
what is loaded is there.

In kit.toml, `[skip] <check> = "why"` leaves a check out, and `[allow.<check>]` holds the exceptions, each with its reason:
a file or a folder ending in / (files, globals, colours, texts, links), a global (globals), a language that may lack keys
(languages), a link (links). The language files are in `locales`, else in the folders Locales or Locale of each shipped folder.

Usage: python tools/kit.py check-addon [--root <folder>]

It starts from tools/check_addon.py of Azeroth Accord and Azeroth Threatwarden, and the texts from tools/check_locale.py of
Finland Dragon Credit Points; same owner, GPL-3.0.
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_package  # noqa: E402  (how the packager reads the ignore list)
import kit  # noqa: E402
import lua_source as source  # noqa: E402
import repo  # noqa: E402

CHECKS = ("files", "families", "globals", "colours", "texts", "languages", "links")
ALLOWED = tuple(name for name in CHECKS if name != "families") + ("package",)     # a family that is missing has no exception
LANGUAGE_FILE = re.compile(r"^[a-z]{2}[A-Z]{2}\.lua$")

# The calls that show a text to the player, and the arguments (from 0) that are the text; None for all of them.
SINKS = {"SetText": (0,), "SetFormattedText": (0,), "SetTitle": (0,), "SetStatusText": (0,), "SetLabel": (0,),
         "SetTooltipText": (0,), "AddLine": (0,), "AddDoubleLine": (0, 1), "AddMessage": (0,), "SendChatMessage": (0,),
         "Print": None, "Printf": (0,), "print": None}
FIELDS = {"text", "title", "label", "tooltip", "desc", "description", "header", "message", "msg"}
# What these calls take is not for the player: a message for who develops, the names of templates.
NOT_SHOWN = {"error", "assert", "CreateFrame"}
KEYWORDS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not",
            "or", "repeat", "return", "then", "true", "until", "while"}
MARKUP = re.compile(r"\|c[0-9A-Fa-f]{8}|\|cn\w+:|\|[rn]|\|[TA][^|]*\|[ta]|\|H[^|]*\|h|%[-+ #0-9.]*[a-zA-Z%]")
WORD = re.compile(r"[^\W\d_]{2,}")
# What string.format reads. %% is a sign of percent; 1$ names the argument, so those may change place in a translation. The
# flag of a space is not read: "100% sure" is a text, not a placeholder.
PLACEHOLDER = re.compile(r"%(?:%|(?:(\d+)\$)?([-+#0]*\d*(?:\.\d+)?[cdiouxXeEfgGqsaA]))")


def readable(value):
    """The words of a text, without the codes of the game and the placeholders."""
    return WORD.findall(MARKUP.sub(" ", value))


def texts(tok):
    """[(line, text)] of the texts that the player would read."""
    out, stack = [], []     # stack: [bracket, the function called or None, the number of the argument]
    for i, token in enumerate(tok):
        before = source.at(tok, i - 1)
        called = before.value if before and before.kind == "name" and before.value not in KEYWORDS else None
        if token.kind == "op":
            if token.value in source.OPEN:
                stack.append([token.value, called if token.value != "[" else None, 0])
            elif token.value in source.OPEN.values():
                if stack:
                    stack.pop()
            elif token.value == "," and stack:
                stack[-1][2] += 1
            continue
        if token.kind != "string" or not readable(token.value):
            continue
        if (stack and stack[-1][0] == "[") or any(f[1] in NOT_SHOWN for f in stack) or called in NOT_SHOWN:
            continue
        call = stack[-1] if stack and stack[-1][0] == "(" else None
        sink = call[1] if call else called      # f "text" is a call too
        shown = sink in SINKS and (SINKS[sink] is None or (call[2] if call else 0) in SINKS[sink])
        field = source.is_op(before, "=") and i >= 2 and tok[i - 2].kind == "name" and tok[i - 2].value in FIELDS
        sentence = len(readable(token.value)) >= 2 and " " in token.value.strip() and re.search(r"[a-zà-ÿ]", token.value)
        if shown or field or sentence:
            out.append((token.line, token.value))
    return out


def text_at(tok, i):
    """The text of the value that begins at `i`: a string, or strings joined with `..`. None when it is something else."""
    parts = []
    while i < len(tok) and tok[i].kind == "string":
        parts.append(tok[i].value)
        if not source.is_op(source.at(tok, i + 1), ".."):
            return "".join(parts)
        i += 2
    return None


def locale_keys(tok):
    """[(key, line, text or None)] of a language file: L["KEY"] = …, L.KEY = …, and KEY = "text" in a table. A value
    `true` is a text that is its own key."""
    out, braces = [], 0
    value = source.at

    def text(key, i):
        found = value(tok, i)
        return key if found and found.kind == "name" and found.value == "true" else text_at(tok, i)

    for i, token in enumerate(tok):
        if source.is_op(token, "{"):
            braces += 1
        elif source.is_op(token, "}"):
            braces -= 1
        if token.kind == "name" and token.value == "L":
            if source.is_op(value(tok, i + 1), "[") and value(tok, i + 2) and tok[i + 2].kind == "string" \
                    and source.is_op(value(tok, i + 3), "]") and source.is_op(value(tok, i + 4), "="):
                out.append((tok[i + 2].value, token.line, text(tok[i + 2].value, i + 5)))
            elif source.is_op(value(tok, i + 1), ".") and value(tok, i + 2) and source.is_op(value(tok, i + 3), "="):
                out.append((tok[i + 2].value, token.line, text(tok[i + 2].value, i + 4)))
        elif braces and i and (source.is_op(tok[i - 1], "{") or source.is_op(tok[i - 1], ",") or source.is_op(tok[i - 1], ";")):
            if token.kind == "name" and source.is_op(value(tok, i + 1), "=") and value(tok, i + 2) and tok[i + 2].kind == "string":
                out.append((token.value, token.line, text(token.value, i + 2)))
            elif source.is_op(token, "[") and value(tok, i + 1) and tok[i + 1].kind == "string" \
                    and source.is_op(value(tok, i + 2), "]") and source.is_op(value(tok, i + 3), "=") \
                    and value(tok, i + 4) and tok[i + 4].kind == "string":
                out.append((tok[i + 1].value, token.line, text(tok[i + 1].value, i + 4)))
    return out


def placeholders(text):
    """What a text asks of string.format, in the order of the arguments: [(number of the argument, how it is written)].
    None when it mixes numbered placeholders with others, which string.format refuses."""
    found = [(number, how) for number, how in PLACEHOLDER.findall(text) if how]
    numbered = sum(bool(number) for number, _ in found)
    if not numbered:
        return list(enumerate((how for _, how in found), 1))
    if numbered != len(found):
        return None
    return sorted({(int(number), how) for number, how in found})


def placeholders_differ(base, text):
    wanted = placeholders(base)
    if wanted is None or placeholders(text) != wanted:
        return True
    # In a text that goes through string.format a lone % (a placeholder half typed) breaks it.
    return bool(wanted) and PLACEHOLDER.sub("", text).count("%") > PLACEHOLDER.sub("", base).count("%")


def shown(text):
    """The placeholders of a text, for a message."""
    return " ".join(m[0] for m in PLACEHOLDER.finditer(text) if m[2]) or "none"


def covers(table, path=None, name=None):
    """Whether an exception of [allow.<check>] is for this name, or for this file or a folder of it."""
    if name is not None and name in table:
        return True
    return path is not None and any(key == path or key.endswith("/") and path.startswith(key) for key in table)


class Addon:
    """An addon as the check reads it."""

    def __init__(self, root):
        self.root = root
        self.settings = kit.read_settings(root)
        self.folders = [f.rstrip("/") for f in self.settings.folders]
        pkgmeta = os.path.join(root, ".pkgmeta")
        self.externals = [e.target for e in kit.read_externals(root)] if os.path.isfile(pkgmeta) else []
        self.ignored = check_package.ignored_by(root)
        self.files = {path for folder in self.folders for path in source.walk(root, folder)}
        self.read = source.reader(root)
        # What is written by the addon and shipped: not the fetched folders, not what .pkgmeta keeps out.
        self.own = sorted(p for p in self.files
                          if not any(p.startswith(e + "/") for e in self.externals) and not self.ignored(p))

    def of(self, *suffixes):
        return [p for p in self.own if p.lower().endswith(suffixes)]

    def bytes(self, path):
        with open(os.path.join(self.root, *path.split("/")), "rb") as f:
            return f.read()

    def allow(self, check):
        return self.settings.allow.get(check, {})


def check_files(addon, problems):
    allow, loaded = addon.allow("files"), set()
    for toc in addon.settings.toc:
        found, wrong, twice = source.load(toc, addon.files, addon.read)
        loaded.update(found)
        for where, written, why in wrong + twice:
            if not covers(allow, where, written):
                problems.append(f"{where}: loads {written}: {why}")
    for path in addon.of(".lua", ".xml"):
        folder, _, name = path.rpartition("/")
        if path not in loaded and not (name == "Bindings.xml" and folder in addon.folders) and not covers(allow, path):
            problems.append(f"{path}: no .toc loads it")
    for path in addon.of(".toc"):
        if path not in addon.settings.toc and not covers(allow, path):
            problems.append(f"{path}: not in `toc` of kit.toml")


FAMILY = re.compile(r"(?:(?P<kit>.+)/)?UI/[^/]+/[^/]+\.xml")


def check_families(addon, problems):
    for toc in addon.settings.toc:
        place = {path: i for i, path in enumerate(source.load(toc, addon.files, addon.read)[0])}
        kits = {}      # the Kit.xml of a copy of the kit -> the lists of its families that are loaded
        for path in place:
            found = FAMILY.fullmatch(path)
            kit_xml = f"{found['kit']}/Kit.xml" if found and found["kit"] else "Kit.xml"
            if found and kit_xml in addon.files:
                kits.setdefault(kit_xml, []).append(path)

        def said(path, base=toc.rpartition("/")[0]):
            """A path as a line of the .toc has it."""
            return path.removeprefix(base + "/").replace("/", "\\")

        def needs(path):
            return source.needs(path, addon.read(path)) if path in addon.files else []

        for kit_xml, lists in kits.items():
            if kit_xml not in place:
                problems.append(f"{toc}: lacks {said(kit_xml)}, before the families of the kit")
            wanted = source.in_order(lists, needs)
            for path in lists:
                if place.get(kit_xml, -1) > place[path]:
                    problems.append(f"{toc}: {said(path)} comes before {said(kit_xml)}")
                problems += [f"{toc}: {said(path)} comes before {said(one)}, which it needs" for one in needs(path)
                             if place.get(one, -1) > place[path]]
            for path in wanted:        # in the order in which the lines are to be written
                if path not in place:
                    who = ", ".join(said(one) for one in wanted if path in needs(one))
                    problems.append(f"{toc}: lacks {said(path)}, before {who}, which needs it")


def saved_variables(addon):
    out = set()
    for toc in addon.settings.toc:
        fields = source.read_toc(addon.read(toc))[0]
        for field in ("SavedVariables", "SavedVariablesPerCharacter"):
            out.update(name.strip() for name in fields.get(field, "").split(",") if name.strip())
    return out


def check_globals(addon, problems):
    allow, prefix, saved = addon.allow("globals"), addon.settings.prefix, saved_variables(addon)
    for path in addon.of(".lua"):
        data = addon.bytes(path)
        try:
            written = source.compiled_globals(data, path)[1]
        except source.DoesNotCompile as e:
            problems.append(f"{path}: does not compile with Lua 5.1: {e}")
            continue
        written = [(name, name, line) for name, line in written]
        written += source.written_through_g(source.tokens(addon.read(path)))
        for name, begins, line in written:
            if begins.startswith(prefix) or name in saved or covers(allow, path, name):
                continue
            what = f"the global {name}" if name is not None else "a global with a computed name"
            problems.append(f"{path}:{line}: writes {what}")


def check_colours(addon, problems):
    allow = addon.allow("colours")
    for path in addon.of(".lua", ".xml"):
        if covers(allow, path):
            continue
        if path.lower().endswith(".lua"):
            found = source.colours(source.tokens(addon.read(path)))
        else:
            body = re.sub(r"<!--.*?-->", lambda m: "\n" * m[0].count("\n"), addon.read(path), flags=re.S)
            found = [(n, "a colour written in the XML") for n, line in enumerate(body.splitlines(), 1)
                     if re.search(r"<\w*Color\b[^>]*\b(?:r|color)\s*=", line)]
        problems += [f"{path}:{line}: {what}" for line, what in found]


def locale_folders(addon):
    if addon.settings.locales:
        return [f.rstrip("/") for f in addon.settings.locales]
    return [f"{folder}/{name}" for folder in addon.folders for name in ("Locales", "Locale")
            if any(p.startswith(f"{folder}/{name}/") for p in addon.own)]


def titles(addon):
    """The names of the addon as its .toc files give them: a name is not a text to translate."""
    return {re.sub(r"\|c[0-9A-Fa-f]{8}|\|r", "", source.read_toc(addon.read(toc))[0].get("Title", "")).strip()
            for toc in addon.settings.toc} | {addon.settings.name}


def check_texts(addon, problems):
    allow, places, names = addon.allow("texts"), tuple(f + "/" for f in locale_folders(addon)), titles(addon)
    for path in addon.of(".lua", ".xml"):
        if covers(allow, path) or (places and path.startswith(places)):
            continue
        if path.lower().endswith(".lua"):
            found = texts(source.tokens(addon.read(path)))
        else:
            body = re.sub(r"<!--.*?-->", lambda m: "\n" * m[0].count("\n"), addon.read(path), flags=re.S)
            found = [(n, m[1]) for n, line in enumerate(body.splitlines(), 1)
                     for m in re.finditer(r"\btext\s*=\s*\"([^\"]*[a-z][^\"]*)\"", line)]
        problems += [f"{path}:{line}: a text written in the code: {value[:40]!r}" for line, value in found
                     if value not in names]


def check_languages(addon, problems):
    allow = addon.allow("languages")
    wanted = addon.settings.languages
    base = "enUS" if "enUS" in wanted else wanted[0]
    folders = locale_folders(addon)
    if not folders:
        problems.append("kit.toml: no language files (a folder Locales or Locale, or `locales`); "
                        "`[skip] languages` for an addon without texts")
    for folder in folders:
        here = {p.rpartition("/")[2] for p in addon.own if p.rpartition("/")[0] == folder}
        for name in sorted(here):
            if LANGUAGE_FILE.match(name) and name[:-4] not in wanted:
                problems.append(f"{folder}/{name}: {name[:-4]} is not in `languages` of kit.toml")
        keys, values = {}, {}
        for code in wanted:
            path = f"{folder}/{code}.lua"
            if f"{code}.lua" not in here:
                problems.append(f"{path}: the file of the language is not there")
                continue
            found = locale_keys(source.tokens(addon.read(path)))
            keys[code], values[code] = set(), {}
            for key, line, text in found:
                if key in keys[code]:
                    problems.append(f"{path}:{line}: the key {key} is there twice")
                keys[code].add(key)
                if text is not None:
                    values[code][key] = (text, line)
            if not found:
                problems.append(f"{path}: no key found")
        if not keys.get(base):
            continue
        for code, have in keys.items():
            if code == base or not have:
                continue
            path = f"{folder}/{code}.lua"
            if code not in allow:
                problems += [f"{path}: lacks the key {key}" for key in sorted(keys[base] - have)]
            problems += [f"{path}: the key {key} is not in {base}" for key in sorted(have - keys[base])]
            for key, (text, line) in values[code].items():
                english = values[base].get(key)
                if english and placeholders_differ(english[0], text):
                    problems.append(f"{path}:{line}: {key} has the placeholders {shown(text)}, {base} has "
                                    f"{shown(english[0])}")


def check_links(addon, problems):
    allow = addon.allow("links")
    for path in addon.of(".lua", ".xml", ".toc"):
        problems += [f"{path}:{line}: the link {link} (only Ko-fi)" for line, link in source.links(path, addon.read(path))
                     if not covers(allow, path, link)]


def run(root):
    """The problems of the addon under `root`, and {check: why} of those left out."""
    addon = Addon(root)
    settings = addon.settings
    problems = [f"kit.toml: [skip] {name}: there is no check of this name ({', '.join(CHECKS)})"
                for name in settings.skip if name not in CHECKS]
    problems += [f"kit.toml: [allow.{name}]: there is no check of this name ({', '.join(ALLOWED)})"
                 for name in settings.allow if name not in ALLOWED]
    for name in CHECKS:
        if name not in settings.skip:
            globals()["check_" + name](addon, problems)
    return problems, {k: v for k, v in settings.skip.items() if k in CHECKS}


def main(argv):
    parser = argparse.ArgumentParser(prog="check_addon", description="The check of an addon.")
    parser.add_argument("--root", help="the repository of the addon")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        problems, skipped = run(repo.root(options.root))
    except (repo.ToolError, kit.KitError, OSError) as e:
        print(f"check_addon: {e}", file=sys.stderr)
        return 1
    for problem in problems:
        print(problem)
    for name, why in skipped.items():
        print(f"not checked: {name} ({why})")
    print(f"Addon check: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
