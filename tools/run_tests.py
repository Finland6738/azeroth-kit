"""Runs the tests of a repository on the owner's computer: those of the kit, or those of an addon that uses it.

Usage: python tools/run_tests.py [filter] [--jobs N] [-v]          in the kit
       python tools/kit.py test [the same]                         in an addon
  filter     only the tests whose "file > group > test" holds this text (no difference between capital and small letters)
  --jobs N   how many processes run at the same time: 4 when it is not said
  -v         every test by name, and the whole stack under a failure
  --stall S  a file that says nothing for S seconds is stopped and fails: 600 when it is not said
  --root D   the repository; otherwise KIT_ADDON_ROOT, which tools/kit.py sets, or the current folder if it has Tests/, or the kit
Exit code: 0 all passed, 1 a test failed or none passed, 2 the tests could not start.

A skipped test is not a passed one: it is counted apart, and each is listed at the end with its reason.

The tests are the files test_*.lua and test_*.py of Tests/. A Lua file runs in Lua 5.1 (lupa) on the mock client of Mock/, a new
client for each test; what it sees is at the top of Mock/tests.lua. A Python file runs as a script, and has to end with unittest.main().

Each file has a process of its own, so what a test does cannot reach another file, and a file that fails, breaks or never ends stops
nothing else. The longest files start first. Silence is never a pass: a process that ends without its result has failed.

A long file in Python (20 tests or more) is divided: each class has a process of its own. It stays whole when it has setUpModule or
load_tests, or the words "run_tests: whole", for classes that cannot run at the same time because they share a file or a folder.

A slow file in Lua says in a comment at the start of a line how many processes it takes: "-- run_tests: parts 4". Its groups of tests
(the `describe` that are in no other) go to the parts in turn, so each is in one part without a list of names.

The processes are from Tests/parallel.py of Azeroth Threatwarden, same owner, GPL-3.0.
"""
import argparse
import json
import os
import queue
import re
import subprocess
import sys
import threading
import time
import zlib

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MARK = b"\0result "   # starts the line on which a worker gives its result: no test writes a NUL there
SKIP = b"\0skip "     # starts the line on which a file in Python says that a test was skipped
JOBS, STALL = 4, 600
LONG = 20   # tests in a file in Python, from which it is divided by class
PARTS = re.compile(r"^-- run_tests: parts ([1-9][0-9]*)\b", re.M)


def find_root(given=None):
    if given or os.environ.get("KIT_ADDON_ROOT"):
        return os.path.abspath(given or os.environ["KIT_ADDON_ROOT"])
    return os.getcwd() if os.path.isdir(os.path.join(os.getcwd(), "Tests")) else KIT


def find_tests(root):
    """The test files, as paths from the root with forward slashes, in the order of their names."""
    folder = os.path.join(root, "Tests")
    names = os.listdir(folder) if os.path.isdir(folder) else []
    return ["Tests/" + n for n in sorted(names) if re.fullmatch(r"test_\w+\.(lua|py)", n)]


def failure(name, message, file, line=None, stack=""):
    return {"name": name, "message": message.strip() or "no message", "file": file, "line": line, "stack": stack}


# A file in Lua: this script again, as a worker ---------------------------------------------------------------------------

def watch_parent():
    """Ends this process when the runner is gone: its end of the standard input closes."""
    def wait():
        try:
            while os.read(0, 4096):   # not sys.stdin, whose lock would be held when the interpreter ends
                pass
        except OSError:
            pass
        os._exit(3)
    threading.Thread(target=wait, daemon=True).start()


def zip_bytes(data, wbits, level):
    """For C_EncodingUtil of the mock client (Mock/domains/encoding.lua): `wbits` says Deflate, Zlib or Gzip."""
    pack = zlib.compressobj(level, zlib.DEFLATED, wbits)
    return pack.compress(data) + pack.flush()


def unzip_bytes(data, wbits):
    """(True, bytes), or (False, b"") for a damaged or cut text. What is behind the end is not read, as in the client."""
    unpack = zlib.decompressobj(wbits)
    try:
        out = unpack.decompress(data)
    except zlib.error:
        return False, b""
    return (True, out) if unpack.eof else (False, b"")


