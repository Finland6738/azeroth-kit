# Media

Fonts, icons and shapes. Every file has its source, its author and its licence written here, and the licence text next to it, **before** it
enters. What a tool draws names the tool. A file whose origin is not known does not enter.

An addon asks for them through [UI/Media.lua](../UI/Media.lua), by name, never by path.

| Folder | What | On disk | Compressed |
|---|---|---|---|
| `Fonts/` | Outfit (Regular, Medium, SemiBold), JetBrains Mono (Regular, Medium), Orbitron Bold, Atkinson Hyperlegible Next (Regular, Medium, SemiBold), Roboto Condensed (Regular, Medium) | 0.5 MB | 0.25 MB |
| `Icons/` | the 280 icons, their filled forms, the twelve call signs and the shapes under seven signs, in two sheets | 10.5 MB | 0.45 MB |
| `Shapes/` | the pieces cut in nine for each radius, the circle, the shadow and two glows | 0.4 MB | 0.03 MB |
| `Alphabets/` | Noto Sans for Latin, Greek and Cyrillic, Korean, two Chinese and Japanese. **An addon may leave it out** | 9.1 MB | 5.0 MB |

Each addon has its own copy: **20.5 MB** on disk and about 5.7 MB to download with the other alphabets, **11.4 MB** and about 0.73 MB without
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
    tag: v0.3.0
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
| `tools/make_shapes.py` | `tools/make_media.py` of Azeroth Accord. The shadow, the glows, the circle and the shapes of radius 16 and 28 are byte for byte those of Accord |

Logos, badges, emblems and effects of the addons stay out, and so does anything of Blizzard's.

**The signs of the bars** (`rare`, `pvp`, `ruler`, and all that begins with `loss_`, `guard_` and `mark_`) are drawn for the kit, by its owner with a Claude model, from shapes written as numbers in `tools/own_glyphs.py`. The idea of saying these things with a
sign comes from other games, League of Legends first; no drawing of theirs was copied, traced or used as a source.

## To know before using them

- **Atkinson Hyperlegible Next** (the font `readable`) has no `µ Ŋ ŋ Ō ō Ŗ ŗ Ŭ ŭ ← ↑ → ↓`, **Roboto Condensed** (tables in the size
  `sm`) no `← ↑ → ↓ ▲ ▼`: a text with one of them is written in the usual font (`lacks` of `UI/MediaData.lua`, which a test compares with
  the files). The digits of Atkinson have no single width, so numbers stay in JetBrains Mono; those of Roboto Condensed have one.
- **Orbitron** has no `ø č ł ő ű Ğ ğ İ ş Ș ț Ț · « »`, arrows or triangles: a title with one of them is written in `text-strong` (Polish,
  Czech, Hungarian, Turkish and Romanian among others). The theme engine does it: what the font draws is the list `letters` of `UI/MediaData.lua`, which a test compares
  with the file. Its licence does not let the file be cut or filled in. **Outfit** has no `▲ ▼`:
  use an icon.
- **Icons.** The sheet of 24 px cells serves up to 28 pixels of the screen, the other above. A cell is the square of the symbol; an empty
  line is between two cells. Each sheet is twice as high as wide: 430 cells of 800 are used. Above 48 pixels of the screen (an icon of 24 points at 150 % on a 1440p screen,
  say) the large sheet is stretched and looks softer: a third sheet, 8 MB more, was not made.
- **Shapes.** White with an alpha channel, cut in nine with the margin of `UI/MediaData.lua`, in pixels of the file.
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
| `Icons/icons_24.tga` | Material Symbols Rounded, `variablefont/` of google/material-design-icons, and `tools/own_glyphs.py`, drawn by `tools/make_icons.py` | Google; Finland6738 (own drawings) | Apache 2.0; GPL-3.0 (own drawings) | `b12f323a253944c6ab91e353da34b5fe073732c36501aeaecb6abe5e41c0eb5e` |
| `Icons/icons_48.tga` | Material Symbols Rounded, `variablefont/` of google/material-design-icons, and `tools/own_glyphs.py`, drawn by `tools/make_icons.py` | Google; Finland6738 (own drawings) | Apache 2.0; GPL-3.0 (own drawings) | `c8a656426fa9d862a8a645b7ccaaee0418a8278374f48fa1729955152671c547` |
| `Icons/MaterialSymbols-LICENSE.txt` | `LICENSE` of google/material-design-icons | Google | the licence | `58d1e17ffe5109a7ae296caafcadfdbe6a7d176f0bc4ab01e12a689b0499d8bd` |

## Shapes

