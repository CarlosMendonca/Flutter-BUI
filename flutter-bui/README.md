<h1 align="center">flutter-bui Workspace</h1>

<p align="center">
  Monorepo Dart Pub Workspace (<code>flutter_bui_workspace</code>) hosting all four publishable Flutter-BUI packages and their runnable showcase applications.<br>
  Browse the unified documentation hub at <a href="https://carlosmendonca.github.io/Flutter-BUI/">carlosmendonca.github.io/Flutter-BUI</a>.
</p>

<p align="center">
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml"><img src="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml/badge.svg" alt="Flutter Test CI"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue.svg" alt="License: GPL-3.0-or-later"></a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-dark.webp">
  <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-light.webp" alt="flutter-bui showcase demo app">
</picture>

> [!NOTE]
> **Experimental Port:** This project is strictly an experiment in using **Gemini models** to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with **no guarantees or warranties**. Pull requests and contributions may be accepted on a **best-effort basis**; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models. See [`../CONTRIBUTING.md`](../CONTRIBUTING.md) for details.

## Publishable Packages

| Package | Pub | Docs | Example App | Description |
| --- | --- | --- | --- | --- |
| [**`flutter_bui`**](packages/flutter_bui/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui.svg)](https://pub.dev/packages/flutter_bui) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui/) | [`example/`](packages/flutter_bui/example/README.md) | Core 100% native Dart/Flutter port of Blender's BUI widget toolkit (45+ widgets, Dark/Light themes, 787 icons, accessibility) |
| [**`flutter_bui_charts`**](packages/flutter_bui_charts/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui_charts.svg)](https://pub.dev/packages/flutter_bui_charts) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_charts/) | [`example/`](packages/flutter_bui_charts/example/README.md) | 100% native Dart/Flutter port of BUI Charts (all 80 chart types, 867 runnable examples, 4 workspace dashboards) |
| [**`flutter_bui_panels`**](packages/flutter_bui_panels/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui_panels.svg)](https://pub.dev/packages/flutter_bui_panels) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_panels/) | [`example/`](packages/flutter_bui_panels/example/README.md) | 100% native Dart/Flutter port of BUI Panels (dockable split trees, stage, floating windows, drag-drop, free-camera navigation, JSON persistence) |
| [**`flutter_bui_media`**](packages/flutter_bui_media/README.md) | [![pub](https://img.shields.io/pub/v/flutter_bui_media.svg)](https://pub.dev/packages/flutter_bui_media) | [Docs](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_media/) | [`example/`](packages/flutter_bui_media/example/README.md) | Optional SwiftPM-native `video_player` hardware video (with optional Windows/Linux backends & procedural fallback) & `file_selector` native file-dialog companion package |

## Common Workspace Commands

Run from `flutter-bui/`:

```bash
# Resolve dependencies across all 8 workspace members
flutter pub get

# Regenerate font, theme presets & 787 precompiled icons from upstream ../BUI
dart run tool/generate_from_bui.dart ../BUI

# Analyze & test every workspace member
dart analyze tool
dart test tool/test
(cd packages/flutter_bui && flutter analyze && flutter test)
(cd packages/flutter_bui/example && flutter analyze && flutter test)
(cd packages/flutter_bui_media && flutter analyze && flutter test)
(cd packages/flutter_bui_media/example && flutter analyze && flutter test)
(cd packages/flutter_bui_charts && flutter analyze && flutter test)
(cd packages/flutter_bui_charts/example && flutter analyze && flutter test)
(cd packages/flutter_bui_panels && flutter analyze && flutter test)
(cd packages/flutter_bui_panels/example && flutter analyze && flutter test)
```

## License

All packages in this workspace are licensed under **GPL-3.0-or-later** (see [`../LICENSE`](../LICENSE) and [`packages/flutter_bui/LICENSE`](packages/flutter_bui/LICENSE)); bundled and derived third-party components (including `InterVariable.ttf` under **SIL OFL 1.1**, `bui-charts`, `bui-panels`, Catppuccin palettes, and `d3-scale-chromatic` color schemes) are attributed in [`../THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md).

## Disclaimer

This project is an independent open-source implementation and is not affiliated with, endorsed by, or sponsored by the Blender Foundation. "Blender" is a registered trademark of the Blender Foundation.
