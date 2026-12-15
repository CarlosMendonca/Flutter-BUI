---
title: "BuiChartThemeScope"
weight: 8
description: "InheritedWidget subtree override supplying custom BuiChartThemeData (including JSON-parsed palettes) to descendant charts."
---

`BuiChartThemeScope` provides a custom `BuiChartThemeData` (pairing light and dark `BuiChartColors` palettes, semantic status colors, and named schemes) to all descendant charts without replacing the surrounding `BuiApp` Blender chrome. Use `BuiChartThemeData.bundled()` for Catppuccin Latte/Mocha or `BuiChartThemeData.parseJson(...)` to load custom theme files.

{{< flutter-preview route="/primitive/bui-chart-theme-scope?variant=0" height="360px" title="BuiChartThemeScope Live Palette Override" >}}
```dart
final oceanTheme = BuiChartThemeData.parseJson(themeJson);

BuiChartThemeScope(
  data: oceanTheme,
  child: BuiTrend<(double, double, double)>(
    data: BuiDataset.list(rows),
    x: (r) => r.$1,
    series: [
      BuiTrendSeriesSpec(name: 'Render', y: (r) => r.$2),
      BuiTrendSeriesSpec(name: 'Physics', y: (r) => r.$3),
    ],
  ),
)
```
{{< /flutter-preview >}}

## API Reference (`BuiChartThemeScope`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiChartThemeData` | *required* | Light and dark `BuiChartColors` palette bundle resolved by descendant `BuiChartTheme.of(context)` calls. |
| `child` | `Widget` | *required* | Descendant widget subtree receiving the overridden chart palette. |

## Related `BuiChartThemeData` Factories

| Factory | Description |
| :--- | :--- |
| `BuiChartThemeData.bundled()` | Default Catppuccin Latte (light) + Catppuccin Mocha (dark) series palettes and all 11 built-in `BuiChartScheme` theme gradients (the 38 `d3-scale-chromatic` palettes live on `BuiHeatmapScheme` via `BuiHeatmapColor.scheme(...)`). |
| `BuiChartThemeData.parseJson(String jsonSource)` | Parses an upstream BUI Charts JSON theme set (`themes[]` with `mode`, `palette`, `schemes`, `fallback`, `hover`, `good`, `bad`). |
