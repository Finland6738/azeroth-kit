# Tools

| File | What it does |
|---|---|
| `check_docs.py` | links, indexes, privacy, line endings, identity of the commits: `python -I -X utf8 tools/check_docs.py` |
| `local.example.ini` | copy it to `local.ini` (never committed) for the folder of the game and the names to look for |

Every other tool comes with milestone K1. A tool has a test of its own and no name of an addon in its code: what differs is read from the `kit.toml` of
the addon ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).
