"""The structure of the code of the kit (docs/adr/0006-how-the-code-is-built.md), offline: what a machine can see.

  loaded    every file of UI/ is loaded by Kit.xml or, in a folder of UI/, by the list of that family, UI/<Family>/<Family>.xml,
            under one of the comments that name its layer;
  families  a component uses (`Kit.Widgets.Name`) only what is in its family and in those its list includes;
  layers    a file uses (`Kit.Name`) only what its layer or one under it defines, it calls the table `Kit`, and it writes
            nothing else in the namespace of the addon;
  client    only the ground calls the client and reads _G: the others have Lua, and making a frame, a font, a colour, the time
            and UIParent;
  globals   no global is written;
  colours   no colour is written as a value outside the data;
  links     the only link is the one of Ko-fi;
  length    a file over 500 lines says why in its first lines, with "Over 500 lines: ...".

Usage: python tools/kit.py check-structure [--root <folder of the kit>]
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lua_source as source  # noqa: E402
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


def families(root):
    """The lists of the families, UI/<Family>/<Family>.xml, in order."""
    return [path for path in source.walk(root, "UI") if re.fullmatch(r"UI/([^/]+)/\1\.xml", path)]


def load_list(root, problems):
    """({path: layer} of what Kit.xml and the lists of the families load, in their order; {list of a family: what it loads, with the lists
    it includes}). The layer of a file is the last comment above it that is a layer."""
    out, seen, unnamed, read = {}, set(), set(), source.reader(root)
    needs = {}

    def visit(path, layer):
        seen.add(path)
        needs[path] = set()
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
            elif found.lower().endswith(".xml"):
                if found not in seen:
                    visit(found, layer)
                needs[path] |= {found} | needs[found]
            elif layer is None:
                unnamed.add(found)
                problems.append(f"{path}: {found} is under no comment that names its layer ({', '.join(LAYERS)})")
            else:
                out[found] = layer
                needs[path].add(found)

    visit("Kit.xml", None)
    lists = families(root)
    for path in lists:
        if path in seen and path in needs["Kit.xml"]:
            problems.append(f"Kit.xml: loads {path}: a family is included by the addon that uses it")
        elif path not in seen:
            visit(path, None)
    for path in source.walk(root, "UI"):
        if path.lower().endswith((".lua", ".xml")) and path not in out and path not in seen and path not in unnamed:
            problems.append(f"{path}: Kit.xml does not load it, and no list of a family does")
    return out, {path: needs[path] for path in lists}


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


def check_families(needs, texts, problems):
    """A component is in the folder of its family and in a file of its name, and uses only what its list loads."""
    where = {}
    texts = {path: re.sub(r"--[^\n]*", "", text) for path, text in texts.items()}
    for path, text in texts.items():
        for found in REGISTERS.finditer(text):
            fields = dict(FIELD.findall(found[1]))
            name, family = fields.get("name"), fields.get("family")
            where[name] = path
            if path != f"UI/{family}/{name}.lua":
                problems.append(f"{path}: the component {name} of the family {family} is in UI/{family}/{name}.lua")
    for path, text in texts.items():
        parts = path.split("/")
        if len(parts) != 3:
            continue
        family = f"UI/{parts[1]}/{parts[1]}.xml"
        for number, line in enumerate(text.splitlines(), 1):
            for name in COMPONENT.findall(line):
                if name not in where:
                    problems.append(f"{path}:{number}: there is no component {name}")
                elif where[name] not in needs.get(family, ()):
                    problems.append(f"{path}:{number}: uses {name}, and {family} does not include the list of its family")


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
    layers, needs = load_list(root, problems)
    files, defines, texts = {}, {}, {}
    for path, layer in layers.items():
        with open(os.path.join(root, *path.split("/")), "rb") as f:
            files[path] = f.read()
        texts[path] = files[path].decode("utf-8-sig", errors="replace")
        check_file(path, layer, files[path], problems)
    check_families(needs, texts, problems)
    for path, layer in layers.items():
        defined, used, refused = names_used(source.tokens(files[path].decode("utf-8-sig", errors="replace")))
        files[path] = (used, refused)
        for name, _ in defined:
            defines[name] = min(layer, defines.get(name, layer))
    for path, layer in layers.items():
        used, refused = files[path]
        problems += [f"{path}:{line}: {what}" for what, line in refused]
        for name, line in used:
            if name not in defines:
                problems.append(f"{path}:{line}: Kit.{name} is defined by no file of UI/")
            elif defines[name] > layer:
                problems.append(f"{path}:{line}: a file of the layer {LAYERS[layer]} uses Kit.{name}, of the layer "
                                f"{LAYERS[defines[name]]} above it")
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
