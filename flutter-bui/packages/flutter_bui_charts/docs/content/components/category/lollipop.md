---
title: "Lollipop"
weight: 24
description: "A bar chart with the bars replaced by a thin stick and a dot, for many items or long names."
---

**Derived Chart · #24** · Family: [Category Charts](../) · Widget: `BuiLollipop` · **10 runnable examples**

A bar chart with the bars replaced by a thin stick and a dot, for many items or long names.

{{< flutter-stage id="chart-stage" route="/chart/lollipop?variant=0" height="460px" title="Lollipop" subtitle="Sorted" >}}

## Overview

Keeps the single quantity a bar encodes — distance from a zero baseline — while shedding heavy bar fill so fifteen to sixty categories stay light and legible.

Defaults to horizontal orientation so long category labels read naturally down the left margin.

One baseline-anchored 2 px stem and circular endpoint dot per category slot, optionally sorted ascending or descending with optional value labels.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Sorted" subtitle="Life expectancy, sorted from highest." route="/chart/lollipop?variant=0" open="true" >}}
Life expectancy, sorted from highest.

```dart
BuiLollipop<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  value: (c) => c.after,
  sort: BuiSortOrder.descending,
  valueAxis: const BuiAxisConfig(min: 60),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Vertical, change" subtitle="The change between two years, as columns, with values." route="/chart/lollipop?variant=1" >}}
The change between two years, as columns, with values.

```dart
BuiLollipop<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  value: (c) => c.after - c.before,
  horizontal: false,
  color: const Color(0xFF8839EF),
  showValues: true,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Few categories" subtitle="Smaller dots for a short list." route="/chart/lollipop?variant=2" >}}
Smaller dots for a short list.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(weekdays),
  name: (s) => s.name,
  value: (s) => s.value,
  pointSize: 8,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Ascending, with values" subtitle="Population by region, smallest first, with each value printed." route="/chart/lollipop?variant=3" >}}
Population by region, smallest first, with each value printed.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  value: (s) => s.value,
  sort: BuiSortOrder.ascending,
  showValues: true,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Large dots" subtitle="Developers per language with oversized orange dots." route="/chart/lollipop?variant=4" >}}
Developers per language with oversized orange dots.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  value: (s) => s.value,
  sort: BuiSortOrder.descending,
  pointSize: 16,
  color: const Color(0xFFFE640B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No tooltip" subtitle="Regional population in teal with the hover tooltip switched off." route="/chart/lollipop?variant=5" >}}
Regional population in teal with the hover tooltip switched off.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF179299),
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Axis title" subtitle="A titled value axis on a short ranking." route="/chart/lollipop?variant=6" >}}
A titled value axis on a short ranking.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  value: (s) => s.value,
  valueAxis: const BuiAxisConfig(label: 'Developers (millions)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Below zero" subtitle="Monthly temperature anomaly with stems running below the baseline." route="/chart/lollipop?variant=7" >}}
Monthly temperature anomaly with stems running below the baseline.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(monthly(-2, 4, 11, seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
  color: const Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Twelve months" subtitle="Monthly sales as columns, with values on top." route="/chart/lollipop?variant=8" >}}
Monthly sales as columns, with values on top.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(monthly(30, 40, 7, seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
  showValues: true,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Thin dots" subtitle="Small dots keep a dense monthly list light." route="/chart/lollipop?variant=9" >}}
Small dots keep a dense monthly list light.

```dart
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(monthly(10, 90, 21, seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  sort: BuiSortOrder.ascending,
  pointSize: 5,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiLollipop`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `horizontal` | `bool` | `true` | Controls whether horizontal is enabled. |
| `sort` | `BuiSortOrder` | `BuiSortOrder.none` | Configures sort. |
| `color` | `Color?` | `null` | Configures color. |
| `pointSize` | `double` | `12.0` | Marker diameter in logical pixels. |
| `showValues` | `bool` | `false` | Renders formatted numeric value labels directly on marks when enabled. |
| `valueAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Configures value axis. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Lollipop chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have 15 to 60 categories where solid bars would form a heavy wall of ink.
- Category names are long (stations, file paths, survey items) and benefit from horizontal layout.
- You want a ranked distribution where sorted dots trace a clear shoulder and tail.

### When to Avoid

- You only have three or four categories where standard bars are bolder.
- You need to compare two values per item — use Dumbbell.
- The axis cannot start at zero and stick length would misrepresent ratios.

## Reading & Practical Tips

- Read the dot center against the value axis; the stick ties it back to the baseline.
- Scan down sorted dots to spot shoulders, breaks, and outliers.
- Hover any row for the exact category name and formatted value.
- Pass sort (ascending or descending) unless categories have an intrinsic order like months.
- Reduce pointSize when plotting dense lists so neighbouring dots do not touch.
- Be explicit when setting a non-zero axis minimum.

## Related Charts

- [Dumbbell](../../category/dumbbell/): When each item has two values and the gap between them is the point.
- [Bar Gauge](../../core/bar-gauge/): When each bar shows fullness between a minimum and maximum.
- [Pareto](../../quality/pareto/): When a descending ranking needs a cumulative percentage curve.

