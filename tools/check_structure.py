"""The structure of the code of the kit (docs/adr/0006-how-the-code-is-built.md), offline: what a machine can see.

  loaded    every file of UI/ is loaded once in all, by Kit.xml or, in a folder of UI/, by the list of that family,
            UI/<Family>/<Family>.xml, or of a part of it, UI/<Family>/<Part>.xml, under one of the comments that name its layer;
  families  a list names no other list: it says what it needs in one line, `needs:`, which is true. Its files use (`Kit.Widgets.Name`,
            or a `Kit.Name` that a family defines) only what is in it and in what it needs, and it needs nothing they do not use, but
            the parts of its own family;
  layers    a file uses (`Kit.Name`) only what its layer or one under it defines, it calls the table `Kit`, and it writes
            nothing else in the namespace of the addon;
  client    only the ground calls the client and reads _G: the others have Lua, and making a frame, a font, a colour, the time
            and UIParent;
  globals   no global is written;
  colours   no colour is written as a value outside the data;
  links     the only link is the one of Ko-fi;
  length    a file over 500 lines says why in its first lines, with "Over 500 lines: ...";
  version   UI/Version.lua has the number of the newest version of CHANGELOG.md, and the first file of each list of a family has the
            lines of GUARD with that number and the name of the list (ADR 0001, point 16).

Usage: python tools/kit.py check-structure [--root <folder of the kit>]
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lua_source as source  # noqa: E402
import release_notes  # noqa: E402  (the versions of CHANGELOG.md)
import repo  # noqa: E402

LAYERS = ("data", "ground", "services", "base", "components", "compositions")
DATA, GROUND = 0, 1
LONG = 500
WHY_LONG = re.compile(r"--.*\bOver 500 lines: *\S")
ENTRY = re.compile(r"<!--(?P<comment>.*?)-->|<(?:Script|Include)\b[^>]*?\bfile\s*=\s*([\"'])(?P<file>.*?)\2", re.S)
LUA = {"assert", "error", "getmetatable", "ipairs", "math", "next", "pairs", "pcall", "rawequal", "rawget", "rawset", "select",
       "setmetatable", "string", "table", "tonumber", "tostring", "type", "unpack", "xpcall"}
# What ADR 0006, point 2, leaves free: making what is on the screen. The time and the root frame are the same in every version.
FREE = {"CreateFrame", "CreateFont", "CreateColor", "GetTime", "UIParent"}

VERSION_FILE = "UI/Version.lua"
VERSION = re.compile(r'^ns\.Kit\.version = "(\d+\.\d+\.\d+)"', re.M)
NS_LINE = "local _, ns = ...\n"
# What the first file of each list of a family has after NS_LINE. A list may be named by a folder that is not the one of the core, and
# then `ns.Kit` is what that folder put there: the stand-in of these lines says in words what is wrong, here and in every file after.
GUARD = """-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "{version}") then
\tlocal found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
\tlocal function refuse() error("AzerothKit: this family is of {version} and this folder has " .. found
\t\t.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
\tns.Kit = setmetatable({{}}, {{ __index = refuse, __newindex = refuse }})
end
ns.Kit.Family("{name}", ns)
"""


def families(root):
    """The lists of the families, UI/<Family>/<Family>.xml, by name."""
    return [path for path in source.walk(root, "UI") if re.fullmatch(r"UI/([^/]+)/\1\.xml", path)]


def lists(root):
    """The lists of the families and those of their parts, UI/<Family>/<Part>.xml, each after those it needs: the order of a .toc."""
    there = [path for path in source.walk(root, "UI") if re.fullmatch(r"UI/[^/]+/[^/]+\.xml", path)]
    wanted, read = families(root), source.reader(root)
    return source.in_order(wanted + [path for path in there if path not in wanted],
                           lambda path: [one for one in source.needs(path, read(path)) if one in there])


def list_name(path):
    """The name of UI/<Family>/<List>.xml as a line `needs:` says it: Base, Choices/Range."""
    family, name = path[:-len(".xml")].split("/")[-2:]
    return family if name == family else f"{family}/{name}"


def first_files(root):
    """{the first .lua file of each list of a family: the name of the list}."""
    read, out = source.reader(root), {}
    for path in lists(root):
        names = [name for name in source.xml_files(read(path)) if name.lower().endswith(".lua")]
        if names:
            out[source.normal(f"{path.rpartition('/')[0]}/{names[0]}")] = list_name(path)
    return {path: name for path, name in out.items() if os.path.isfile(os.path.join(root, *path.split("/")))}


def version_of(root):
    """The number in UI/Version.lua, or None when the kit has no such file."""
    if not os.path.isfile(os.path.join(root, *VERSION_FILE.split("/"))):
        return None
    found = VERSION.search(source.reader(root)(VERSION_FILE).replace("\r\n", "\n"))
    return found[1] if found else ""


def set_version(root, version):
    """Writes `version` in UI/Version.lua and in the first file of each list: what a release of the kit does."""
    old = version_of(root)
    changes = {VERSION_FILE: [(f'ns.Kit.version = "{old}"', f'ns.Kit.version = "{version}"')]}
    for path, name in first_files(root).items():
        changes[path] = [(GUARD.format(version=old, name=name), GUARD.format(version=version, name=name))]
    for path, pairs in changes.items():
        file = os.path.join(root, *path.split("/"))
        with open(file, "rb") as f:
            data = f.read()
        crlf = b"\r\n" in data
        for before, after in pairs:
            if crlf:
                before, after = before.replace("\n", "\r\n"), after.replace("\n", "\r\n")
            data = data.replace(before.encode("utf-8"), after.encode("utf-8"))
        with open(file, "wb") as f:
            f.write(data)


def check_versions(root, problems):
    version = version_of(root)
    if version is None:
        return
    if not version:
        problems.append(f'{VERSION_FILE}: no line ns.Kit.version = "x.y.z"')
        return
    if os.path.isfile(os.path.join(root, release_notes.CHANGELOG)):
        said = release_notes.sections(source.reader(root)(release_notes.CHANGELOG).replace("\r\n", "\n"))
        newest = next((name.removeprefix("v") for name in said if re.fullmatch(r"v?\d+\.\d+\.\d+", name)), None)
        if newest and newest != version:
            problems.append(f"{VERSION_FILE}: {version}, and the newest version of {release_notes.CHANGELOG} is {newest}: "
                            "`release_notes.py --promote` writes both")
    read = source.reader(root)
    for path, name in first_files(root).items():
        if NS_LINE + GUARD.format(version=version, name=name) not in read(path).replace("\r\n", "\n"):
            problems.append(f"{path}: the first file of the list {name} has not, after `{NS_LINE.strip()}`, the lines of GUARD "
                            f"of tools/check_structure.py for {version}")


def load_list(root, problems):
    """({path: layer} of what Kit.xml and the lists of the families load, in their order; {path: the file that names it}).
    The layer of a file is the last comment above it that is a layer."""
    out, by, unnamed, read = {}, {}, set(), source.reader(root)
    every = lists(root)

    def visit(path, layer):
        folder = path.rpartition("/")[0]
        for entry in ENTRY.finditer(read(path)):
            if entry["comment"] is not None:
                word = entry["comment"].strip()
                layer = LAYERS.index(word) if word in LAYERS else layer
                continue
            written = entry["file"].replace("\\", "/")
            found = source.normal(f"{folder}/{written}" if folder else written)
            if found is None or not os.path.isfile(os.path.join(root, *found.split("/"))):
                problems.append(f"{path}: loads {written}: the file is not there")
            elif found in by:
                problems.append(f"{path}: loads {found}, which {by[found]} loads already: the client would load it twice")
            elif found.lower().endswith(".xml"):
                if path in every:
                    problems.append(f"{path}: loads {found}: a list says what it needs in its line `needs:`, and the addon loads it")
                    continue
                if found in every:
                    problems.append(f"{path}: loads {found}: a family is loaded by the addon that uses it")
                by[found] = path
                visit(found, layer)
            elif layer is None:
                by[found] = path
                unnamed.add(found)
                problems.append(f"{path}: {found} is under no comment that names its layer ({', '.join(LAYERS)})")
            else:
                by[found] = path
                out[found] = layer

    visit("Kit.xml", None)
    for path in every:
        if path not in by:
            visit(path, None)
    for path in source.walk(root, "UI"):
        if path.lower().endswith((".lua", ".xml")) and path not in by and path not in every:
            problems.append(f"{path}: Kit.xml does not load it, and no list of a family does")
    return out, by


def needed(root, problems):
    """{list: (those it says it needs, all of them with those they need, and itself)}."""
    every, read, out = lists(root), source.reader(root), {}
    said = {path: source.needs(path, read(path)) for path in every}
    for path in every:
        problems += [f"{path}: needs {one}: there is no such list" for one in said[path] if one not in said]
        said[path] = [one for one in said[path] if one in said]
    for path in every:
        whole = set(source.in_order([path], said.get))
        if any(path in source.in_order([one], said.get) for one in said[path]):
            problems.append(f"{path}: needs itself, through what it needs: no order would do")
        family = path.split("/")[1]
        if path == f"UI/{family}/{family}.xml":
            problems += [f"{path}: does not need {one}, which is a part of it" for one in every
                         if one.split("/")[1] == family and one not in whole]
        out[path] = (said[path], whole)
    return out


def names_used(tok):
    """([(name of ns.Kit, line)] defined, [(name, line)] used, [(what, line)] refused) of one file."""
    defined, used, refused = [], [], []
    at, is_op = source.at, source.is_op
    for i, token in enumerate(tok):
        if token.kind != "name":
            continue
        before, after = at(tok, i - 1), at(tok, i + 1)
        if token.value == "ns" and not is_op(before, "."):
            name = at(tok, i + 2)
            if is_op(after, ".") and name and name.value != "Kit" and source.assigned(tok, i + 3):
                refused.append((f"writes ns.{name.value}: a file of the kit writes only in ns.Kit", token.line))
        if token.value != "Kit" or (is_op(before, ".") and not (at(tok, i - 2) and tok[i - 2].value == "ns")):
            continue
        if is_op(before, ".") and not is_op(after, ".") and not is_op(after, "["):
            # `x = ns.Kit`: the table under another name, which would hide what is used of it
            if is_op(at(tok, i - 3), "=") and at(tok, i - 4) and tok[i - 4].value != "Kit":
                refused.append((f"gives ns.Kit the name {tok[i - 4].value}: it is called Kit, to see its layers", token.line))
            continue
        if is_op(after, "["):
            refused.append(("reads Kit[...]: the name must be written, to see its layer", token.line))
            continue
        name = at(tok, i + 2)
        if not is_op(after, ".") or name is None or name.kind != "name":
            continue
        start = i - 2 if is_op(before, ".") else i
        previous = at(tok, start - 1)
        is_function = previous is not None and previous.value == "function"
        if is_function and is_op(at(tok, i + 3), "(") or is_op(at(tok, i + 3), "="):
            defined.append((name.value, token.line))
        else:
            used.append((name.value, token.line))
    return defined, used, refused


COMPONENT = re.compile(r"\bWidgets\.(\w+)")
REGISTERS = re.compile(r"\bRegistry\.Add\(\s*\{(.*?)\bvariants\b", re.S)
FIELD = re.compile(r"\b(name|family)\s*=\s*\"([^\"]*)\"")


def check_families(needs, by, texts, shared, problems):
    """A component is in the folder of its family and in a file of its name, and uses only what its list and those it needs load. `shared`:
    [(path, line, name, the files of the families that define it)] of what is used of ns.Kit and only a family defines."""
    where = {}
    texts = {path: re.sub(r"--[^\n]*", "", text) for path, text in texts.items()}
    for path, text in texts.items():
        for found in REGISTERS.finditer(text):
            fields = dict(FIELD.findall(found[1]))
            name, family = fields.get("name"), fields.get("family")
            where[name] = path
            if path != f"UI/{family}/{name}.lua":
                problems.append(f"{path}: the component {name} of the family {family} is in UI/{family}/{name}.lua")
    uses = []       # (path, line, name, the lists that have it)
    for path, text in texts.items():
        if by[path] not in needs:
            continue
        for number, line in enumerate(text.splitlines(), 1):
            for name in COMPONENT.findall(line):
                if name not in where:
                    problems.append(f"{path}:{number}: there is no component {name}")
                else:
                    uses.append((path, number, name, {by[where[name]]}))
    uses += [(path, line, f"Kit.{name}", {by[one] for one in files}) for path, line, name, files in shared if by[path] in needs]
    used = {path: set() for path in needs}
    for path, line, name, has in uses:
        used[by[path]] |= has
        if not has & needs[by[path]][1]:
            problems.append(f"{path}:{line}: uses {name}, and {by[path]} does not need {' or '.join(sorted(has))}")
    for path, (said, _) in needs.items():
        problems += [f"{path}: needs {one}, which its files do not use" for one in said
                     if one not in used[path] and one.split("/")[1] != path.split("/")[1]]


def check_file(path, layer, data, problems):
    text = data.decode("utf-8-sig", errors="replace")
    tok = source.tokens(text)
    try:
        reads, writes = source.compiled_globals(data, path)
    except source.DoesNotCompile as e:
        problems.append(f"{path}: does not compile with Lua 5.1: {e}")
        return
    name = LAYERS[layer]
    if layer != GROUND:
        for read, line in reads:
            if read == "_G":
                problems.append(f"{path}:{line}: reads _G: only the ground does ({name} file)")
            elif read not in LUA and read not in FREE:
                problems.append(f"{path}:{line}: calls the client ({read}): only the ground does ({name} file)")
    written = [(n, line) for n, line in writes] + [(n, line) for n, _, line in source.written_through_g(tok)]
    for what, line in written:
        problems.append(f"{path}:{line}: writes " + (f"the global {what}" if what is not None else "a global with a computed name"))
    if layer != DATA:
        problems += [f"{path}:{line}: {what}: colours are data" for line, what in source.colours(tok)]
    problems += [f"{path}:{line}: the link {link} (only Ko-fi)" for line, link in source.links(path, text)]
    lines = text.splitlines()
    if len(lines) > LONG and not any(WHY_LONG.search(line) for line in lines[:30]):
        problems.append(f"{path}: {len(lines)} lines: divide it, or say at its top why not (\"Over 500 lines: ...\")")


def run(root):
    """The problems of the structure of the kit under `root`."""
    if not os.path.isfile(os.path.join(root, "Kit.xml")):
        raise repo.ToolError(f"no Kit.xml in {root}: this is the check of the kit")
    problems = []
    layers, by = load_list(root, problems)
    needs = needed(root, problems)
    files, defines, definers, texts = {}, {}, {}, {}
    for path, layer in layers.items():
        with open(os.path.join(root, *path.split("/")), "rb") as f:
            files[path] = f.read()
        texts[path] = files[path].decode("utf-8-sig", errors="replace")
        check_file(path, layer, files[path], problems)
    for path, layer in layers.items():
        defined, used, refused = names_used(source.tokens(files[path].decode("utf-8-sig", errors="replace")))
        files[path] = (used, refused)
        for name, _ in defined:
            defines[name] = min(layer, defines.get(name, layer))
            definers.setdefault(name, set()).add(path)
    shared = []
    for path, layer in layers.items():
        used, refused = files[path]
        problems += [f"{path}:{line}: {what}" for what, line in refused]
        for name, line in used:
            if name not in defines:
                problems.append(f"{path}:{line}: Kit.{name} is defined by no file of UI/")
            elif defines[name] > layer:
                problems.append(f"{path}:{line}: a file of the layer {LAYERS[layer]} uses Kit.{name}, of the layer "
                                f"{LAYERS[defines[name]]} above it")
            elif all(by[one] in needs for one in definers[name]):
                shared.append((path, line, name, definers[name]))
    check_families(needs, by, texts, shared, problems)
    check_versions(root, problems)
    for path in ("Kit.xml", *needs):
        xml = source.reader(root)(path)
        problems += [f"{path}:{line}: the link {link} (only Ko-fi)" for line, link in source.links(path, xml)]
    return problems


def main(argv):
    parser = argparse.ArgumentParser(prog="check_structure", description="The structure of the code of the kit.")
    parser.add_argument("--root", help="the folder of the kit (default: the one this file is in)")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    root = os.path.abspath(options.root or os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    try:
        problems = run(root)
    except (repo.ToolError, OSError) as e:
        print(f"check_structure: {e}", file=sys.stderr)
        return 1
    for problem in problems:
        print(problem)
    print(f"Structure check: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
