# Media

Fonts, icons and shapes. Every file has its source, its author and its licence written here, and the licence text next to it, **before** it
enters. What a tool draws names the tool. A file whose origin is not known does not enter.

An addon asks for them through [UI/Media.lua](../UI/Media.lua), by name, never by path.

| Folder | What | On disk | Compressed |
|---|---|---|---|
| `Fonts/` | Outfit (Regular, Medium, SemiBold), JetBrains Mono (Regular, Medium), Orbitron Bold, Atkinson Hyperlegible Next (Regular, Medium, SemiBold), Roboto Condensed (Regular, Medium) | 0.5 MB | 0.25 MB |
| `Icons/` | the 282 icons, their filled forms, the twelve call signs and the shapes under seven signs, in two sheets | 10.5 MB | 0.45 MB |
| `Shapes/` | the pieces cut in nine for each radius, the discs and their edges for what is round, the shadow and two glows, three shapes of the points of a chart, what fades under a line, and the quarters of a ring | 0.9 MB | 0.05 MB |
| `Alphabets/` | Noto Sans for Latin, Greek and Cyrillic, Korean, two Chinese and Japanese. **An addon may leave it out** | 9.1 MB | 5.0 MB |

Each addon has its own copy: **20.6 MB** on disk and about 5.7 MB to download with the other alphabets, **11.5 MB** and about 0.73 MB without
them. Without them, almost all is the two icon sheets, which are not compressed (the format the addons have proven in the game) and are
mostly empty, so they weigh little in a download. Before K3.16 (the 42 icons and the two families the owner chose) they were 15.1 MB and 5.6 MB,
6.0 MB and 0.56 MB without the other alphabets. The compressed weight is that of a zip.

## The other alphabets in an addon

The [`.pkgmeta`](../.pkgmeta) of the kit leaves `Alphabets/` out of the zip. An addon that wants it names the folder as one more external, at
the same tag, and gives its place in `ns.KitSettings.alphabets`:

```yaml
externals:
  <AddonFolder>/Libs/AzerothKitAlphabets:
    url: https://github.com/Finland6738/azeroth-kit
    tag: v1.0.0
    path: Media/Alphabets
```

Tried on 2026-12-27 with the packager (`release.sh` v2.7.0) and local copies in place of GitHub: that external holds the five fonts and their
licences, and the copy of the whole kit does not ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).

## Making them again

```
python -X utf8 tools/make_fonts.py
python -X utf8 tools/make_icons.py
python -X utf8 tools/make_shapes.py
```

The same sources give the same bytes, with Pillow 12.3.0 and fontTools 4.68.0: `Tests/test_media.py` and `Tests/test_media_alphabets.py`
check it. The sources are pinned by commit and SHA-256 in [tools/media_sources.py](../tools/media_sources.py), downloaded once from GitHub
into `tools/.cache/` (never committed):

