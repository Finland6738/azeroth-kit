"""What the checks share to read the files of the game: the tokens of a Lua file, the globals it reads and writes, what a .toc
and the XML files it includes load, the colours and the links written in the code. It is not a command.

The globals are read from the bytecode of Lua 5.1 (the package lupa), so they are the ones the compiler of the client would see.
The writes through _G, which the bytecode does not name, are found in the tokens.

The reading of a .toc and of the XML files starts from tools/check_addon.py of Azeroth Threatwarden, the colours from
tools/check_addon.py of Azeroth Accord; same owner, GPL-3.0.
"""
import os
import re
import struct
from typing import NamedTuple

import repo

# --------------------------------------------------------------------------------------------------------------- tokens

TOKEN = re.compile(r"""
   (?P<comment> --\[(?P<c>=*)\[.*?\](?P=c)\] | --[^\n]* )
 | (?P<long>    \[(?P<l>=*)\[.*?\](?P=l)\] )
 | (?P<string>  "(?:\\.|[^"\\\n])*" | '(?:\\.|[^'\\\n])*' )
 | (?P<number>  0[xX][0-9a-fA-F]+ | (?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)? )
 | (?P<name>    [A-Za-z_]\w* )
 | (?P<op>      \.\.\. | \.\. | == | ~= | <= | >= | [-+*/%^\#<>=(){}\[\];:,.] )
""", re.S | re.X)
ESCAPE = re.compile(r"\\(\d{1,3}|.)", re.S)


class Token(NamedTuple):
    kind: str      # "name", "string", "number", "op"
    value: str     # of a string, its text with the escapes read
    line: int


def unescape(text):
    return ESCAPE.sub(lambda m: chr(int(m[1])) if m[1].isdigit() else {"n": "\n", "t": "\t", "r": "\r"}.get(m[1], m[1]), text)


def tokens(source):
    """The tokens of a Lua source, without comments."""
    out, line, at = [], 1, 0
    for m in TOKEN.finditer(source):
        line += source.count("\n", at, m.start())
        at = m.start()
        kind = m.lastgroup
        text = m.group()
        if m.group("comment") is not None:
            continue
        if m.group("long") is not None:
            level = len(m.group("l")) + 2
            out.append(Token("string", text[level:-level].removeprefix("\n"), line))
        elif kind == "string":
            out.append(Token("string", unescape(text[1:-1]), line))
        else:
            out.append(Token(kind, text, line))
    return out


def is_op(token, value):
    return token is not None and token.kind == "op" and token.value == value


def at(list_, index):
    return list_[index] if 0 <= index < len(list_) else None


OPEN = {"(": ")", "[": "]", "{": "}"}


def closing(tok, index):
    """The index of the bracket that closes the one at `index`, or the length of the list."""
    depth = 0
    for i in range(index, len(tok)):
        if tok[i].kind == "op":
            if tok[i].value in OPEN:
                depth += 1
            elif tok[i].value in OPEN.values():
                depth -= 1
                if depth == 0:
                    return i
    return len(tok)


def arguments(tok, index):
    """The arguments of the call whose "(" is at `index`: a list of lists of tokens."""
    end = closing(tok, index)
    out, current, depth = [], [], 0
    for token in tok[index + 1:end]:
        if token.kind == "op" and token.value in OPEN:
            depth += 1
        elif token.kind == "op" and token.value in OPEN.values():
            depth -= 1
        elif is_op(token, ",") and depth == 0:
            out.append(current)
            current = []
            continue
        current.append(token)
    if current or out:
        out.append(current)
    return out


# -------------------------------------------------------------------------------------------------------------- globals

_compiler = None


class DoesNotCompile(Exception):
    pass


def compiler():
    global _compiler
    if _compiler is None:
        try:
            from lupa import lua51
        except ImportError:
            raise repo.ToolError("the package lupa is needed (pip install lupa): it reads the globals of a Lua file") from None
        lua = lua51.LuaRuntime(encoding=None, register_eval=False, register_builtins=False)
        _compiler = lua.eval(b"function(source, name) local f, why = loadstring(source, name) "
                             b"if not f then return false, why end return true, string.dump(f) end")
    return _compiler