def lua_tests(root, file, wanted, clock=None, part=(1, 1)):
    """Runs one test file in a new Lua state. Gives {"passed": [names], "failed": [failures], "skipped": [...], "found": number,
    "mine": number}. `clock` is for a measure: the tests can then read it. `part`: (which, of how many); "found" counts the tests of
    the file, "mine" those of this part."""
    from lupa import lua51
    # encoding=None: a text of Lua is bytes, as in the game
    lua = lua51.LuaRuntime(encoding=None, unpack_returned_tuples=True, register_eval=False, register_builtins=False)

    def text(value):
        return value.decode("utf-8", "replace") if isinstance(value, bytes) else value

    def reader(folder):
        def read(name):
            with open(os.path.join(folder, *text(name).split("/")), "rb") as f:
                return f.read().removeprefix(b"\xef\xbb\xbf")
        return read

    def listed(folder):
        out = []
        for here, dirs, names in os.walk(os.path.join(root, *text(folder).split("/"))):
            dirs.sort()
            out += [os.path.relpath(os.path.join(here, name), root).replace(os.sep, "/").encode("utf-8") for name in sorted(names)]
        return lua.table_from(out)

    result = {"passed": [], "failed": [], "skipped": [], "found": 0, "mine": 0}

    def report(name, ok, where=None, line=None, message=b"", stack=b""):
        if ok:
            result["passed"].append(text(name))
        else:
            result["failed"].append(failure(text(name), text(message), text(where), line, text(stack)))

    def skipped(name, reason):
        result["skipped"].append({"name": text(name), "reason": text(reason), "ran": True})

    plain = lua.table_from({name: lua.globals()[name] for name in lua.globals() if name != b"python"})
    given = lua.table_from({
        b"lua": plain, b"read": reader(root), b"readMock": reader(os.path.join(KIT, "Mock")), b"testFile": file.encode("utf-8"),
        b"list": listed, b"clock": clock, b"zip": zip_bytes, b"unzip": unzip_bytes, b"part": part[0], b"parts": part[1],
        # The game has the kit inside an addon; its own files are named after its folder there.
        b"prefix": b"AzerothKit/" if os.path.samefile(root, KIT) else b"",
        b"wanted": lambda name: wanted.lower() in f"{file} > {text(name)}".lower()})
    load = lua.eval(b"function(source, name) return assert(loadstring(source, name)) end")
    run = load(reader(os.path.join(KIT, "Mock"))("tests.lua"), b"@Mock/tests.lua")(given)
    found, mine = run(report, skipped) or (0, 0)
    result["found"], result["mine"] = found or 0, mine or 0
    return result


def worker():
    order = json.loads(sys.stdin.buffer.readline())
    watch_parent()
    result = lua_tests(order["root"], order["file"], order["filter"], part=order["part"])
    sys.stdout.flush()
    sys.stdout.buffer.write(b"\n" + MARK + json.dumps(result).encode("utf-8") + b"\n")
    sys.stdout.buffer.flush()
    os._exit(0)   # nothing is left to do, and the watcher holds the input


# A file in Python: its own script ------------------------------------------------------------------------------------------

FRAME = re.compile(r'^  File "([^"]+)", line (\d+)', re.M)


def where_in(text, root, file):
    """The last line of the test file in a traceback; if there is none, the last one of the repository."""
    frames = [(os.path.normcase(os.path.abspath(os.path.join(root, f))), f, int(n)) for f, n in FRAME.findall(text)]
    own = os.path.normcase(os.path.join(root, *file.split("/")))
    for wanted in (lambda path: path == own, lambda path: path.startswith(os.path.normcase(root) + os.sep)):
        for path, name, line in reversed(frames):
            if wanted(path):
                return (file if path == own else os.path.relpath(name, root).replace("\\", "/")), line
    return file, None


def python_skips(marks):
    """[{"name", "reason", "ran"}] from the lines RUN writes. A test with more than one skipped subTest is there once."""
    found = {}
    for mark in marks:
        name, reason, ran = json.loads(mark)
        found.setdefault(name, {"name": name, "reason": reason, "ran": ran})
    return list(found.values())


