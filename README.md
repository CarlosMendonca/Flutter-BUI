<h1 align="center">Flutter-BUI</h1>

<p align="center">
  A 100% native Dart and Flutter port of <a href="https://bui.preetham.top">BUI</a> (Blender's standalone UI toolkit), <strong>BUI Charts</strong>, and <strong>BUI Panels</strong>.<br>
  Four publishable Flutter packages in a unified Dart Pub Workspace alongside the pinned upstream <code>BUI</code> reference submodule.
</p>

<p align="center">
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml"><img src="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml/badge.svg" alt="Flutter Test CI"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue.svg" alt="License: GPL-3.0-or-later"></a>
</p>

<p align="center">
  <a href="https://carlosmendonca.github.io/Flutter-BUI/">Docs Hub</a> ·
  <a href="#packages">Packages</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#contributing">Contributing</a> ·
  <a href="#license">License</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-dark.webp">
  <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-light.webp" alt="Flutter-BUI showcase demo app">
</picture>

> [!NOTE]
> **Experimental Port:** This project is strictly an experiment in using **Gemini models** to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with **no guarantees or warranties**. Pull requests and contributions may be accepted on a **best-effort basis**; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models. See [`CONTRIBUTING.md`](CONTRIBUTING.md) for details.

## Packages

| Package | Pub | Docs | Summary |
| --- | --- | --- | --- |
| [**`flutter_bui`**](flutter-bui/packages/flutter_bui/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui.svg)](https://pub.dev/packages/flutter_bui) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui/) | Core 45+ Blender 5.x desktop widgets, Dark/Light themes, 787 vector icons, inline math evaluator, fuzzy search, and full accessibility |
| [**`flutter_bui_charts`**](flutter-bui/packages/flutter_bui_charts/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui_charts.svg)](https://pub.dev/packages/flutter_bui_charts) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_charts/) | Native port of [BUI Charts](https://bui.preetham.top/charts): all 80 chart types (`7 Base` + `73 Derived`), 867 runnable examples, and 4 workspace dashboards |
| [**`flutter_bui_panels`**](flutter-bui/packages/flutter_bui_panels/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui_panels.svg)](https://pub.dev/packages/flutter_bui_panels) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_panels/) | Native port of [BUI Panels](https://bui.preetham.top/panels): fractal dockable split trees, tabbed panes, floating windows, spatial camera navigation, and JSON persistence |
| [**`flutter_bui_media`**](flutter-bui/packages/flutter_bui_media/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui_media.svg)](https://pub.dev/packages/flutter_bui_media) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_media/) | Optional companion package for SwiftPM-native `video_player` playback (with optional Windows/Linux backends and automatic procedural fallback) and `file_selector` native OS file dialogs |

### Repository Layout

| Path | Description |
| --- | --- |
| [`flutter-bui/`](flutter-bui/README.md) | Root Dart Pub Workspace (`flutter_bui_workspace`), 4 packages + 4 showcase apps, and upstream asset extractor (`tool/generate_from_bui.dart`) |
| `BUI/` | Git submodule pointing to upstream [`ppmpreetham/BUI`](https://github.com/ppmpreetham/BUI) used strictly as the C/C++/Python/Rust implementation & asset extraction reference (never linked at runtime) |

## Quick Start

### Development Environment (`mise` or NixOS)

Use either [`mise`](mise.toml) or a Nix development shell ([`devenv.nix`](devenv.nix) + [`devenv.yaml`](devenv.yaml), or [`flake.nix`](flake.nix)) to provision Flutter, Go, and Hugo (plus Linux desktop GTK 3, X11, and GStreamer dependencies on Linux):

```bash
# Option A: mise (macOS / Linux)
mise install

# Option B: NixOS / Nix with devenv (exposes `verify`, `test-all`, `docs-check`, `docs-stage`, `docs-serve`, `build-media-linux`)
devenv shell

# Option C: NixOS / Nix without devenv (uses flake.nix)
nix develop
```

```bash
# Clone including the upstream BUI reference submodule:
git clone --recurse-submodules https://github.com/CarlosMendonca/Flutter-BUI.git

# Resolve the Dart Pub Workspace and run static analysis & tests:
cd Flutter-BUI/flutter-bui
flutter pub get
dart analyze tool
(cd packages/flutter_bui && flutter analyze && flutter test)
(cd packages/flutter_bui/example && flutter analyze && flutter test)
(cd packages/flutter_bui_media && flutter analyze && flutter test)
(cd packages/flutter_bui_media/example && flutter analyze && flutter test)
(cd packages/flutter_bui_charts && flutter analyze && flutter test)
(cd packages/flutter_bui_charts/example && flutter analyze && flutter test)
(cd packages/flutter_bui_panels && flutter analyze && flutter test)
(cd packages/flutter_bui_panels/example && flutter analyze && flutter test)

# Launch the 18-app BUI widget showcase gallery on Linux desktop:
(cd packages/flutter_bui/example && flutter run -d linux)

# Launch the 80-chart / 867-example BUI Charts Showcase App on Linux desktop:
(cd packages/flutter_bui_charts/example && flutter run -d linux)

# Launch the BUI Panels Showcase App on Linux desktop:
(cd packages/flutter_bui_panels/example && flutter run -d linux)
```

## Commit Convention

All commits in this repository follow **[Conventional Commits 1.0.0](https://www.conventionalcommits.org/)**:

```text
<type>(<scope>): <concise imperative summary>

[optional body explaining motivation, behavior parity details, and trade-offs]
```

- **Types:** `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `build`, `chore`, `ci`
- **Common scopes:** `core`, `theme`, `painting`, `typography`, `icons`, `layout`, `numbers`, `text`, `choices`, `buttons`, `menus`, `color`, `curves`, `views`, `nodes`, `file-browser`, `media`, `charts`, `panels`, `virtualized`, `examples`, `workspace`, `submodule`, `deps`, `repo`

See [`AGENTS.md`](AGENTS.md) for engineering invariants and upstream `BUI` submodule synchronization rules.

## Contributing

Contributions may be accepted on a best-effort basis; maintenance, pull request reviews, testing, and triage are automated with the help of Gemini models. See [`CONTRIBUTING.md`](CONTRIBUTING.md) for experimental status expectations, pull request review workflow, and community guidelines.

## License

`flutter_bui`, `flutter_bui_charts`, `flutter_bui_panels`, and `flutter_bui_media` are licensed under **GPL-3.0-or-later** ([`LICENSE`](LICENSE)); bundled and derived third-party components (including the SIL OFL 1.1 `InterVariable.ttf` font, `bui-charts`, `bui-panels`, Catppuccin palettes, and `d3-scale-chromatic` color schemes) are attributed in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

## Disclaimer

This project is an independent open-source implementation and is not affiliated with, endorsed by, or sponsored by the Blender Foundation. "Blender" is a registered trademark of the Blender Foundation.
