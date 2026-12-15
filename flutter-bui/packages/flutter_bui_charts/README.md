<h1 align="center">flutter_bui_charts</h1>

<p align="center">
  A 100% native Dart and Flutter port of <a href="https://bui.preetham.top/charts">BUI Charts</a> with all 80 chart types, 867 runnable examples, and 4 multi-panel workspace dashboards.<br>
  Built on <code>flutter_bui</code> with Blender Dark/Light themes, scientific palettes, interactive zoom/pan, and full accessibility—zero C/C++ FFI.
</p>

<p align="center">
  <a href="https://pub.dev/packages/flutter_bui_charts"><img src="https://img.shields.io/pub/v/flutter_bui_charts.svg" alt="pub package"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml"><img src="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml/badge.svg" alt="Flutter Test CI"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_charts/LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue.svg" alt="License: GPL-3.0-or-later"></a>
</p>

<p align="center">
  <a href="https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_charts/">Docs</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#light-and-dark-mode">Light &amp; Dark</a> ·
  <a href="#credits">Credits</a> ·
  <a href="#licenses">Licenses</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_charts/docs/static/images/demo-dark.webp">
  <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_charts/docs/static/images/demo-light.webp" alt="flutter_bui_charts showcase demo app">
</picture>

> **Experimental port:** Built using Gemini models as an experimental native Dart/Flutter port of upstream [BUI](https://github.com/ppmpreetham/BUI). Provided as-is with no guarantees or warranties; contributions are reviewed on a best-effort basis ([CONTRIBUTING.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).

## Quick start

```bash
flutter pub add flutter_bui flutter_bui_charts
```

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

void main() {
  const samples = <(double, double, double)>[
    (1, 24, 18),
    (2, 31, 22),
    (3, 28, 25),
    (4, 42, 33),
    (5, 49, 39),
  ];

  runApp(
    BuiApp(
      title: 'Telemetry',
      theme: BuiThemeData.dark(),
      home: Padding(
        padding: const EdgeInsets.all(16),
        child: BuiTrend<(double, double, double)>(
          data: BuiDataset.list(samples),
          x: (row) => row.$1,
          lineWidth: 2.0,
          series: <BuiTrendSeriesSpec<(double, double, double)>>[
            BuiTrendSeriesSpec(name: 'Throughput', y: (row) => row.$2),
            BuiTrendSeriesSpec(name: 'Baseline', y: (row) => row.$3),
          ],
        ),
      ),
    ),
  );
}
```

Or preview any of the 80 registered chart heroes directly via `BuiChartRegistry.bySlug('time-series')!.buildHero(context)`.

Browse all 11 chart families, scales, palettes, and dashboards in the **[flutter_bui_charts documentation](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_charts/)** or explore the interactive **[80-chart showcase app](https://github.com/CarlosMendonca/Flutter-BUI/tree/main/flutter-bui/packages/flutter_bui_charts/example)**.

## Light and dark mode

Every chart automatically tracks `BuiScope.themeOf(context)` for Blender 5.x Dark (`BuiThemeData.dark()`) and Light (`BuiThemeData.light()`) chrome, pairing Catppuccin Mocha/Latte series cycling with 38 `d3-scale-chromatic` heatmap schemes that flip polarity cleanly across light and dark backgrounds.

<table>
  <tr>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_charts/docs/static/images/demo-dark.webp" alt="flutter_bui_charts Blender Dark theme">
      <br>
      <sub><b>Blender Dark</b> (<code>BuiThemeData.dark()</code>)</sub>
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_charts/docs/static/images/demo-light.webp" alt="flutter_bui_charts Blender Light theme">
      <br>
      <sub><b>Blender Light</b> (<code>BuiThemeData.light()</code>)</sub>
    </td>
  </tr>
</table>

Switch themes globally through `BuiApp` (or override chart palettes via `BuiChartTheme`):

```dart
BuiApp(
  theme: isDark ? BuiThemeData.dark() : BuiThemeData.light(),
  home: Builder(
    builder: (context) =>
        BuiChartRegistry.bySlug('time-series')!.buildHero(context),
  ),
)
```

## Good to know

- **Zero symbol collisions with `flutter_bui`**: Chart `#9` is exported as `BuiHistogramChart` (distinct from `flutter_bui`'s `BuiHistogram` image scope) and chart `#15` models as `BuiNodeGraphNode` / `BuiNodeGraphEdge` (distinct from `BuiGraphNode`), so both packages import side by side with zero `hide` clauses.
- **Complete 80-chart catalog**: Ships `7 Base` + `73 Derived` charts across 11 families (*Core*, *Finance*, *Quality*, *Category*, *Distribution*, *Matrix*, *Diagram*, *Flow/Tree/Profile*, *Hybrid*, *Science*, and *Earth & Lab Science*), `867` seeded examples, and `4` multi-panel workspace dashboards in `BuiChartRegistry`.
- **Interactive controls & accessibility**: Supports hover focus dimming, single/multi crosshair popovers, legend click-to-isolate / `Ctrl+Click` multi-toggle, `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click zoom reset, `ArrowLeft`/`ArrowRight` keyboard stepping, and `Semantics` (`BuiSemanticMark`).
- **100% pure Dart/Flutter**: Zero C/C++ FFI or native library dependencies—works identically across Linux, macOS, Windows, Web, Android, and iOS.
- **Experimental port**: This project is strictly an experiment in using Gemini models to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with no guarantees or warranties.
- **Best-effort contributions**: Pull requests may be accepted on a best-effort basis; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models (see [CONTRIBUTING.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).

## Credits

`flutter_bui_charts` is an experimental port created using Gemini models to bring **[BUI Charts](https://bui.preetham.top/charts)** (`addons/bui-charts` in **[BUI](https://github.com/ppmpreetham/BUI)**) by Preetham ([bui.preetham.top](https://bui.preetham.top)) to 100% native Dart and Flutter, inspired by Blender's UI design and incorporating [Catppuccin](https://github.com/catppuccin/palette) and [`d3-scale-chromatic`](https://github.com/d3/d3-scale-chromatic) color palettes. It comes with no guarantees or warranties; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models.

This project is an independent open-source implementation and is not affiliated with, endorsed by, or sponsored by the Blender Foundation. "Blender" is a registered trademark of the Blender Foundation.

## Licenses

| Component | License | Reference |
| --- | --- | --- |
| `flutter_bui_charts` | GPL-3.0-or-later | [LICENSE](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_charts/LICENSE) |
| `flutter_bui` & upstream BUI integration | GPL-2.0-or-later / GPL-3.0-or-later | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_charts/THIRD_PARTY_NOTICES.md) |
| Upstream `bui-charts` architecture & example specs | MIT OR Apache-2.0 | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_charts/THIRD_PARTY_NOTICES.md) |
| Catppuccin color palettes (Mocha & Latte) | MIT | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_charts/THIRD_PARTY_NOTICES.md) |
| `d3-scale-chromatic` color schemes | ISC | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_charts/THIRD_PARTY_NOTICES.md) |
| `collection`, `meta`, Flutter SDK (direct dependencies) | BSD-3-Clause | [pub.dev](https://pub.dev/) |