def python_result(output, code, root, file, marks=()):
    """What a script with unittest.main() said, as lua_tests gives it, or None when it did not say how many tests ran."""
    ran = re.search(r"^Ran (\d+) tests? in ", output, re.M)
    failed = []
    for block in re.split(r"^={70}\n", output, flags=re.M)[1:]:
        title, _, rest = block.partition("\n")
        name = re.match(r"(?:FAIL|ERROR): (.+)", title)
        if name:
            rest = re.split(r"^-{70}\n", rest, flags=re.M)
            stack = rest[1] if len(rest) > 1 else ""
            last = list(FRAME.finditer(stack))
            words = stack[last[-1].end():].split("\n", 1)[-1] if last else stack
            words = "\n".join(line for line in words.splitlines() if not line.startswith("    ") and line.strip())
            failed.append(failure(name.group(1), words, *where_in(stack, root, file), stack))
    if not ran or (code not in (0, 5) and not failed):
        return None
    count = int(ran.group(1))
    skipped = python_skips(marks)
    wrong = {f["name"].split(") ")[0].rstrip(")") for f in failed}   # without the values of a subTest
    # A skipped class or module is named but did not run: only what ran is taken from the passed ones.
    good = max(0, count - len(wrong) - sum(1 for one in skipped if one["ran"]))
    # With -v each test has a line with its name. What the test itself writes may hide the "ok", so the count is the one of unittest.
    left = wrong | {f"{n.rsplit('.', 1)[-1]} ({n}" for n in (one["name"] for one in skipped)}
    names = [n for n in re.findall(r"^(\w+ \([\w.]+\))", output, re.M) if n.rstrip(")") not in left]
    return {"passed": (list(dict.fromkeys(names)) + [""] * good)[:good], "failed": failed, "skipped": skipped,
            "found": count or len(skipped) or None}


# Runs a file as `python file` would, and writes a line for each skipped test with its reason: unittest says the reason only with -v,
# where what a test prints can hide it. A skip of a class or a module comes with a stand-in that is no TestCase.
RUN = """
import json, os, runpy, sys, unittest
original = unittest.TestResult.addSkip
def addSkip(self, test, reason):
    one = getattr(test, "test_case", test)   # a subTest is its test
    ran = isinstance(one, unittest.TestCase)
    os.write(1, ("\\n\\0skip " + json.dumps([one.id(), str(reason), ran]) + "\\n").encode())
    original(self, test, reason)
unittest.TestResult.addSkip = addSkip
path = sys.argv[1]
sys.argv = sys.argv[1:]
sys.path[0] = os.path.dirname(path)
runpy.run_path(path, run_name="__main__")
"""


# Loads a file as unittest.main() would, and says how many tests each class has; null when a class cannot be called by its name.
LIST = """
import collections, importlib.util, json, os, sys, unittest
path = sys.argv.pop(1)
sys.path[0] = os.path.dirname(path)
spec = importlib.util.spec_from_file_location("listed", path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
def tests(suite):
    for one in suite:
        yield from tests(one) if isinstance(one, unittest.TestSuite) else [one]
found = collections.Counter(type(test) for test in tests(unittest.defaultTestLoader.loadTestsFromModule(module)))
named = all(getattr(module, c.__name__, None) is c for c in found)
sys.stdout.buffer.write(b"\\n\\0result " + json.dumps({c.__name__: n for c, n in found.items()} if named else None).encode() + b"\\n")
"""


def lua_parts(root, file):
    """In how many processes a file in Lua says it runs."""
    if not file.endswith(".lua"):
        return 1
    with open(os.path.join(root, *file.split("/")), encoding="utf-8", errors="replace") as f:
        said = PARTS.search(f.read())
    return int(said.group(1)) if said else 1


def may_divide(root, file, wanted):
    if not file.endswith(".py") or wanted.lower() not in file.lower():
        return False
    with open(os.path.join(root, *file.split("/")), encoding="utf-8", errors="replace") as f:
        source = f.read()
    return (len(re.findall(r"^    def test", source, re.M)) >= LONG and len(re.findall(r"^class ", source, re.M)) > 1
            and re.search(r"^    unittest\.main\(\)", source, re.M) is not None
            and not re.search(r"\b(setUpModule|tearDownModule|addModuleCleanup|load_tests)\b|run_tests: whole", source))


# The processes ---------------------------------------------------------------------------------------------------------------

