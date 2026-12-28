"""The list of the components in docs/components.md, made from what they say of themselves: name, family, variants, sizes, states and
options. The tables of the names above it are written by hand, and are compared with the components here; an option that waits for a later
step is in the table "Not there yet".

Usage: python -X utf8 tools/components_page.py [--check] [--root <folder of the kit>]
  --check   writes nothing: exit code 1 when the page is not the one it would write, or a name does not agree
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_structure  # noqa: E402
import lua_source as source  # noqa: E402
import repo  # noqa: E402

PAGE = "docs/components.md"
BEGIN, END = "<!-- begin: tools/components_page.py -->\n", "<!-- end -->"
# The files load in a plain Lua 5.1: loading a component asks nothing of the game (Tests/test_ui_files.py).
LOAD = b"""
local given = { name = "Example Addon", prefix = "ExampleAddon", path = "Kit\\\\" }
for _, name in ipairs({ "get", "set", "watch", "text" }) do given[name] = function() end end
local ns = { KitSettings = given }
return function(text, name) assert(loadstring(text, "@" .. name))("ExampleAddon", ns) end, ns
"""


def loaded(root):
    """What the registry knows, once the kit and every family of `root` are loaded: [component], in the order they register."""
    from lupa import lua51
    lua = lua51.LuaRuntime(encoding=None, unpack_returned_tuples=True)
    load, ns = lua.execute(LOAD)
    read, done = source.reader(root), set()

    def visit(path):
        if path in done:
            return
        done.add(path)
        folder = path.rpartition("/")[0]
        for one in source.xml_files(read(path)):
            found = source.normal(f"{folder}/{one}" if folder else one)
            if found.endswith(".lua"):
                load(read(found).encode("utf-8"), found.encode("utf-8"))
            else:
                visit(found)

    for path in ["Kit.xml", *check_structure.families(root)]:
        visit(path)
    registry = ns[b"Kit"][b"Registry"]

    def plain(value):
        if isinstance(value, bytes):
            return value.decode("utf-8")
        return [plain(value[i]) for i in range(1, len(value) + 1)] if lua51.lua_type(value) == "table" else value

    out = []
    for name in plain(registry[b"Names"]()):
        one = registry[b"Get"](name.encode())
        out.append({
            "name": name, "family": plain(one[b"family"]), "variants": [plain(v[b"id"]) for v in one[b"variants"].values()],
            "sizes": plain(one[b"sizes"]) if one[b"sizes"] else [], "states": plain(one[b"states"]),
            "options": {plain(option): {plain(key): plain(value) for key, value in spec.items()} for option, spec in one[b"options"].items()}})
    return out


def takes(spec):
    if "values" in spec:
        return ", ".join(f"`{v}`" for v in spec["values"])
    words = spec["kind"]
    if "least" in spec:
        words += f" from {spec['least']}"
    if "most" in spec:
        words += f" to {spec['most']}"
    return words


def usual(spec):
    value = spec.get("usual")
    if spec.get("needed"):
        return "needed"
    if value is None:
        return "—"
    return f"`{str(value).lower() if isinstance(value, bool) else value}`"


def listed(components):
    """The part of the page that is made."""
    out = ["A usual value of — is decided by the variant, or by what is in the component.", ""]
    for one in components:
        said = [f"Family {one['family']}", "variants " + ", ".join(f"`{v}`" for v in one["variants"])]
        if one["sizes"]:
            said.append("sizes " + ", ".join(f"`{s}`" for s in one["sizes"]))
        said.append("states " + ", ".join(f"`{s}`" for s in one["states"]) if one["states"] else "no state")
        out += [f"### {one['name']}", "", "; ".join(said) + ".", "", "| Option | Takes | Usual |", "|---|---|---|"]
        for option in sorted(one["options"], key=lambda o: (o not in ("variant", "size"), o != "variant", o)):
            spec = one["options"][option]
            out.append(f"| `{option}` | {takes(spec)} | {usual(spec)} |")
        out.append("")
    return "\n".join(out) + "\n"


def names(page):
    """{option: (kind, components)} from the tables of the names."""
    out = {}
    for line in page.split("## What is built")[0].splitlines():
        cells = [c.strip() for c in line.split("|")[1:-1]]
        if len(cells) == 5 and re.fullmatch(r"`\w+`", cells[0]):
            option = cells[0].strip("`")
            if option in out:
                raise repo.ToolError(f"{PAGE}: the option {option} is there twice")
            out[option] = (cells[1], cells[3])
    return out


def waiting(page):
    """{option: (components, step)} from the table of what is not there yet: "all", or the components."""
    part = page.partition("## Not there yet")[2].split("\n## ")[0]
    out = {}
    for line in part.splitlines():
        cells = [c.strip() for c in line.split("|")[1:-1]]
        if len(cells) == 3 and re.fullmatch(r"`\w+`", cells[0]):
            out[cells[0].strip("`")] = (cells[1], cells[2])
    return out


def compare(components, table, later=None):
    """What does not agree between the components and the tables of the names. `later` is what waits for a step (waiting)."""
    later = later or {}

    def waits(name, option):
        who = later.get(option, ("", ""))[0]
        return who == "all" or name in who.split(", ")

    problems = []
    for one in components:
        for option, spec in one["options"].items():
            if waits(one["name"], option):
                problems.append(f"{one['name']}: it has the option {option}: take it out of what {PAGE} says is not there yet")
            if option not in table:
                problems.append(f"{one['name']}: the option {option} is in no table of {PAGE}: use the name that is there, or add it")
                continue
            kind, who = table[option]
            if spec["kind"] not in re.split(r", | or ", kind):
                problems.append(f"{one['name']}: {option} takes {spec['kind']}, and {PAGE} says {kind}")
            if not who.startswith("all") and one["name"] not in who.split(", "):
                problems.append(f"{one['name']}: it has the option {option}, and {PAGE} does not name it there")
        for option, (_, who) in table.items():
            if one["name"] in who.split(", ") and option not in one["options"] and not waits(one["name"], option):
                problems.append(f"{one['name']}: {PAGE} gives it the option {option}, and it does not have it")
    return problems


def run(root, check):
    path = os.path.join(root, *PAGE.split("/"))
    with open(path, encoding="utf-8", newline="") as f:
        text = f.read()
    ending = "\r\n" if "\r\n" in text else "\n"
    page = text.replace("\r\n", "\n")
    if page.count(BEGIN) != 1 or page.count(END) != 1:
        raise repo.ToolError(f"{PAGE}: the two marks of the list are not there")
    components = loaded(root)
    table, later = names(page), waiting(page)
    problems = compare(components, table, later)
    problems += [f"{PAGE}: what is not there yet names the option {option}, which is in no table" for option in later if option not in table]
    made = page[:page.index(BEGIN) + len(BEGIN)] + "\n" + listed(components) + page[page.index(END):]
    if made != page:
        if check:
            problems.append(f"{PAGE}: the list is old: run tools/components_page.py")
        else:
            with open(path, "w", encoding="utf-8", newline="") as f:
                f.write(made.replace("\n", ending))
    return components, problems


def main(argv):
    parser = argparse.ArgumentParser(prog="components_page", description="The list of the components in docs/components.md.")
    parser.add_argument("--check", action="store_true", help="write nothing, and say whether it is up to date")
    parser.add_argument("--root", help="the folder of the kit (default: the one this file is in)")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        components, problems = run(os.path.abspath(options.root or repo.KIT), options.check)
    except (repo.ToolError, OSError) as e:
        print(f"components_page: {e}", file=sys.stderr)
        return 1
    for problem in problems:
        print(problem)
    print(f"{len(components)} components, {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