def compiled_globals(data, name):
    """([(global read, line)], [(global written, line)]) of a Lua source in bytes."""
    ok, result = compiler()(data.removeprefix(b"\xef\xbb\xbf"), b"@" + name.encode("utf-8"))
    if not ok:
        raise DoesNotCompile(result.decode("utf-8", "replace"))
    code, size_t = result, result[8]
    position, reads, writes = 12, [], []

    def take(count):
        nonlocal position
        piece = code[position:position + count]
        position += count
        return piece

    def number(count):
        return int.from_bytes(take(count), "little")

    def text():
        length = number(size_t)
        return take(length)[:-1] if length else None

    def function():
        text()                                  # source
        take(4 + 4 + 4)                         # line defined, last line, upvalues, parameters, vararg, stack
        instructions = [number(4) for _ in range(number(4))]
        constants = []
        for _ in range(number(4)):
            kind = number(1)
            if kind == 1:
                take(1)
                constants.append(None)
            elif kind == 3:
                constants.append(struct.unpack("<d", take(8))[0])
            elif kind == 4:
                constants.append(text())
            else:
                constants.append(None)
        for _ in range(number(4)):
            function()
        lines = [number(4) for _ in range(number(4))]
        for _ in range(number(4)):              # locals
            text()
            take(4 + 4)
        for _ in range(number(4)):              # upvalues
            text()
        for index, instruction in enumerate(instructions):
            opcode = instruction & 0x3F
            if opcode in (5, 7):                # GETGLOBAL, SETGLOBAL
                found = (constants[instruction >> 14].decode("utf-8", "replace"), lines[index] if lines else 0)
                (reads if opcode == 5 else writes).append(found)

    function()
    return reads, writes


# A global through _G: _G.x = , _G["x"] = , _G[expression] = , rawset(_G, ...)

def target(tok, index):
    """For a `_G` at `index`: (name or None when it is computed, the text it begins with, index after the target), or None."""
    if is_op(at(tok, index + 1), ".") and at(tok, index + 2) and tok[index + 2].kind == "name":
        name, begins, end = tok[index + 2].value, tok[index + 2].value, index + 3
    elif is_op(at(tok, index + 1), "["):
        close = closing(tok, index + 1)
        inside = tok[index + 2:close]
        begins = inside[0].value if inside and inside[0].kind == "string" else ""
        name = begins if len(inside) == 1 and inside[0].kind == "string" else None
        end = close + 1
    else:
        return None
    if is_op(at(tok, end), ".") or is_op(at(tok, end), "[") or is_op(at(tok, end), ":"):
        return None                             # _G.x.y = writes in a table that exists
    return name, begins, end


def assigned(tok, index):
    """Whether what ends before `index` is assigned to: "=" follows, maybe after other targets of the same list."""
    while index < len(tok):
        if is_op(tok[index], "="):
            return True
        if not is_op(tok[index], ","):
            return False
        index += 1
        while index < len(tok) and (tok[index].kind == "name" or is_op(tok[index], ".") or is_op(tok[index], "[")):
            index = closing(tok, index) + 1 if is_op(tok[index], "[") else index + 1
    return False


def written_through_g(tok):
    """[(name or None, the text the name begins with, line)] of the globals written through _G."""
    out = []
    for i, token in enumerate(tok):
        if token.kind != "name":
            continue
        if token.value == "rawset" and is_op(at(tok, i + 1), "("):
            given = arguments(tok, i + 1)
            if len(given) == 3 and [t.value for t in given[0]] == ["_G"]:
                key = given[1]
                begins = key[0].value if key and key[0].kind == "string" else ""
                out.append((begins if len(key) == 1 and key[0].kind == "string" else None, begins, token.line))
            continue
        if token.value != "_G":
            continue
        found = target(tok, i)
        before = at(tok, i - 1)
        # after these, `_G.x` is a value and not the start of a statement: { _G.a, b = 1 } writes nothing
        inside = before is not None and (before.kind == "op" and before.value not in (";", ")", "]", "}") or
                                         before.value in ("return", "and", "or", "not"))
        if found and not inside and assigned(tok, found[2]):
            out.append((found[0], found[1], token.line))
            # the other targets of the same list
            end = found[2]
            while is_op(at(tok, end), ",") and at(tok, end + 1) and tok[end + 1].value == "_G":
                more = target(tok, end + 1)
                if not more:
                    break
                out.append((more[0], more[1], tok[end + 1].line))
                end = more[2]
    return out


# ---------------------------------------------------------------------------------------------------- what a .toc loads