class Part:
    """The process of one file, or of one class of it (Python) or one part of it (Lua: (which, of how many)), or (LIST) the one that
    says which classes it has. Its output is read by a thread of its own; `ended` hears when it is over."""

    def __init__(self, root, file, only, wanted, verbose, ended):
        self.root, self.file, self.only, self.wanted, self.stalled = root, file, only, wanted, None
        self.lines, self.data, self.marks = [], None, []
        self.started = self.heard = time.monotonic()
        order = None
        if file.endswith(".lua"):
            command = [sys.executable, "-X", "utf8", "-B", os.path.abspath(__file__), "--worker"]
            order = {"root": root, "file": file, "filter": wanted, "part": only or (1, 1)}
        elif only is LIST:
            command = [sys.executable, "-X", "utf8", "-B", "-c", LIST, os.path.join(root, *file.split("/"))]
        else:
            command = [sys.executable, "-X", "utf8", "-B", "-c", RUN, os.path.join(root, *file.split("/"))]
            command += ["-v"] if verbose else []
            command += [only] if only else []
            if wanted.lower() not in file.lower():
                command += ["-k", f"*{wanted}*"]
        options = {"creationflags": subprocess.BELOW_NORMAL_PRIORITY_CLASS} if os.name == "nt" else {}
        self.process = subprocess.Popen(command, cwd=root, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                        stderr=subprocess.STDOUT, **options)
        threading.Thread(target=self.talk, args=(order, ended), daemon=True).start()

    def talk(self, order, ended):
        try:
            if order:
                try:
                    self.process.stdin.write(json.dumps(order).encode("utf-8") + b"\n")
                    self.process.stdin.flush()
                except OSError:
                    pass   # it is gone already: the missing result tells
            else:
                self.process.stdin.close()
            for line in self.process.stdout:
                self.heard = time.monotonic()
                if line.startswith(MARK):
                    self.data = line[len(MARK):]
                elif line.startswith(SKIP):
                    self.marks.append(line[len(SKIP):])
                else:
                    self.lines.append(line)
            self.process.wait()
        finally:
            ended(self)

    def check_stall(self, seconds):
        if not self.stalled and time.monotonic() - self.heard > seconds:
            self.stalled = seconds
            self.process.kill()

    def classes(self):
        """What LIST said: {class: how many tests}, or None: the file runs whole, and shows its own error if it has one."""
        found = json.loads(self.data) if self.data and self.process.poll() == 0 else None
        return found if found and len(found) > 1 else None

    def result(self):
        """{"passed", "failed", "seconds"}: a process without a result is one failure of its file."""
        if not self.process.stdin.closed:
            try:
                self.process.stdin.close()
            except OSError:
                pass
        code = self.process.poll()
        output = b"".join(self.lines).decode("utf-8", "replace").replace("\r\n", "\n").strip("\n")
        result = None
        if not self.stalled:
            if self.file.endswith(".py"):
                result = python_result(output, code, self.root, self.file, self.marks)
            elif self.data and code == 0:
                result = json.loads(self.data)
        if result is None:
            reason = f"no word for {self.stalled:g} seconds: it was stopped" if self.stalled else \
                f"the process ended with code {code} and no result"
            tail = "\n".join(output.splitlines()[-15:])
            name = "(the whole file)"
            if self.only:
                name = f"(part {self.only[0]} of {self.only[1]})" if self.file.endswith(".lua") else f"(the class {self.only})"
            result = {"passed": [], "failed": [failure(name, f"{reason}\n{tail}", *where_in(output, self.root, self.file))],
                      "skipped": []}
        elif not result["found"] and not result["failed"] and self.wanted.lower() in self.file.lower():
            result["failed"].append(failure("(the whole file)", "it holds no test", self.file))
        result.setdefault("skipped", [])
        result["seconds"] = time.monotonic() - self.started
        return result


def run(root, files, wanted, verbose, jobs, stall, deliver):
    """Runs every file, `jobs` processes at a time, and calls deliver(file, result) when each one is over."""
    files = sorted(files, key=lambda f: (-os.path.getsize(os.path.join(root, *f.split("/"))), f))
    divide = [f for f in files if jobs > 1 and may_divide(root, f, wanted)]
    divided = {}   # file -> what its classes or parts gave until now
    waiting = [(f, LIST) for f in divide]
    for file in files:
        if file in divide:
            continue
        parts = lua_parts(root, file)
        if parts == 1:
            waiting.append((file, None))
            continue
        waiting += [(file, (i, parts)) for i in range(1, parts + 1)]
        divided[file] = {"left": parts, "passed": [], "failed": [], "skipped": [], "found": set(), "mine": 0, "started": None}
    running, ended = [], queue.SimpleQueue()
    try:
        while waiting or running:
            while waiting and len(running) < jobs:
                running.append(Part(root, *waiting.pop(0), wanted, verbose, ended.put))
            try:
                part = ended.get(timeout=0.5)   # short, so that Ctrl+C is heard on Windows too
            except queue.Empty:
                for part in running:
                    part.check_stall(stall)
                continue
            running.remove(part)
            if part.only is LIST:
                classes = part.classes()
                waiting[:0] = [(part.file, name) for name in classes or [None]]
                if classes:
                    divided[part.file] = {"tests": classes, "left": len(classes), "passed": [], "failed": [], "skipped": [],
                                          "started": part.started}
                continue
            result = part.result()
            if part.only and part.file.endswith(".lua"):
                whole = divided[part.file]
                whole["started"] = min(part.started, whole["started"] or part.started)
                # a file that does not load fails in every part, with the same words
                whole["failed"] += [one for one in result["failed"] if one not in whole["failed"]]
                whole["passed"] += result["passed"]
                whole["skipped"] += result["skipped"]
                if "found" in result:
                    whole["found"].add(result["found"])
                    whole["mine"] += result["mine"]
                whole["left"] -= 1
                if whole["left"]:
                    continue
                if not whole["failed"] and (len(whole["found"]) != 1 or whole["mine"] not in whole["found"]):
                    whole["failed"].append(failure("(the parts)", f"the file has {sorted(whole['found'])} tests, its parts have {whole['mine']}",
                                                   part.file))
                result = {**whole, "seconds": time.monotonic() - whole["started"]}
            elif part.only:
                whole = divided[part.file]
                promised = whole["tests"][part.only]
                done = len(result["passed"]) + sum(1 for one in result["skipped"] if one["ran"])
                # A class skipped as a whole runs none of them, and says so.
                if not result["failed"] and done != promised and all(one["ran"] for one in result["skipped"]):
                    result["failed"].append(failure(f"(the class {part.only})", f"{promised} tests in the file, {done} ran",
                                                    part.file))
                whole["passed"] += result["passed"]
                whole["failed"] += result["failed"]
                whole["skipped"] += result["skipped"]
                whole["left"] -= 1
                if whole["left"]:
                    continue
                result = {**whole, "seconds": time.monotonic() - whole["started"]}
            deliver(part.file, result)
    finally:   # Ctrl+C too: nothing is left running
        for part in running:
            part.process.kill()


