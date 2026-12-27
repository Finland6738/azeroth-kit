"""The fonts of the other alphabets are made again with the same bytes. Apart from test_media.py because it takes minutes: the runner
gives it a process of its own.

  python -X utf8 Tests/test_media_alphabets.py

It needs fontTools and the sources in tools/.cache/ (see tools/README.md); without one of them it is skipped, and the line says why.
"""
import unittest

import test_media

make_fonts, media_sources = test_media.make_fonts, test_media.media_sources


class Alphabets(unittest.TestCase):
    skip = test_media.Rebuild.skip
    rebuild = test_media.Rebuild.rebuild

    def test_the_fonts_of_the_other_alphabets(self):
        self.rebuild("fontTools", lambda: make_fonts.files(list(make_fonts.ALPHABET_FAMILIES), media_sources.CACHE, False))


if __name__ == "__main__":
    unittest.main()
