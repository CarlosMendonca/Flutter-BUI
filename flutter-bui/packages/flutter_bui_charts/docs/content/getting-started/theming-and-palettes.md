---
title: "Theming & Palettes"
weight: 20
description: "Blender 5.x Dark/Light frame synchronization, Catppuccin series palettes, 38 d3-scale-chromatic ramps, and custom JSON chart themes."
---

Every chart in `flutter_bui_charts` resolves its surface chrome, typography, gridlines, and series colors automatically via `BuiChartTheme.of(context)`.

## Automatic Dark & Light Mode

Switching `BuiApp(theme: ...)` between `BuiThemeData.dark()` and `BuiThemeData.light()` updates:

- **Frame chrome (`BuiChartFrameColors`)**: Canvas background, axes, gridlines, muted labels, hover focus highlights, and Blender popover tooltips.
- **Series palette (`BuiChartColors`)**: Bundled **Catppuccin Mocha** (dark mode) and **Catppuccin Latte** (light mode) series cycling colors, plus **11 built-in theme gradient LUTs** (`BuiChartScheme`, e.g., `greenYellowRed`, `blueYellowRed`, `blues`).
- **Heatmap & scientific ramps (`BuiHeatmapScheme`)**: All **38 `d3-scale-chromatic` schemes** (e.g., `viridis`, `inferno`, `spectral`, `turbo`) via `BuiHeatmapColor.scheme(...)` automatically orient polarity cleanly on both dark and light surfaces.

## Custom Subtree Palettes with `BuiChartThemeScope`

Wrap any subtree in `BuiChartThemeScope` to override series palettes or parse an upstream BUI Charts JSON theme definition (`BuiChartThemeData.parseJson`):

{{< flutter-preview route="/primitive/bui-chart-theme-scope?variant=0" height="360px" title="BuiChartThemeScope Live Palette Switcher" >}}
```dart
final customTheme = BuiChartThemeData.parseJson('''
{
  "themes": [
    {
      "mode": "dark",
      "palette": ["#38bdf8", "#fbbf24", "#34d399", "#f472b6", "#a78bfa"],
      "fallback": "#64748b",
      "hover": "#38bdf8",
      "good": "#34d399",
      "bad": "#fb7185"
    },
    {
      "mode": "light",
      "palette": ["#0284c7", "#d97706", "#059669", "#db2777", "#7c3aed"],
      "fallback": "#64748b",
      "hover": "#0284c7",
      "good": "#059669",
      "bad": "#e11d48"
    }
  ]
}
''');

BuiChartThemeScope(
  data: customTheme,
  child: myChartWidget,
);
```
{{< /flutter-preview >}}

## Color Ramps, Heatmap Schemes & Thresholds

`flutter_bui_charts` separates theme-aware gradient ramps (`BuiChartColorRamp` + `BuiChartScheme`), scientific heatmap scales (`BuiHeatmapColor` + `BuiHeatmapScheme`), and gauge/series alert thresholds (`BuiThresholds`):

| Constructor / Factory | Use Case |
| :--- | :--- |
| `BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed)` | Built-in theme gradient LUTs (`11` `BuiChartScheme` gradients resolved from active `BuiChartColors`). |
| `BuiChartColorRamp.gradient(<Color>[Color(0xFF1E66F5), Color(0xFFD20F39)])` | Custom multi-stop linear color ramp interpolated into a 32-step LUT. |
| `BuiChartColorRamp.thresholds(<(double, Color)>[(0, Color(0xFF40A02B)), (80, Color(0xFFDF8E1D)), (95, Color(0xFFD20F39))])` | Stepped value-to-color thresholds for continuous ramp slots. |
| `BuiHeatmapColor.scheme(BuiHeatmapScheme.viridis)` | Scientific `d3-scale-chromatic` sequential, diverging, or cyclical heatmap palettes (`38` `BuiHeatmapScheme` schemes with Dark/Light polarity flipping). |
| `BuiHeatmapColor.theme(BuiChartScheme.blues)` | Adapts any of the `11` `BuiChartScheme` theme LUTs for `BuiHeatmap`. |
| `BuiThresholds.absolute(<(double, Color)>[(0, Color(0xFF40A02B)), (80, Color(0xFFDF8E1D)), (95, Color(0xFFD20F39))])` | Absolute SLA / alert zones for `BuiBarGauge`, `BuiGauge`, `BuiStat`, and `BuiTrend` (`BuiThresholds.percentage(...)` for domain-relative bands). |

See [BuiChartThemeScope](../../components/primitives/bui-chart-theme-scope/) for full API details.