def positive(text):
    if not re.fullmatch(r"[1-9][0-9]*", text):
        raise argparse.ArgumentTypeError("a whole number, 1 or more")
    return int(text)


def main(argv):
    if argv == ["--worker"]:
        return worker()
    parser = argparse.ArgumentParser(description="Runs the tests of the kit, or of an addon that uses it.")
    parser.add_argument("filter", nargs="?", default="", help='only the tests whose "file > group > test" holds this text')
    parser.add_argument("--jobs", type=positive, default=JOBS, help=f"processes that run at the same time ({JOBS})")
    parser.add_argument("--stall", type=positive, default=STALL, help=f"seconds without a word before a file is stopped ({STALL})")
    parser.add_argument("--root", help="the repository to test")
    parser.add_argument("-v", "--verbose", action="store_true", help="every test by name, and the stack of a failure")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

    root = find_root(options.root)
    files = find_tests(root)
    if not files:
        print(f"no test_*.lua or test_*.py in {os.path.join(root, 'Tests')}")
        return 2
    if any(f.endswith(".lua") for f in files):
        try:
            from lupa import lua51  # noqa: F401
        except ImportError:
            print("the tests in Lua need lupa: python -m pip install --user lupa==2.8")
            return 2

    passed, failed, skipped, ran = 0, [], [], 0
    started = time.monotonic()

    def deliver(file, result):
        nonlocal passed, ran
        good, bad, left = len(result["passed"]), len(result["failed"]), len(result["skipped"])
        if not good and not bad and not left:
            return   # the filter left nothing of it
        passed, ran = passed + good, ran + 1
        failed.extend(result["failed"])
        skipped.extend((file, one["name"], one["reason"]) for one in result["skipped"])
        print(f"{'FAIL' if bad else 'ok  ' if good else 'skip'}  {file}  {good} passed" + (f", {bad} failed" if bad else "")
              + (f", {left} skipped" if left else "") + f"  ({result['seconds']:.1f} s)")
        if options.verbose:
            for name in filter(None, result["passed"]):
                print(f"        {name}")
        sys.stdout.flush()

    try:
        run(root, files, options.filter, options.verbose, options.jobs, options.stall, deliver)
    except KeyboardInterrupt:
        print("\ninterrupted: the test processes were stopped")
        return 130

    if skipped:
        print("\nSkipped:")
    for file, name, reason in sorted(skipped):
        print(f"{file}: {name}\n    " + (reason or "no reason given").replace("\n", "\n    "))
    if failed:
        print("\nFailures:")
    for f in sorted(failed, key=lambda f: (f["file"], f["line"] or 0)):
        print(f"\n{f['file']}{':' + str(f['line']) if f['line'] else ''}: {f['name']}")
        print("    " + f["message"].replace("\n", "\n    "))
        if options.verbose and f["stack"]:
            print("    " + f["stack"].strip().replace("\n", "\n    "))
    if not ran:
        print(f"no test matches '{options.filter}'")
    print(f"\n{passed} passed, {len(failed)} failed" + (f", {len(skipped)} skipped" if skipped else "")
          + f", in {ran} files ({time.monotonic() - started:.1f} s)")
    return 1 if failed or not passed else 0   # running nothing is not a pass


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
