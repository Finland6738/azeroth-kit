# Tests

The tests of the kit itself. They run on the owner's computer, never on GitHub.

| File | What it tests | Command |
|---|---|---|
| `test_check_docs.py` | the documentation check | `python -X utf8 Tests/test_check_docs.py` |
| `test_catalogue.py` | each of the 955 names of the catalogue has one place in one family, and the page says the same | `python -X utf8 Tests/test_catalogue.py` |
| `test_kit.py` | the entry point, on a copy of the addon in `example_addon/`, with archives made by the test, without the network | `python -X utf8 Tests/test_kit.py` |
| `test_look.py` | the data of the look: every token in every theme and palette, contrast, colours for colour blindness, sizes, and that `docs/look.md` and ADR 0004 say the same. It needs the package `lupa` | `python -X utf8 Tests/test_look.py` |