def read_toc(text):
    """({field: value}, [files]) of a .toc, the paths with /."""
    fields, files = {}, []
    for line in text.lstrip("\ufeff").splitlines():
        found = re.match(r"^##\s*([\w-]+)\s*:\s*(.*)$", line)
        if found:
            fields[found[1]] = found[2].strip()
        elif line.strip() and not line.lstrip().startswith("#"):
            path = re.sub(r"(\s+\[[^\]]*\])+\s*$", "", line.strip())    # [AllowLoadGameType: ...]
            files.append(path.replace("\\", "/"))
    return fields, files


def xml_files(text):
    """The files an XML of the game loads, the paths with /."""
    body = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    return [m[2].replace("\\", "/") for m in re.finditer(r"<(?:Script|Include)\b[^>]*?\bfile\s*=\s*([\"'])(.*?)\1", body)]


def normal(path):
    """A path with / without "." and "..", or None when it leaves the root."""
    out = []
    for part in path.split("/"):
        if part == "..":
            if not out:
                return None
            out.pop()
        elif part not in ("", "."):
            out.append(part)
    return "/".join(out)


def needs(path, text):
    """The lists of the kit that the one at `path`, <folder>/UI/<Family>/<List>.xml, needs, in the order it says them: `needs: Base, Choices/Range`
    in a comment is UI/Base/Base.xml and UI/Choices/Range.xml (ADR 0003, point 14)."""
    top, out = path.rsplit("/", 2)[0], []
    for said in re.finditer(r"<!--\s*needs:(.*?)-->", text, re.S):
        for name in re.split(r"[,\s]+", said[1].strip()):
            family, _, part = name.partition("/")
            out.append(f"{top}/{family}/{part or family}.xml")
    return out


def in_order(wanted, needs_of):
    """The lists `wanted` and all those they need, each once and after what it needs. needs_of(path) gives what one says."""
    out, seen = [], set()

    def visit(path):
        if path not in seen:
            seen.add(path)
            for one in needs_of(path):
                visit(one)
            out.append(path)

    for path in wanted:
        visit(path)
    return out


def load(toc, files, read):
    """What the .toc loads, through the XML files it includes: ({path: the file that names it}, in the order of the client, [(where, written
    path, why)] of what is not there, the same of what is loaded a second time).
    `toc` and the paths are relative to one root; `files` is the set of the files there are; read(path) gives their text."""
    lower = {f.lower(): f for f in files}
    loaded, problems, twice = {}, [], []

    def visit(where, base, names):
        for written in names:
            path = normal(f"{base}/{written}" if base else written)
            if path is None or path not in files:
                other = lower.get((path or "").lower())
                problems.append((where, written, f"the file is written {other}" if other else "the file is not there"))
                continue
            if path in loaded:
                twice.append((where, written, f"loaded twice, {loaded[path]} loads it already"))
                continue
            loaded[path] = where
            if path.lower().endswith(".xml"):
                visit(path, path.rpartition("/")[0], xml_files(read(path)))

    visit(toc, toc.rpartition("/")[0], read_toc(read(toc))[1])
    return loaded, problems, twice


def walk(root, folder):
    """The files of a folder of the root, as paths from the root with /. Links and dot files are left out."""
    out = []
    for here, dirs, names in os.walk(os.path.join(root, folder)):
        dirs[:] = sorted(d for d in dirs if not d.startswith(".") and d != "__pycache__"
                         and not os.path.islink(os.path.join(here, d)))
        relative = os.path.relpath(here, root).replace(os.sep, "/")
        out += [f"{relative}/{n}" for n in sorted(names) if not n.startswith(".") and not os.path.islink(os.path.join(here, n))]
    return out


def reader(root):
    def read(path):
        with open(os.path.join(root, *path.split("/")), "rb") as f:
            return f.read().decode("utf-8-sig", errors="replace")
    return read


# -------------------------------------------------------------------------------------------------------------- colours

# The functions of the game that take a colour in numbers, and from which argument (from 0) the numbers are.
SETTERS = {"SetColorTexture": 0, "SetVertexColor": 0, "SetTextColor": 0, "SetShadowColor": 0, "CreateColor": 0,
           "SetBackdropColor": 0, "SetBackdropBorderColor": 0, "SetStatusBarColor": 0, "SetColorRGB": 0, "SetGradient": 0,
           "AddLine": 1, "AddDoubleLine": 2}
HEX = re.compile(r"#[0-9A-Fa-f]{6}(?![0-9A-Fa-f])|\|c[0-9A-Fa-f]{8}")


