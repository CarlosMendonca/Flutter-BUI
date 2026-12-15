<h1 align="center">flutter_bui_panels</h1>

<p align="center">
  A 100% native Dart and Flutter port of <a href="https://bui.preetham.top/panels">BUI Panels</a> for fractal dockable split trees, tabbed panes, floating windows, and spatial camera workspaces.<br>
  Built on <code>flutter_bui</code> with drag-and-drop docking, declarative markup, and schema-v1 JSON layout persistence—zero C/C++ FFI.
</p>

<p align="center">
  <a href="https://pub.dev/packages/flutter_bui_panels"><img src="https://img.shields.io/pub/v/flutter_bui_panels.svg" alt="pub package"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml"><img src="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml/badge.svg" alt="Flutter Test CI"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_panels/LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue.svg" alt="License: GPL-3.0-or-later"></a>
</p>

<p align="center">
  <a href="https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_panels/">Docs</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#light-and-dark-mode">Light &amp; Dark</a> ·
  <a href="#credits">Credits</a> ·
  <a href="#licenses">Licenses</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_panels/docs/static/images/demo-dark.webp">
  <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_panels/docs/static/images/demo-light.webp" alt="flutter_bui_panels showcase demo app">
</picture>

> **Experimental port:** This project is an experimental port of upstream [BUI](https://github.com/ppmpreetham/BUI) created with Gemini models and comes with no guarantees or warranties.

## Quick start

```bash
flutter pub add flutter_bui flutter_bui_panels
```

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

void main() {
  runApp(
    BuiApp(
      title: 'BUI Panels',
      theme: BuiThemeData.dark(),
      home: BuiPanelWorkspace.declarative(
        children: <BuiPanelLayoutElement>[
          BuiPanelRow(
            weights: const <double>[1.0, 3.0],
            children: <BuiPanelLayoutElement>[
              BuiPanelPane(
                id: 'left',
                views: <BuiPanelView>[
                  BuiPanelView(
                    id: 'files',
                    title: 'Files',
                    icon: BuiIcons.fileFolder,
                    child: const Center(child: Text('Project Files')),
                  ),
                ],
              ),
              BuiPanelStage(
                child: BuiPanelPane(
                  id: 'docs',
                  views: <BuiPanelView>[
                    BuiPanelView(
                      id: 'main.dart',
                      title: 'main.dart',
                      icon: BuiIcons.fileText,
                      child: const Center(child: Text('Editor')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
```

Read the full layout model, drag-and-drop docking, spatial navigation, and JSON persistence guides in the **[flutter_bui_panels documentation](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_panels/)** or explore the 4-preset **[example workbench](https://github.com/CarlosMendonca/Flutter-BUI/tree/main/flutter-bui/packages/flutter_bui_panels/example)**.

## Light and dark mode

`BuiPanelWorkspace` resolves tab bars, split dividers, floating chrome, drop-zone previews, and menus automatically from `BuiScope.themeOf(context)` via `BuiPanelPalette.of(context)` in both Blender 5.x Dark (`BuiThemeData.dark()`) and Light (`BuiThemeData.light()`) themes.

<table>
  <tr>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_panels/docs/static/images/demo-dark.webp" alt="flutter_bui_panels Blender Dark theme">
      <br>
      <sub><b>Blender Dark</b> (<code>BuiThemeData.dark()</code>)</sub>
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_panels/docs/static/images/demo-light.webp" alt="flutter_bui_panels Blender Light theme">
      <br>
      <sub><b>Blender Light</b> (<code>BuiThemeData.light()</code>)</sub>
    </td>
  </tr>
</table>

Switch themes dynamically on the enclosing `BuiApp` or `BuiScope`:

```dart
BuiApp(
  theme: isDark ? BuiThemeData.dark() : BuiThemeData.light(),
  home: BuiPanelWorkspace(controller: controller),
)
```

## Good to know

- **Zero symbol collisions with `flutter_bui`**: The declarative tabbed container is named `BuiPanelPane` (distinct from `flutter_bui`'s collapsible `BuiPanel` inspector section), so both packages import side by side with zero `hide` clauses.
- **Imperative or declarative APIs**: Drive workspaces programmatically via `BuiPanelWorkspaceController`, `BuiLayoutBuilder`, and `BuiViewRules`, or compose widget trees directly with `BuiPanelWorkspace.declarative(...)`.
- **Divider gestures & spatial navigation**: Hold `Shift` while dragging split dividers to snap to quarters/thirds (`25%`, `33.3%`, `50%`, `66.7%`, `75%`), double-click dividers to equalize, and switch between `BuiNavigationMode.docked`, `BuiNavigationMode.free` (pan/zoom/marquee framing), and Overview mode with rebindable `BuiPanelsKeymap`.
- **JSON persistence & zero FFI**: Bidirectional schema-v1 `layout.json` serialization via `BuiMemoryLayoutPersistence` and `BuiFileLayoutPersistence` with 100% native Dart/Flutter rendering across desktop, web, and mobile.
- **Experimental Gemini port**: This project is strictly an experiment in using Gemini models to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with no guarantees or warranties.
- **Best-effort contributions**: Pull requests may be accepted on a best-effort basis; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models (see [CONTRIBUTING.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).

## Credits

`flutter_bui_panels` is an experimental port created using Gemini models to bring **[BUI Panels](https://bui.preetham.top/panels)** (`addons/bui-panels` in **[BUI](https://github.com/ppmpreetham/BUI)**) by Preetham ([bui.preetham.top](https://bui.preetham.top)) to 100% native Dart and Flutter, inspired by Blender's UI design, `zopra-panels` (GPUI-PANEL), and [Trellis](https://trellisui.com/). It comes with no guarantees or warranties; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models.

This project is an independent open-source implementation and is not affiliated with, endorsed by, or sponsored by the Blender Foundation. "Blender" is a registered trademark of the Blender Foundation.

## Licenses

| Component | License | Reference |
| --- | --- | --- |
| `flutter_bui_panels` | GPL-3.0-or-later | [LICENSE](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_panels/LICENSE) |
| `flutter_bui` & upstream BUI integration | GPL-2.0-or-later / GPL-3.0-or-later | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_panels/THIRD_PARTY_NOTICES.md) |
| Upstream `bui-panels` architecture & `zopra-panels` lineage | MIT | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_panels/THIRD_PARTY_NOTICES.md) |
| `collection`, `meta`, Flutter SDK (direct dependencies) | BSD-3-Clause | [pub.dev](https://pub.dev/) |
