"""Tests of tools/run_tests.py, on small repositories made in a temporary folder. Usage: python -X utf8 Tests/test_run_tests.py"""
import os
import subprocess
import sys
import tempfile
import unittest

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUNNER = os.path.join(KIT, "tools", "run_tests.py")
GOOD = 'it("passes", function() eq(1, 1) end)\n'
GOOD_PY = "import unittest\n\n\nclass A(unittest.TestCase):\n    def test_good(self):\n        self.assertTrue(True)\n"
END_PY = "\n\nif __name__ == '__main__':\n    unittest.main()\n"
LONG = "TheAddonWithALongName/Libs/AzerothKit/UI/AFolder/Broken.lua"


class Runner(unittest.TestCase):
    def run_in(self, files, *arguments, root_by="KIT_ADDON_ROOT"):
        """Writes the files in a new folder, runs the runner on it, and gives its exit code and its output."""
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
            for name, text in files.items():
                path = os.path.join(folder, *name.split("/"))
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "w", encoding="utf-8", newline="\n") as f:
                    f.write(text)
            env = {k: v for k, v in os.environ.items() if k != "KIT_ADDON_ROOT"}
            if root_by == "KIT_ADDON_ROOT":
                env["KIT_ADDON_ROOT"] = folder
            done = subprocess.run([sys.executable, "-X", "utf8", "-B", RUNNER, *arguments], capture_output=True, encoding="utf-8",
                                  env=env, cwd=folder if root_by == "cwd" else KIT, timeout=100)
            return done.returncode, done.stdout + done.stderr

    def test_a_failure_has_its_file_and_line_and_stops_nothing(self):
        code, said = self.run_in({
            "Tests/test_a_wrong.lua": 'it("fails on purpose", function()\n\teq(1, 2)\nend)\nit("goes on", function() end)\n',
            "Tests/test_b_good.lua": GOOD,
            "Tests/test_c_broken.lua": "it('x', function()\n\tend end)\n",
            "Tests/test_d_wrong.py": GOOD_PY + "\n    def test_bad(self):\n        self.assertEqual(1, 2)\n" + END_PY,
            "Tests/test_e_good.py": GOOD_PY + END_PY}, "--jobs", "2")
        self.assertEqual(code, 1, said)
        self.assertRegex(said, r"(?m)^Tests/test_a_wrong\.lua:2: fails on purpose\n    expected 2, got 1$")
        self.assertRegex(said, r"(?m)^Tests/test_c_broken\.lua:2: \(the file does not load\)\n    .*'end'")
        self.assertRegex(said, r"(?m)^Tests/test_d_wrong\.py:9: test_bad .*\n    AssertionError: 1 != 2$")
        self.assertIn("4 passed, 3 failed, in 5 files", said)

    def test_a_failure_in_a_file_of_the_addon_names_both_places(self):
        code, said = self.run_in({
            LONG: "local name = ...\n\nlocal x = name.a.b\n",
            "Tests/test_load.lua": f'it("loads", function()\n\tMock.Load("{LONG}", {{}})\nend)\n'})
        self.assertEqual(code, 1, said)
        self.assertIn(f"\n{LONG}:3: loads\n", said)   # Lua cuts the beginning of a name so long
        self.assertIn("(from Tests/test_load.lua:2)", said)

    def test_an_error_that_reached_the_game_is_a_failure(self):
        code, said = self.run_in({"Tests/test_timer.lua": 'it("hides it", function()\n\tC_Timer.After(0, function()\n'
                                                          '\t\terror("lost")\n\tend)\n\tMock.NextFrame()\nend)\n'})
        self.assertEqual(code, 1, said)
        self.assertRegex(said, r"(?m)^Tests/test_timer\.lua:3: hides it\n    an error reached the game: lost$")

    def test_silence_is_never_a_pass(self):
        code, said = self.run_in({
            "Tests/test_empty.lua": "-- nothing\n",
            "Tests/test_forgot_main.py": GOOD_PY,
            "Tests/test_leaves.py": "import os\nos._exit(0)\n",
            "Tests/test_raises.py": "import unittest\nraise ValueError('at the start')\n"})
        self.assertEqual(code, 1, said)
        self.assertIn("Tests/test_empty.lua: (the whole file)\n    it holds no test", said)
        self.assertIn("Tests/test_forgot_main.py: (the whole file)\n    the process ended with code 0 and no result", said)
        self.assertIn("Tests/test_leaves.py: (the whole file)", said)
        self.assertRegex(said, r"(?s)\nTests/test_raises\.py:2: .*ValueError: at the start")
        self.assertIn("0 passed, 4 failed, in 4 files", said)
        code, said = self.run_in({"Tests/other.lua": GOOD})
        self.assertEqual(code, 2, said)

    def test_a_file_that_never_ends_is_stopped(self):
        code, said = self.run_in({"Tests/test_loop.lua": 'it("never ends", function() while true do end end)\n',
                                  "Tests/test_good.lua": GOOD}, "--stall", "8")
        self.assertEqual(code, 1, said)
        self.assertIn("no word for 8 seconds: it was stopped", said)
        self.assertIn("1 passed, 1 failed, in 2 files", said)

    def test_the_files_run_together_and_apart(self):
        # Two that wait for each other: they end only when they run at the same time.
        wait = ("import os, time, unittest\nHERE = os.path.dirname(os.path.abspath(__file__))\n\n\nclass A(unittest.TestCase):\n"
                "    def test_meets(self):\n        open(os.path.join(HERE, 'MINE'), 'w').close()\n        end = time.time() + 20\n"
                "        while not os.path.exists(os.path.join(HERE, 'OTHER')):\n            self.assertLess(time.time(), end)\n"
                "            time.sleep(0.05)\n" + END_PY)
        code, said = self.run_in({"Tests/test_one.py": wait.replace("MINE", "1").replace("OTHER", "2"),
                                  "Tests/test_two.py": wait.replace("MINE", "2").replace("OTHER", "1")}, "--jobs", "2")
        self.assertEqual(code, 0, said)
        code, said = self.run_in({"Tests/test_one.lua": 'Kept = 1\nit("a", function() string.kept = 1 end)\n',
                                  "Tests/test_two.lua": 'it("b", function() isNil(_G.Kept) isNil(rawget(string, "kept")) end)\n'}, "--jobs", "1")
        self.assertEqual(code, 0, said)

    def test_a_long_file_is_divided_by_class_and_loses_no_test(self):
        # First and Second wait for each other, so they pass only in two processes; Third takes its tests from Base, which has none to run.
        head = "import os, time, unittest\nHERE = os.path.dirname(os.path.abspath(__file__))\n"
        meet = ("\n\nclass {}(unittest.TestCase):\n    def test_meets(self):\n        print('words of the test')\n"
                "        open(os.path.join(HERE, '{}'), 'w').close()\n        end = time.time() + 20\n"
                "        while not os.path.exists(os.path.join(HERE, '{}')):\n            self.assertLess(time.time(), end)\n"
                "            time.sleep(0.05)\n")
        many = "".join(f"\n    def test_{i}(self):\n        self.assertNotEqual({i}, WRONG)\n" for i in range(20))
        text = (head + "WRONG = 7\n" + meet.format("First", 1, 2) + meet.format("Second", 2, 1) + "\n\nclass Base:" + many
                + "\n\nclass Third(Base, unittest.TestCase):\n    pass\n" + END_PY)
        for options in ([], ["-v"]):
            code, said = self.run_in({"Tests/test_long.py": text}, "--jobs", "2", *options)
            self.assertEqual(code, 1, said)
            self.assertIn("21 passed, 1 failed, in 1 files", said)
            self.assertRegex(said, r"(?m)^Tests/test_long\.py:\d+: test_7 \(__main__\.\w+\.test_7\)\n    AssertionError: 7 == 7$")
        self.assertIn("test_meets (__main__.Second.test_meets)", said)
        # One that ends before its time is not lost among the others.
        code, said = self.run_in({"Tests/test_long.py": text.replace("'words of the test'", "os._exit(0)").replace("= 7", "= 99")})
        self.assertIn("(the class First)\n    the process ended with code 0 and no result", said)
        self.assertIn("20 passed, 2 failed, in 1 files", said)

    def test_a_long_file_stays_whole_when_it_says_so_or_does_not_load(self):
        many = "".join(f"\n    def test_{i}(self):\n        KEPT.append({i})\n" for i in range(20))
        text = ("import unittest\nKEPT = []\n\n\nclass A(unittest.TestCase):" + many
                + "\n\nclass B(unittest.TestCase):\n    def test_kept(self):\n        self.assertEqual(len(KEPT), 20)\n" + END_PY)
        self.assertIn("20 passed, 1 failed", self.run_in({"Tests/test_long.py": text})[1])
        for words in ("# run_tests: whole\n", "def setUpModule():\n    pass\n\n\n"):
            self.assertIn("21 passed, 0 failed", self.run_in({"Tests/test_long.py": words + text})[1])
        code, said = self.run_in({"Tests/test_long.py": text.replace("KEPT = []", "KEPT = nothing")})
        self.assertEqual(code, 1)
        self.assertRegex(said, r"(?s)\nTests/test_long\.py:2: \(the whole file\).*NameError")

    def test_a_file_in_lua_in_parts_runs_each_test_once(self):
        # `ran` is kept by a process from one test to the next: each group finds it at nothing only in a process of its own.
        head = "-- run_tests: parts 3\nlocal ran = 0\n"
        loose = 'it("loose", function() end)\n'
        groups = "".join(f'describe("g{i}", function()\n\tit("alone", function() ran = ran + 1 eq(ran, 1) end)\nend)\n' for i in range(3))
        nested = 'describe("g3", function()\n\tdescribe("in", function() it("fails", function() fail("here") end) end)\nend)\n'
        code, said = self.run_in({"Tests/test_parts.lua": head + loose + groups + nested}, "--jobs", "2", "-v")
        self.assertEqual(code, 1, said)
        for name in ("loose", "g0 > alone", "g1 > alone", "g2 > alone"):
            self.assertEqual(said.count(f"        {name}\n"), 1, said)
        self.assertEqual(said.count(": g3 > in > fails\n"), 1, said)
        self.assertIn("4 passed, 1 failed, in 1 files", said)
        code, said = self.run_in({"Tests/test_parts.lua": head + groups}, "g1 >")   # the other parts have nothing to run
        self.assertEqual(code, 0, said)
        self.assertIn("1 passed, 0 failed, in 1 files", said)

    def test_a_file_in_parts_that_does_not_load_or_holds_nothing_fails_once(self):
        for text, words in (("-- run_tests: parts 3\nx(\n", "(the file does not load)"), ("-- run_tests: parts 3\n", "it holds no test")):
            code, said = self.run_in({"Tests/test_parts.lua": text})
            self.assertEqual(code, 1, said)
            self.assertEqual(said.count(words), 1, said)
            self.assertIn("0 passed, 1 failed, in 1 files", said)

    def test_a_part_that_never_ends_is_stopped_and_the_others_are_counted(self):
        text = ('-- run_tests: parts 2\ndescribe("a", function() it("ends", function() end) end)\n'
                'describe("b", function() it("never", function() while true do end end) end)\n')
        code, said = self.run_in({"Tests/test_parts.lua": text}, "--stall", "8")
        self.assertEqual(code, 1, said)
        self.assertIn("(part 2 of 2)\n    no word for 8 seconds: it was stopped", said)
        self.assertIn("1 passed, 1 failed, in 1 files", said)

    def test_the_filter(self):
        files = {"Tests/test_one.lua": 'describe("Group", function()\n' + GOOD + 'it("other", function() end)\nend)\n',
                 "Tests/test_two.py": GOOD_PY + END_PY}
        code, said = self.run_in(files, "group > PASSES", "-v")
        self.assertEqual(code, 0, said)
        self.assertIn("        Group > passes\n", said)
        self.assertIn("1 passed, 0 failed, in 1 files", said)
        self.assertIn("1 passed, 0 failed, in 1 files", self.run_in(files, "test_good")[1])
        code, said = self.run_in(files, "no such test")
        self.assertEqual(code, 1)
        self.assertIn("no test matches 'no such test'", said)

    def test_a_skipped_test_is_not_a_passed_one(self):
        text = (GOOD_PY + "\n    def test_left(self):\n        self.skipTest('no Pillow here')\n"
                + "\n    @unittest.skip('not on this computer')\n    def test_never(self):\n        pass\n"
                + "\n    def test_parts(self):\n        for i in (1, 2):\n            with self.subTest(i=i):\n"
                + "                self.skipTest('a part')\n" + END_PY)
        for arguments in ((), ("-v",)):
            code, said = self.run_in({"Tests/test_skips.py": text}, *arguments)
            self.assertEqual(code, 0, said)
            self.assertIn("1 passed, 0 failed, 3 skipped, in 1 files", said)
            self.assertRegex(said, r"(?m)^Tests/test_skips\.py: __main__\.A\.test_left\n    no Pillow here$")
            self.assertRegex(said, r"(?m)^Tests/test_skips\.py: __main__\.A\.test_never\n    not on this computer$")
            self.assertNotRegex(said, r"(?m)^        test_(left|never)")

    def test_what_is_all_skipped_is_shown_and_is_not_a_pass(self):
        text = ("import unittest\n\n\nclass A(unittest.TestCase):\n    @classmethod\n    def setUpClass(cls):\n"
                "        raise unittest.SkipTest('no game')\n\n    def test_one(self):\n        pass\n" + END_PY)
        code, said = self.run_in({"Tests/test_class.py": text})
        self.assertEqual(code, 1, said)
        self.assertRegex(said, r"(?m)^skip  Tests/test_class\.py  0 passed, 1 skipped")
        self.assertIn("    no game", said)
        self.assertNotIn("it holds no test", said)
        self.assertEqual(self.run_in({"Tests/test_class.py": text, "Tests/test_good.py": GOOD_PY + END_PY})[0], 0)

    def test_a_skip_in_lua(self):
        code, said = self.run_in({"Tests/test_skip.lua": (
            'it("passes", function() end)\n'
            'it("is left", function()\n\tskip("no game here")\n\tfail("it went on")\nend)\n'
            'describe("Group", function()\n\tbefore_boot(function() skip("no client") end)\n'
            '\tit("never starts", function() fail("it went on") end)\nend)\n'
            'it("catches its skip", function() pcall(skip, "caught") end)\n')}, "-v")
        self.assertEqual(code, 0, said)
        self.assertIn("1 passed, 0 failed, 3 skipped, in 1 files", said)
        for name, reason in (("is left", "no game here"), ("Group > never starts", "no client"), ("catches its skip", "caught")):
            self.assertIn(f"Tests/test_skip.lua: {name}\n    {reason}\n", said)
            self.assertNotIn(f"        {name}\n", said)

    def test_a_skip_never_turns_a_failure_green(self):
        code, said = self.run_in({"Tests/test_skip.lua": (
            'it("no reason", function() skip() end)\n'
            'it("an empty reason", function() skip("  ") end)\n'
            'it("after an error", function()\n\tC_Timer.After(0, function() error("lost") end)\n\tMock.NextFrame()\n'
            '\tskip("too late")\nend)\n'
            'it("fails after a caught skip", function() pcall(skip, "x"); eq(1, 2) end)\n'
            'it("an error with the words of a skip", function() error("skip: later") end)\n')})
        self.assertEqual(code, 1, said)
        self.assertIn("0 passed, 5 failed, in 1 files", said)
        self.assertEqual(said.count("skip: a reason is required"), 2)
        self.assertRegex(said, r"after an error\n    an error reached the game: lost")
        code, said = self.run_in({"Tests/test_top.lua": 'skip("all of it")\n'})
        self.assertEqual(code, 1, said)
        self.assertIn("skip: only inside a test or before_boot", said)

    def test_skips_of_a_divided_file_are_counted(self):
        skip = "    def test_{}(self):\n        self.skipTest('later')\n\n"
        text = ("import unittest\n\n\nclass A(unittest.TestCase):\n" + "".join(skip.format(i) for i in range(10))
                + "\nclass B(unittest.TestCase):\n" + "".join(f"    def test_{i}(self):\n        pass\n\n" for i in range(12))
                + "\n" + "@unittest.skip('all of C')\nclass C(unittest.TestCase):\n    def test_c(self):\n        pass\n" + END_PY)
        code, said = self.run_in({"Tests/test_long.py": text}, "--jobs", "2")
        self.assertEqual(code, 0, said)
        self.assertIn("12 passed, 0 failed, 11 skipped, in 1 files", said)

    def test_the_repository_is_found_from_the_folder(self):
        self.assertIn("1 passed", self.run_in({"Tests/test_one.lua": GOOD}, root_by="cwd")[1])

    def test_wrong_options(self):
        for arguments in (["--jobs", "0"], ["--jobs"], ["--what"]):
            self.assertEqual(self.run_in({"Tests/test_one.lua": GOOD}, *arguments)[0], 2)


if __name__ == "__main__":
    unittest.main()