| File | Source | Author | Licence | SHA-256 |
|---|---|---|---|---|
| `Shapes/circle.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `f9e70a65a4c2e623a7f3bd03c1caea1ed94b5c3dbb04c2151fe3f2f0b43b272e` |
| `Shapes/fill_10.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `5aa480ddcb43311758aaeb8f3aeb1d68d310dc0fd326fc54661e2088a2f1709c` |
| `Shapes/fill_12.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `a72fbe6e297af67654dec0a92fd82708a323079dc2ea3bc68fe9ff6c59f6c5a3` |
| `Shapes/fill_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `48982b4a333dba0d9925e07b29e9d40ab11d1a3e5d37b031773265f2d3cb7d02` |
| `Shapes/fill_20.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `b0fadc5cae429da38e3f1a8083f34841b8b0eb63dc3a525d8ee7bc85686620fc` |
| `Shapes/fill_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `0c2a585872d1e532a745323b2d22965ae5dbd3ac2b7757ebb121bb48579f4e0d` |
| `Shapes/fill_4.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `a7a50d7c8cf2ba3dc91fa4c6acdff3d72c1c922a3e6f352d3d54739249728900` |
| `Shapes/fill_7.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `9e8488ea469ab19f1abf410492afcd036fb1b2cb2e6b7fe74b90d30cb0edbd0a` |
| `Shapes/fill_8.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `ca0bf2103899d67d165894b7af7b938cc9d7afb4583800858fd9bc5b2c8f2967` |
| `Shapes/fill_9.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `f8ac343b78c9ff3edd464907fa292b0c60578befee97dcd6239e613efb6dee9f` |
| `Shapes/glow_l.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `fa812f9181625f3aa78c48153dec6cc5543df5c9bfa09088d67ec2fbf375b0a5` |
| `Shapes/glow_s.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `b59bdf620388f101b816b11ca31cef71e7ab33a55ebcfc7006bbaafeff347d79` |
| `Shapes/ring2_10.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `0fba86770015ad894f7a2b3ec06a3fa518d4f08bb7af618b5683746d38709f63` |
| `Shapes/ring2_12.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e033a19e8a371e3a9032d6b4dd3ae4c02692553a2aa93f23c8444b03d282c497` |
| `Shapes/ring2_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `3e7f49f7f359fc836e7f80bba050b27775dc4b7067a7c55cbc63b8b7682f78d5` |
| `Shapes/ring2_20.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `2ef1bc02102bc6be7e0f6230ac4c514b2c8a5983333feac45dd6adab3bcf2523` |
| `Shapes/ring2_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `9239349079c30ce8655ff43782e6af9d77ca3f5a37b189eef00fd4b690742eae` |
| `Shapes/ring2_4.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `b20207bf038d9cbfc4f9290614927e03504a0480e929c38891ba0dc46bd8b1db` |
| `Shapes/ring2_7.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `e25b55d8ce9b6f6643671c490fa983d9d8eb57681d129b77ca5d69b111899b7b` |
| `Shapes/ring2_8.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `333eb9d6fab149cd5503d4b6640c75bf12a94eef39e60462acb9c52a62200d23` |
| `Shapes/ring2_9.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `4616a24fc20aa3d5416214ee8c4de4a01f07373c52e2de28ec52d1c5f165ed91` |
| `Shapes/ring_10.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `7cfb2afd3ecb643c6b8e366a6e06001cf8a2ef2ed925c78f6f1dd3c09cfef662` |
| `Shapes/ring_12.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `0c946c8ce0018e074cbe406ca34a47991649bdfc2137535c169f9f785da0bdf1` |
| `Shapes/ring_16.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `00e9a712596c8d74469cf7402c7e1493420638f9f521fcb7cc4159e7ded5c74a` |
| `Shapes/ring_20.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `7960078f18cf2876990d0bb45b68e40fc912069166f4e4f17b68aa484283b7a5` |
| `Shapes/ring_28.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `02e0e8a9f72058e16ed5ed1c495aa3b1e2e7599b3664cea568884a9b9f406fa0` |
| `Shapes/ring_4.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `8d81b201af2adac999ac3aad258d60c270f9e658e1253e33baf51deda2355b67` |
| `Shapes/ring_7.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `b65c13516e5e8909aef14cb529907b2c8bfb123dbb4455704a4725ab75b1aae4` |
| `Shapes/ring_8.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `cb1809026604a5bb7b5ca3037f869815e60aae00b09e4a938d6fdd79ed32d865` |
| `Shapes/ring_9.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `6b10e7357225092d88d6f00546eb1ea246c2ec2ed5f23d11df88744295d9fb67` |
| `Shapes/shadow.tga` | drawn by `tools/make_shapes.py` | Finland6738 | GPL-3.0 | `862e3ac88055e2a480d896e9890bd8f53e890f49fece6ab14d3176e24b0603bc` |
