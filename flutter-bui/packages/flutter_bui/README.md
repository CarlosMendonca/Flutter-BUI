<h1 align="center">flutter_bui</h1>

<p align="center">
  A 100% native Dart and Flutter port of <a href="https://bui.preetham.top">BUI</a> (Blender's standalone UI toolkit) with 45+ high-density widgets, 787 vector icons, inline math evaluation, and full accessibility.<br>
  Zero <code>libbui</code> C/C++ FFI runtime dependencies across Linux, macOS, Windows, Web, Android, and iOS.
</p>

<p align="center">
  <a href="https://pub.dev/packages/flutter_bui"><img src="https://img.shields.io/pub/v/flutter_bui.svg" alt="pub package"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml"><img src="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml/badge.svg" alt="Flutter Test CI"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui/LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue.svg" alt="License: GPL-3.0-or-later"></a>
</p>

<p align="center">
  <a href="https://carlosmendonca.github.io/Flutter-BUI/flutter_bui/">Docs</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#light-and-dark-mode">Light &amp; Dark</a> ·
  <a href="#credits">Credits</a> ·
  <a href="#licenses">Licenses</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-dark.webp">
  <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-light.webp" alt="flutter_bui showcase demo app">
</picture>

> **Experimental port:** `flutter_bui` is an experimental port of upstream [BUI](https://github.com/ppmpreetham/BUI) created with Gemini models and comes with no guarantees or warranties. See [Good to know](#good-to-know) and [Credits](#credits) for details.

## Quick start

```bash
flutter pub add flutter_bui
```

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

void main() => runApp(const MaterialInspectorApp());

class MaterialInspectorApp extends StatefulWidget {
  const MaterialInspectorApp({super.key});

  @override
  State<MaterialInspectorApp> createState() => _MaterialInspectorAppState();
}

class _MaterialInspectorAppState extends State<MaterialInspectorApp> {
  double _roughness = 0.35;
  bool _denoise = true;

  @override
  Widget build(BuildContext context) {
    return BuiApp(
      title: 'Material Inspector',
      theme: BuiThemeData.dark(),
      home: Padding(
        padding: const EdgeInsets.all(12),
        child: BuiPanel(
          title: 'Surface',
          children: <Widget>[
            BuiNumberSlider(
              label: 'Roughness',
              value: _roughness,
              min: 0.0,
              max: 1.0,
              onChanged: (v) => setState(() => _roughness = v),
            ),
            BuiCheckbox(
              label: 'Viewport Denoising',
              value: _denoise,
              onChanged: (v) => setState(() => _denoise = v),
            ),
          ],
        ),
      ),
    );
  }
}
```

Explore the full widget catalog, micro-interactions, and dual `components.dart` exports in the **[flutter_bui documentation](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui/)** or inspect all 18 recreated upstream BUI apps in the **[example showcase](https://github.com/CarlosMendonca/Flutter-BUI/tree/main/flutter-bui/packages/flutter_bui/example)**.

Companion packages: **[flutter_bui_charts](https://pub.dev/packages/flutter_bui_charts)** (80 charts & 4 dashboards), **[flutter_bui_panels](https://pub.dev/packages/flutter_bui_panels)** (dockable split trees & spatial camera workspaces), and **[flutter_bui_media](https://pub.dev/packages/flutter_bui_media)** (SwiftPM-native `video_player` playback & native OS file dialogs).

## Light and dark mode

`flutter_bui` ships verbatim Blender 5.x Dark (`BuiThemeData.dark()`) and Light (`BuiThemeData.light()`) presets extracted from upstream `kit_theme_presets.c`, covering all 20 `BuiWidgetColors` sets, workspace chrome colors, 3-layer roundbox emboss shading, and 4-corner layout stitching.

<table>
  <tr>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-dark.webp" alt="flutter_bui Blender Dark theme">
      <br>
      <sub><b>Blender Dark</b> (<code>BuiThemeData.dark()</code>)</sub>
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui/docs/static/images/demo-light.webp" alt="flutter_bui Blender Light theme">
      <br>
      <sub><b>Blender Light</b> (<code>BuiThemeData.light()</code>)</sub>
    </td>
  </tr>
</table>

Switch themes dynamically on `BuiApp` (or any nested `BuiScope`):

```dart
BuiApp(
  theme: isDark ? BuiThemeData.dark() : BuiThemeData.light(),
  scale: 1.0,
  home: const MyWorkspace(),
)
```

## Good to know

- **Zero `libbui` C/C++ FFI**: All widgets, themes, layout stitching, 787 vector icons, inline math evaluator (`BuiExprEvaluator`), and fuzzy search (`BuiStringSearch`) are 100% pure Dart. Only desktop cursor warping (`BuiPointerLockDelegate`) uses `dart:ffi` (`user32.dll`, `CoreGraphics`, `libX11`), falling back cleanly on Wayland, Web, mobile, and tests—or pass a custom delegate to `BuiScope`.
- **Dual barrel exports**: Prefer `package:flutter_bui/flutter_bui.dart` (`Bui*`-prefixed classes) when mixing with `package:flutter/widgets.dart` or `material.dart`, or alias `import 'package:flutter_bui/components.dart' as bui;` to use unprefixed upstream BUI names without clashes.
- **Desktop focus & touch ergonomics**: Defaults to `BuiFocusMode.blenderClassic` (hover shortcuts and text-field `Tab`). Pass `focusMode: BuiFocusMode.fullAccessible` for full-widget `Tab` traversal and focus rings (auto-enabled with screen readers), and pair `BuiTouchConfig` with `scale: 1.15`–`1.25` on touch devices.
- **In-window scope & safe filesystem defaults**: The Eyedropper samples `BuiScope`'s `RepaintBoundary` (Flutter content inside the window), popups clamp inside Flutter's `Overlay`, and `BuiFileBrowser` defaults to `BuiMemoryFileSystemProvider` (pass `BuiLocalFileSystemProvider` with `sandboxRoot` for host disk access).
- **100% CocoaPods-free macOS SwiftPM & App Sandbox**: All four packages and Apple example runners use Swift Package Manager (`MACOSX_DEPLOYMENT_TARGET = 12.0`) with zero CocoaPods dependencies. Add `files.user-selected.read-write` / `network.client` entitlements (or disable `com.apple.security.app-sandbox` outside the Mac App Store) for host disk/network access or TCC cursor warping, and launch macOS runs from a local GUI session.
- **GPLv3 copyleft**: `flutter_bui` is licensed under `GPL-3.0-or-later` matching upstream BUI and Blender—distribute derivative applications under a GPLv3-compatible license or restrict usage to internal tooling.
- **Experimental port**: This project is strictly an experiment in using Gemini models to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with no guarantees or warranties.
- **Best-effort contributions**: Pull requests may be accepted on a best-effort basis; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models (see [CONTRIBUTING.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).

## Credits

`flutter_bui` is an experimental port created using Gemini models to bring **[BUI](https://github.com/ppmpreetham/BUI)** by Preetham ([bui.preetham.top](https://bui.preetham.top)) to 100% native Dart and Flutter, inspired by Blender's user interface design, rendering math, theme tables, and icon set. It comes with no guarantees or warranties; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models.

This project is an independent open-source implementation and is not affiliated with, endorsed by, or sponsored by the Blender Foundation. "Blender" is a registered trademark of the Blender Foundation.

## Licenses

| Component | License | Reference |
| --- | --- | --- |
| `flutter_bui` | GPL-3.0-or-later | [LICENSE](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui/LICENSE) |
| Upstream BUI & Blender UI design, themes, icons, evaluator & search | GPL-2.0-or-later / GPL-3.0-or-later | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui/THIRD_PARTY_NOTICES.md) |
| Bundled `InterVariable.ttf` font | SIL OFL 1.1 | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui/THIRD_PARTY_NOTICES.md) |
| `flutter_svg` (direct dependency) | MIT | [pub.dev/packages/flutter_svg](https://pub.dev/packages/flutter_svg) |
| `collection`, `ffi`, `meta`, `path`, `vector_graphics`, Flutter SDK | BSD-3-Clause | [pub.dev](https://pub.dev/) |
