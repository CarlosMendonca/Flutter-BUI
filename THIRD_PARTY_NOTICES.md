# Third-Party Notices

`flutter_bui`, `flutter_bui_media`, `flutter_bui_charts`, and
`flutter_bui_panels` are 100% native Dart/Flutter ports of **BUI** (Blender's
standalone user interface toolkit), **BUI Charts**, and **BUI Panels**, and are
licensed under the **GNU General Public License, version 3 or later** (see
[`LICENSE`](LICENSE)), matching upstream BUI and the parts of Blender
(`GPL-2.0-or-later` / `GPL-3.0-or-later`) from which their visual design,
widget algorithms, theme presets, and vector icon set are derived.

This project is not affiliated with, endorsed by, or sponsored by the Blender
Foundation.

## Bundled Assets & Derived Components

| Asset / Component | Source | License |
| --- | --- | --- |
| Upstream BUI & Blender UI widget design, theme tables (`kit_theme_presets.c`), vector & SVG icons (`kit_icons_svg.c`, `kit_icons_data.c`), expression grammar (`expr_pylike_eval.cc`), and fuzzy string search (`string_search.cc`) | Blender Foundation / BUI (`https://blender.org`, `https://github.com/ppmpreetham/BUI`, `https://bui.preetham.top`) | GPL-2.0-or-later / GPL-3.0-or-later (see `LICENSE`) |
| Inter Variable Font (`flutter-bui/packages/flutter_bui/assets/fonts/InterVariable.ttf`) | Rasmus Andersson & The Inter Project Authors (`https://rsms.me/inter`, `https://github.com/rsms/inter`) | SIL Open Font License 1.1 (copied in full below) |
| `bui-charts` chart architecture, scale/axis/scene algorithms, and example specifications (`addons/bui-charts`) | Preetham Pemmasani / BUI (`https://github.com/ppmpreetham/BUI/tree/main/addons/bui-charts`, `https://bui.preetham.top/charts`) | MIT OR Apache-2.0 (MIT notice copied below) |
| `bui-panels` layout model, JSON schema, spatial navigation, keymap, and workspace architecture (`addons/bui-panels`) | Preetham Pemmasani / BUI (`https://github.com/ppmpreetham/BUI/tree/main/addons/bui-panels`, `https://bui.preetham.top/panels`) | MIT (copied in full below) |
| `zopra-panels` (GPUI-PANEL) & Trellis fractal dockable workspace lineage | Upstream lineage noted in `BUI/addons/bui-panels/README.md` (`https://trellisui.com/`) | MIT / Upstream conceptual lineage |
| Catppuccin color palettes (Mocha & Latte series/theme palettes in `flutter_bui_charts`) | Catppuccin (`https://github.com/catppuccin/palette`) | MIT (copied in full below) |
| `d3-scale-chromatic` color schemes (38 sequential, diverging & cyclical palettes in `flutter_bui_charts`) | Mike Bostock / Observable, Inc. (`https://github.com/d3/d3-scale-chromatic`) | ISC (copied in full below) |

## Package-Level Notices

Each publishable package also ships its own `THIRD_PARTY_NOTICES.md` detailing package-specific assets and runtime dependencies:

- [`flutter-bui/packages/flutter_bui/THIRD_PARTY_NOTICES.md`](flutter-bui/packages/flutter_bui/THIRD_PARTY_NOTICES.md)
- [`flutter-bui/packages/flutter_bui_media/THIRD_PARTY_NOTICES.md`](flutter-bui/packages/flutter_bui_media/THIRD_PARTY_NOTICES.md) (includes runtime pub plugin attributions for `video_player`, `video_player_platform_interface`, `video_player_win`, and `file_selector`)
- [`flutter-bui/packages/flutter_bui_charts/THIRD_PARTY_NOTICES.md`](flutter-bui/packages/flutter_bui_charts/THIRD_PARTY_NOTICES.md)
- [`flutter-bui/packages/flutter_bui_panels/THIRD_PARTY_NOTICES.md`](flutter-bui/packages/flutter_bui_panels/THIRD_PARTY_NOTICES.md)

---

## Inter Font License (SIL Open Font License 1.1)

```text
Copyright 2020 The Inter Project Authors (https://github.com/rsms/inter)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://openfontlicense.org


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded,
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE.
```

---

## `bui-charts` License (MIT OR Apache-2.0) & `bui-panels` License (MIT)

```text
MIT License

Copyright (c) 2026 Preetham Pemmasani

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## Catppuccin Palette License (MIT)

```text
MIT License

Copyright (c) 2021 Catppuccin

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## `d3-scale-chromatic` License (ISC)

```text
Copyright 2010-2023 Mike Bostock
Copyright 2023 Observable, Inc.

Permission to use, copy, modify, and/or distribute this software for any purpose
with or without fee is hereby granted, provided that the above copyright notice
and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH
REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND
FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT,
INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS
OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF
THIS SOFTWARE.
```