def number_of(argument):
    """The value of an argument that is written as a number (-1, 255/255), or None."""
    if not argument or not (argument[0].kind == "number" or is_op(argument[0], "-") and len(argument) > 1
                            and argument[1].kind == "number"):
        return None
    text = "".join(t.value for t in argument)
    if not re.fullmatch(r"-?[\d.]+(?:/[\d.]+)?", text):
        return float("nan")
    top, _, bottom = text.partition("/")
    try:
        return float(top) / float(bottom or 1)
    except (ValueError, ZeroDivisionError):
        return float("nan")


def neutral(values):
    """White, which tints nothing, and what cannot be seen (opacity 0): no colour of a look."""
    return len(values) >= 3 and all(v is not None for v in values[:3]) and (
        (len(values) > 3 and values[3] == 0) or (all(v == 1 for v in values[:3])
                                                 and (len(values) < 4 or values[3] is None or values[3] == 1)))


def colours(tok):
    """[(line, what)] of the colours written as values."""
    out = []
    for i, token in enumerate(tok):
        if token.kind == "string" and HEX.search(token.value):
            out.append((token.line, f"the colour {HEX.search(token.value)[0]}"))
        elif token.kind == "name" and token.value == "CreateColorFromHexString" and is_op(at(tok, i + 1), "("):
            if any(t.kind == "string" for a in arguments(tok, i + 1) for t in a):
                out.append((token.line, "a colour written as a hexadecimal text"))
        elif token.kind == "name" and token.value in SETTERS and is_op(at(tok, i + 1), "("):
            given = arguments(tok, i + 1)[SETTERS[token.value]:]
            values = [number_of(a) for a in given]
            if any(v is not None for v in values):
                groups = [values] if token.value != "AddDoubleLine" else [values[:3], values[3:6]]
                if not all(neutral(g) for g in groups if g):
                    out.append((token.line, f"a colour given as numbers to {token.value}"))
        elif is_op(token, "{"):
            fields, depth = {}, 0
            for j in range(i, closing(tok, i)):
                if tok[j].kind == "op" and tok[j].value in OPEN:
                    depth += 1
                elif tok[j].kind == "op" and tok[j].value in OPEN.values():
                    depth -= 1
                elif depth == 1 and tok[j].kind == "name" and tok[j].value in ("r", "g", "b", "a") and is_op(at(tok, j + 1), "="):
                    value = []
                    for t in tok[j + 2:]:
                        if is_op(t, ",") or is_op(t, ";") or is_op(t, "}"):
                            break
                        value.append(t)
                    fields[tok[j].value] = number_of(value)
            values = [fields.get(k) for k in "rgb"] + ([fields["a"]] if "a" in fields else [])
            if all(v is not None for v in values[:3]) and not neutral(values):
                out.append((token.line, "a colour given as a table of numbers"))
    return out


# ---------------------------------------------------------------------------------------------------------------- links

LINK = re.compile(r"""(?ix)
      \bhttps?://[^\s"'<>|()\[\]]+
    | \bwww\.[\w-]+(?:\.[\w-]+)+(?:/[^\s"'<>|()\[\]]*)?
    | (?<![\w.\\/-])(?:[\w-]+\.)+(?:com|org|net|io|gg|me|dev|app|tv)(?![\w.])(?:/[^\s"'<>|()\[\]]*)?
""")
KOFI = re.compile(r"(?i)^(?:https?://)?(?:www\.)?ko-fi\.com(?:/|$)")


def links_in(text):
    """The links of a text that are not the one of Ko-fi."""
    found = (m[0].rstrip(".,;:!?") for m in LINK.finditer(text))
    return [link for link in found if not KOFI.match(link)]


def links(path, text):
    """[(line, link)] of a .lua, .xml or .toc file: the texts of the code, the values of the XML and of the .toc.
    A comment is not seen by the player, and the namespace of the XML is a name, not an address."""
    if path.lower().endswith(".lua"):
        return [(t.line, link) for t in tokens(text) if t.kind == "string" for link in links_in(t.value)]
    if path.lower().endswith(".xml"):
        text = re.sub(r"<!--.*?-->", lambda m: "\n" * m[0].count("\n"), text, flags=re.S)
        text = re.sub(r"\b(?:xmlns(?::\w+)?|xsi:schemaLocation)\s*=\s*\"[^\"]*\"", "", text)
    else:
        text = "\n".join(line if line.startswith("##") or not line.lstrip().startswith("#") else ""
                         for line in text.splitlines())
    return [(number, link) for number, line in enumerate(text.splitlines(), 1) for link in links_in(line)]