| Source | Commit |
|---|---|
| [google/fonts](https://github.com/google/fonts) | `968634d4d33dfa242e85beec3f738fbe5db237c4` |
| [google/material-design-icons](https://github.com/google/material-design-icons) | `10ecc14790612ca8fd164e3f4ffe9c16fc50d5b7` |
| [theleagueof/orbitron](https://github.com/theleagueof/orbitron) | `13e6a5222aa6818d81c9acd27edd701a2d744152` |

## What was taken from the addons

The tools and the drawings start from those of the owner's addons, all GPL-3.0. Their history was checked on 2026-12-27: the only author of
each file is the owner (Finland6738), with Claude models as co-authors.

| Here | From |
|---|---|
| `tools/make_fonts.py` | `tools/make_fonts.py` of Azeroth Unspoken, `tools/make_script_fonts.py` of Azeroth Accord. The five Noto files are byte for byte those of Accord |
| `tools/make_icons.py` | `tools/make_icons.py` of Azeroth Accord; which names are filled, also from Azeroth Unspoken and Azeroth Prestige |
| `tools/own_glyphs.py` | `tools/make_media.py` of Azeroth Threatwarden; the dragon from `tools/make_icons.py` of Accord. `near_ghost` and the signs of the bars are new |
| `tools/make_shapes.py` | `tools/make_media.py` of Azeroth Accord. The shadow, the glows, the circle and the shapes of radius 28 are byte for byte those of Accord |

Logos, badges, emblems and effects of the addons stay out, and so does anything of Blizzard's.

**The signs of the bars** (`rare`, `pvp`, `ruler`, and all that begins with `loss_`, `guard_` and `mark_`) are drawn for the kit, by its owner with a Claude model, from shapes written as numbers in `tools/own_glyphs.py`. The idea of saying these things with a
sign comes from other games, League of Legends first; no drawing of theirs was copied, traced or used as a source.

## To know before using them

- **Atkinson Hyperlegible Next** (the font `readable`) has no `µ Ŋ ŋ Ō ō Ŗ ŗ Ŭ ŭ ← ↑ → ↓`, **Roboto Condensed** (tables in the size
  `sm`) no `← ↑ → ↓ ▲ ▼`: a text with one of them is written in the usual font. The digits of Atkinson have no single width, so numbers stay in JetBrains Mono; those of Roboto Condensed have one.
- **Orbitron** has no `ø č ł ő ű Ğ ğ İ ş Ș ț Ț · « »`, arrows or triangles: a title with one of them is written in `text-strong` (Polish,
  Czech, Hungarian, Turkish and Romanian among others). Its licence does not let the file be cut or filled in. **Outfit** has no `▲ ▼`:
  use an icon.
- **Which letters each font draws** is in `UI/LetterData.lua`, made from the files by `tools/make_letters.py` and compared with them by a test. The theme engine asks it for every text, and gives
  [a name in another alphabet](../docs/look.md#a-name-in-any-alphabet) its font. After a change of a font, run the tool again.
- **Icons.** The sheet of 24 px cells serves up to 28 pixels of the screen, the other above. A cell is the square of the symbol; an empty
  line is between two cells. Each sheet is twice as high as wide: 430 cells of 800 are used. Above 48 pixels of the screen (an icon of 24 points at 150 % on a 1440p screen,
  say) the large sheet is stretched and looks softer: a third sheet, 8 MB more, was not made.
- **Shapes.** White with an alpha channel, cut in nine with the margin of `UI/MediaData.lua`, in pixels of the file. On a thing smaller than its file, in points, the client draws the
  whole picture smaller, corners and lines too ([facts](../docs/client-facts.md), G13). So the file of a radius is as small as its corners let it be (16 pixels for 4 and 8, 32 for
  12 and 16, 64 for 28) and is right on what is at least as large; and what is round, half its height, has a disc that shrinks with it (`disc_16`, `disc_32`, `circle`) and an edge for each
  height (`round_14` to `round_48`, 2 points wide in `round2_`), whose line is 1 point wide on that height. A new height of a round thing is one more number in `HEIGHTS` of the tool and in `heights` of the data.
- **`mark_diamond`, `mark_triangle` and `mark_star`** (32 pixels, not cut) are the points of a line of a chart besides the circle and the square.
- **`fade`** (32 pixels, not cut) is white and weaker towards its lower edge: the area of a chart that fades. Each corner of a piece shows the row of its own height.
- **`slice_0` to `slice_80`** (128 pixels, not cut) are a quarter of a ring, for the round charts and the half ring of a goal: the number is the hole, in hundredths of the radius, and 0 has none. The centre is 6 pixels
  from the left and from the lower edge and the radius is 106, so there is room around every edge, and a piece can go a little past it. Two edges are straight and two round, each soft over one pixel. A new hole is one more number
  in `SLICE` of the tool and in `slices` of the data.
- The gallery has two shapes of its own, `before_fill.tga` and `before_ring.tga`: those of radius 16 as they were until 2026-12-29, drawn by the same tool, for a step that compares them.
- Not seen in the game: the fonts, the icons and the shapes on the screen; the two families of K3.16, and the sheets twice as high.

## Fonts

| File | Source | Author | Licence | SHA-256 |
|---|---|---|---|---|
| `Fonts/Outfit-Regular.ttf` | `ofl/outfit` of google/fonts: an instance of one weight, cut to Latin | The Outfit Project Authors | OFL 1.1 | `9f9de5a419be0eb4f8cf9e551104c4a2e0c30c21e6e81f1afc272d35451164b4` |
| `Fonts/Outfit-Medium.ttf` | `ofl/outfit` of google/fonts: an instance of one weight, cut to Latin | The Outfit Project Authors | OFL 1.1 | `0a9a1b88eca567fcea5d5cb4900224761e3f9ce64cd9f6634725a08089884614` |
| `Fonts/Outfit-SemiBold.ttf` | `ofl/outfit` of google/fonts: an instance of one weight, cut to Latin | The Outfit Project Authors | OFL 1.1 | `e79a3d487048fc324b560d97b3ff046c45798c4dca5d93680a190c4c5824e4d3` |
| `Fonts/Outfit-OFL.txt` | its `OFL.txt` | The Outfit Project Authors | the licence | `c676351bf8576b9aba743cd5eaa8c0e7ee0d51f805d720447b4df4ddb6a2e416` |
| `Fonts/JetBrainsMono-Regular.ttf` | `ofl/jetbrainsmono` of google/fonts: an instance of one weight, cut to Latin | The JetBrains Mono Project Authors | OFL 1.1 | `088af848798badf54e00bf4fe742102b27c8ab7eeee7ade3a5bc52ffa0bc8d80` |
| `Fonts/JetBrainsMono-Medium.ttf` | `ofl/jetbrainsmono` of google/fonts: an instance of one weight, cut to Latin | The JetBrains Mono Project Authors | OFL 1.1 | `6dc9e2ef32a8d362e77fe670651c48b836d0eae201bf5c560c6176bed5b21571` |
| `Fonts/JetBrainsMono-OFL.txt` | its `OFL.txt` | The JetBrains Mono Project Authors | the licence | `b2fe5e8987594e9ffd1d2ca52a2f5d73eb8335243893c5d6254b5ad69269591d` |
| `Fonts/Orbitron-Bold.ttf` | `Orbitron Bold.ttf` of theleagueof/orbitron, whole and unmodified | Matt McInerney | OFL 1.1, the name *Orbitron* reserved | `ed4acd72c6ef9ff4d1a2558ba72f2b85b411830a8aa2eb59f1c20b3a1127990c` |
| `Fonts/Orbitron-OFL.txt` | its `Open Font License.markdown` | Matt McInerney | the licence | `e0dcb396bc35a553c0d7bd8e471434444834f2d3afe91cf40aab1dffe6a75ac1` |
| `Fonts/AtkinsonHyperlegibleNext-Regular.ttf` | `ofl/atkinsonhyperlegiblenext` of google/fonts: an instance of one weight, cut to Latin | The Atkinson Hyperlegible Next Project Authors | OFL 1.1 | `74117b4621d1066bc414802692e894e5ece5171e2a0748410de497805ff38b68` |
| `Fonts/AtkinsonHyperlegibleNext-Medium.ttf` | `ofl/atkinsonhyperlegiblenext` of google/fonts: an instance of one weight, cut to Latin | The Atkinson Hyperlegible Next Project Authors | OFL 1.1 | `dd84bffeb95a666769280e35bafa52ec1b99d528c3db6aef075a913523be6911` |
| `Fonts/AtkinsonHyperlegibleNext-SemiBold.ttf` | `ofl/atkinsonhyperlegiblenext` of google/fonts: an instance of one weight, cut to Latin | The Atkinson Hyperlegible Next Project Authors | OFL 1.1 | `d5674a79c6b4406dfe3d34be125517365e032007912de00b27279b845cccfd3d` |
| `Fonts/AtkinsonHyperlegibleNext-OFL.txt` | its `OFL.txt` | The Atkinson Hyperlegible Next Project Authors | the licence | `aca6a428580965d2297d1b718042dd427c2a9443ece3b0d02d758e161e0c4030` |
| `Fonts/RobotoCondensed-Regular.ttf` | `ofl/robotocondensed` of google/fonts: an instance of one weight, cut to Latin | The Roboto Project Authors | OFL 1.1 | `bafe3c58cd647dbb18644373f4fc59e38d3a846a42ded40a680d487f02a473b5` |
| `Fonts/RobotoCondensed-Medium.ttf` | `ofl/robotocondensed` of google/fonts: an instance of one weight, cut to Latin | The Roboto Project Authors | OFL 1.1 | `70535f871a1385edede07c68c89f2ccd7faebdd16b0997e19b20eb18cee8ad45` |
| `Fonts/RobotoCondensed-OFL.txt` | its `OFL.txt` | The Roboto Project Authors | the licence | `0e4cc6ece88573545be2ed25835363662a6182ba4a4c1b5c8feda52add30e8a6` |

## The other alphabets

| File | Source | Author | Licence | SHA-256 |
|---|---|---|---|---|
| `Alphabets/NotoSans-Regular.ttf` | `ofl/notosans` of google/fonts: the weight 400, cut | The Noto Project Authors | OFL 1.1 | `12157164e1365ce6767baeefc80a18fcb90d772b5f467ccd3c64a14daa4e893c` |
| `Alphabets/NotoSans-OFL.txt` | its `OFL.txt` | The Noto Project Authors | the licence | `cee9892f9f0cc8fe882c9e9537ee6a89621d86ee7ceaf70b02e2b2b1c25c061a` |
| `Alphabets/NotoSansKR-Regular.ttf` | `ofl/notosanskr` of google/fonts: the weight 400, cut | Adobe | OFL 1.1, the name *Source* reserved and not used | `3b06c89f3451177ba4d377c38adc4e4de7ad24574b20ccdb9c7fbcd6675ef666` |
| `Alphabets/NotoSansKR-OFL.txt` | its `OFL.txt` | Adobe | the licence | `1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9` |
| `Alphabets/NotoSansSC-Regular.ttf` | `ofl/notosanssc` of google/fonts: the weight 400, cut | Adobe | OFL 1.1, the name *Source* reserved and not used | `2bbcd81b406408711eed16d9c26bf2e9442e2c64cdb0b8ffdf65b05ef5892eac` |
| `Alphabets/NotoSansSC-OFL.txt` | its `OFL.txt` | Adobe | the licence | `1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9` |
| `Alphabets/NotoSansTC-Regular.ttf` | `ofl/notosanstc` of google/fonts: the weight 400, cut | Adobe | OFL 1.1, the name *Source* reserved and not used | `23c3a3634006a661f0b2ea9d029e3e293125e14cfbc84ebb930e557e72b842a8` |
| `Alphabets/NotoSansTC-OFL.txt` | its `OFL.txt` | Adobe | the licence | `1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9` |
| `Alphabets/NotoSansJP-Regular.ttf` | `ofl/notosansjp` of google/fonts: the weight 400, cut | Adobe | OFL 1.1, the name *Source* reserved and not used | `1e48ed1f83b15d6829a07c8dca660f320793f8b375fab9ca80f1a0c8c9fd1280` |
| `Alphabets/NotoSansJP-OFL.txt` | its `OFL.txt` | Adobe | the licence | `1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9` |

## Icons

| File | Source | Author | Licence | SHA-256 |
|---|---|---|---|---|
| `Icons/icons_24.tga` | Material Symbols Rounded, `variablefont/` of google/material-design-icons, and `tools/own_glyphs.py`, drawn by `tools/make_icons.py` | Google; Finland6738 (own drawings) | Apache 2.0; GPL-3.0 (own drawings) | `0177ea22bb650e12a9d91b1aff870b758d859595a53be5b8851542d7a4b8751f` |
| `Icons/icons_48.tga` | Material Symbols Rounded, `variablefont/` of google/material-design-icons, and `tools/own_glyphs.py`, drawn by `tools/make_icons.py` | Google; Finland6738 (own drawings) | Apache 2.0; GPL-3.0 (own drawings) | `3dfa80d4e9908bac4912b1603dc2a4279ea9fa04f9d61ca5d52269cc64f92af6` |
| `Icons/MaterialSymbols-LICENSE.txt` | `LICENSE` of google/material-design-icons | Google | the licence | `58d1e17ffe5109a7ae296caafcadfdbe6a7d176f0bc4ab01e12a689b0499d8bd` |

## Shapes

| File | Source | Author | Licence | SHA-256 |
|---|---|---|---|---|
| `Shapes/circle.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `f9e70a65a4c2e623a7f3bd03c1caea1ed94b5c3dbb04c2151fe3f2f0b43b272e` |
| `Shapes/disc_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `aa2e623b9fd474215241ae6f6c1de205215cb96a72a23a9af3ed494b0ca7a02d` |
| `Shapes/disc_32.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e023bd1d9e77d8905657d9cf57281cefde0bd72a3dedb9fb8743a8303dafe187` |
| `Shapes/fade.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `c9f6ee7d15c81ff999eae7867de1d04e56e3b465af738371587b1641f01053b1` |
| `Shapes/fill_12.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `a72fbe6e297af67654dec0a92fd82708a323079dc2ea3bc68fe9ff6c59f6c5a3` |
| `Shapes/fill_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e023bd1d9e77d8905657d9cf57281cefde0bd72a3dedb9fb8743a8303dafe187` |
| `Shapes/fill_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `0c2a585872d1e532a745323b2d22965ae5dbd3ac2b7757ebb121bb48579f4e0d` |
| `Shapes/fill_4.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e420692e980335f7e9ad4a7d436e39262781ec7d47deca04a1697d7daebf320d` |
| `Shapes/fill_8.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `aa2e623b9fd474215241ae6f6c1de205215cb96a72a23a9af3ed494b0ca7a02d` |
| `Shapes/glow_l.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `fa812f9181625f3aa78c48153dec6cc5543df5c9bfa09088d67ec2fbf375b0a5` |
| `Shapes/glow_s.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `b59bdf620388f101b816b11ca31cef71e7ab33a55ebcfc7006bbaafeff347d79` |
| `Shapes/mark_diamond.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `6ebf8c946c2cff86fdef84b3c48801969dbb935a05f1cab415026c3af4405c6f` |
| `Shapes/mark_star.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e81fab5c57f74345e45f4d64d604e465c9da6847d9f2d80df8ac40eddcf71fb1` |
| `Shapes/mark_triangle.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `80dffd8826f4424be40a95340cbae97a912a73a45dd48412b10da5321221537b` |
| `Shapes/ring2_12.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e033a19e8a371e3a9032d6b4dd3ae4c02692553a2aa93f23c8444b03d282c497` |
| `Shapes/ring2_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `4afd398a806e50d89de4d7fa925db51c1ad1e611080354be07a573c0e9da51e8` |
| `Shapes/ring2_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `9239349079c30ce8655ff43782e6af9d77ca3f5a37b189eef00fd4b690742eae` |
| `Shapes/ring2_4.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `33dfa916635673e98ffc2b163a9478ccf6714e0931fa3ec5ff22e88f19665d1a` |
| `Shapes/ring2_8.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `d24e81a7a07ed0be96b56b4491f0aafa7a5ab4234a734dc885579f9072c3f125` |
| `Shapes/ring_12.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `0c946c8ce0018e074cbe406ca34a47991649bdfc2137535c169f9f785da0bdf1` |
| `Shapes/ring_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `2b07cb2b7ecc1f2dd3157e6ea32697ce1d863db1d41d7eb9faf802529315419c` |
| `Shapes/ring_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `02e0e8a9f72058e16ed5ed1c495aa3b1e2e7599b3664cea568884a9b9f406fa0` |
| `Shapes/ring_4.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `9a34f693caac08043ee17194c1d8fc8b057e10d5932a70ae1059fd7c549fb9ef` |
| `Shapes/ring_8.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `967dfc7dd2258c1fc23b2d50fb91e6787380a6a61b17c8e194ee72ef78b5e7d5` |
| `Shapes/round2_14.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `105d80e9cab5e5b189f9e7dadd826fc3f4abd21542156c3a96a242d9b8694925` |
| `Shapes/round2_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `eefbd367be4055f68e8d58410a7e0440e5b5ed6a7fe4f43b9b8a587f6115a040` |
| `Shapes/round2_18.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `03d0e225988cf409227f14e00ab18885aaf6d47cbb276dddb68e1b94afca573b` |
| `Shapes/round2_20.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `58a1420a9245fd08e294f8fb06dba5e9089cb23be75973e50f876e5672be54df` |
| `Shapes/round2_22.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `38f00a6a6c9ac60cd16a1043bb354bffd3f5c7978d6f7cc88a37dd8aa3ac18db` |
| `Shapes/round2_24.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `ff0c663a9bf9551a19800e8a9d7d84f4372f5726ce1b61275acf9e61eefa233b` |
| `Shapes/round2_26.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `56f870f05299a67fdea4b81edec03e56255d0e63690f4069189ea766926ce715` |
| `Shapes/round2_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `5865e45d09468ce5e337bd00ac1fc814b0f546b6ced8ecd7139ead230ae0ce5e` |
| `Shapes/round2_32.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `483556a9e8991047529f439d5469681fbcfa02ab020445bb6ad5d430556f0091` |
| `Shapes/round2_40.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `12582df7ef9bad0c982907ab20cff862542a603a929111a13bfc68fdbab226e5` |
| `Shapes/round2_48.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `7b9ce54b9ee1b78fe4868cd2285dd503e2cb49991b334277ed111d86bdf7f11e` |
| `Shapes/round_14.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `adadd6c7c89a734c190f33f5cd1429dda812bfef3fc541cafb43b9938858de17` |
| `Shapes/round_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `4afd398a806e50d89de4d7fa925db51c1ad1e611080354be07a573c0e9da51e8` |
| `Shapes/round_18.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `bff1ae7f36186429767c98b616cb003a09fcc4cf2e1158e1c1985439d1dd622a` |
| `Shapes/round_20.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `2a272d97a89e6c5fbcb8db65fa485089c225d511bbab87274598ecbc86f816cb` |
| `Shapes/round_22.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e5441f6e9217c4e135c6c5820f3534847f124d5d1b341f878bfc526ca4af655f` |
| `Shapes/round_24.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e5441f6e9217c4e135c6c5820f3534847f124d5d1b341f878bfc526ca4af655f` |
| `Shapes/round_26.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `3592be60469d95540166d35567c8b5dfbc805335dc5b1298477d26969fc5d595` |
| `Shapes/round_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `3592be60469d95540166d35567c8b5dfbc805335dc5b1298477d26969fc5d595` |
| `Shapes/round_32.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `24e13d13c37d75abd8655fcaa4cfdd00b18e96c0bb8cd64baad8b5305b55eac3` |
| `Shapes/round_40.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `18c0ab9795ad1f138bac0e3c9e8a36ac48f5bf13f2c4b194494f6b74852b0f53` |
| `Shapes/round_48.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `694be1bf709792cf96470a66b1125e9cb9df29125f9b59618562986838887cc9` |
| `Shapes/shadow.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `862e3ac88055e2a480d896e9890bd8f53e890f49fece6ab14d3176e24b0603bc` |
| `Shapes/slice_0.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `aec27284c30721b2e96dfdfbbf69e9a421dc8349cf5cf8ebf6243f6b03bf4815` |
| `Shapes/slice_45.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `638f5652d914f92492e471467279e906d9a9dcc6ae7d04054280363d75502c6e` |
| `Shapes/slice_65.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `46f19ff40d1a08b6ca8b01ebe256988af671b886db22554d37841028f0e6d658` |
| `Shapes/slice_72.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `f0e1326e6a0adb0337ac6761408a56815fbba7293501a2fee6e767656f5e769b` |
| `Shapes/slice_80.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `346ee64421bb7df5a5d1ff909c16ad7bd709a6bfbaac2f3b8d6b6f514fdf0243` |
