---
title: "Dumbbell"
weight: 25
description: "Two dots per item joined by a bar, so the gap between start and end is the thing you see."
---

**Derived Chart · #25** · Family: [Category Charts](../) · Widget: `BuiDumbbell` · **10 runnable examples**

Two dots per item joined by a bar, so the gap between start and end is the thing you see.

{{< flutter-stage id="chart-stage" route="/chart/dumbbell?variant=0" height="460px" title="Dumbbell" subtitle="Before and after" >}}

## Overview

Replaces clustered bar pairs with a single row per category: one dot for start, one dot for end, and a neutral span bar connecting them.

Bar length directly encodes magnitude of change while dot positions preserve absolute levels on a shared axis.

Two coloured endpoint markers connected by a 3 px neutral span per category row, sorted by the end value when sort is enabled.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Before and after" subtitle="Each country's life expectancy in 2010 and 2020." route="/chart/dumbbell?variant=0" open="true" >}}
Each country's life expectancy in 2010 and 2020.

```dart
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  startLabel: '2010',
  endLabel: '2020',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Sorted, custom colours" subtitle="Sorted by the end value." route="/chart/dumbbell?variant=1" >}}
Sorted by the end value.

```dart
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  sort: BuiSortOrder.descending,
  startColor: const Color(0xFF9CA0B0),
  endColor: const Color(0xFF1E66F5),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Vertical" subtitle="Plan against actual per quarter." route="/chart/dumbbell?variant=2" >}}
Plan against actual per quarter.

```dart
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(quarters),
  name: (s) => s.name,
  start: (s) => s.value * 0.7,
  end: (s) => s.value,
  startLabel: 'Plan',
  endLabel: 'Actual',
  horizontal: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Legend on the right" subtitle="Regional population in 1990 and 2020 with the legend at the side." route="/chart/dumbbell?variant=3" >}}
Regional population in 1990 and 2020 with the legend at the side.

```dart
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  start: (s) => s.value * 0.6,
  end: (s) => s.value,
  startLabel: '1990',
  endLabel: '2020',
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No legend" subtitle="Developer counts with the legend removed." route="/chart/dumbbell?variant=4" >}}
Developer counts with the legend removed.

```dart
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  start: (s) => s.value * 1.25,
  end: (s) => s.value,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Large points" subtitle="Oversized amber and green ends make the gap obvious." route="/chart/dumbbell?variant=5" >}}
Oversized amber and green ends make the gap obvious.

```dart
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  pointSize: 14,
  startColor: const Color(0xFFDF8E1D),
  endColor: const Color(0xFF40A02B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="Life expectancy change with the hover tooltip off." route="/chart/dumbbell?variant=6" >}}
Life expectancy change with the hover tooltip off.

```dart
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Monthly budget" subtitle="Budget against spend for twelve months, as columns." route="/chart/dumbbell?variant=7" >}}
Budget against spend for twelve months, as columns.

```dart
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(monthly(40, 40, 5, seed)),
  name: (s) => s.name,
  start: (s) => s.value * 0.8,
  end: (s) => s.value,
  startLabel: 'Budget',
  endLabel: 'Spend',
  horizontal: false,
  pointSize: 7,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Ascending, titled axis" subtitle="Regions from smallest to largest with a value axis title." route="/chart/dumbbell?variant=8" >}}
Regions from smallest to largest with a value axis title.

```dart
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  start: (s) => s.value * 0.85,
  end: (s) => s.value,
  startLabel: 'Q1',
  endLabel: 'Q4',
  sort: BuiSortOrder.ascending,
  valueAxis: const BuiAxisConfig(label: 'Orders (thousands)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Price range" subtitle="Low and high price per product, sorted by the high end." route="/chart/dumbbell?variant=9" >}}
Low and high price per product, sorted by the high end.

```dart
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  start: (s) => s.value * 2.0,
  end: (s) => s.value * 3.5,
  startLabel: 'Low',
  endLabel: 'High',
  sort: BuiSortOrder.descending,
  startColor: const Color(0xFF04A5E5),
  endColor: const Color(0xFFEA76CB),
  valueAxis: const BuiAxisConfig(min: 0),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiDumbbell`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `start` | `double Function(T row)` | *required* | Callback or accessor for start. |
| `end` | `double Function(T row)` | *required* | Callback or accessor for end. |
| `startLabel` | `String` | `'Start'` | Configures start label. |
| `endLabel` | `String` | `'End'` | Configures end label. |
| `startColor` | `Color?` | `null` | Configures start color. |
| `endColor` | `Color?` | `null` | Configures end color. |
| `horizontal` | `bool` | `true` | Controls whether horizontal is enabled. |
| `sort` | `BuiSortOrder` | `BuiSortOrder.none` | Configures sort. |
| `pointSize` | `double` | `12.0` | Marker diameter in logical pixels. |
| `valueAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Configures value axis. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Dumbbell chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Each item has two comparable values (before/after, plan/actual, low/high) and the gap matters.
- You want to rank items by where they finished while still seeing where each started.
- Clustered bars would obscure small changes atop large baseline values.

### When to Avoid

- Each item has three or more measures — use Parallel Coordinates.
- Only direction and rank crossings matter across a handful of items — use Slope.
- Start and end are measured in incompatible units.

## Reading & Practical Tips

- Check the legend first to see which colour marks Start and which marks End.
- Compare span lengths to spot the largest movements, and check dot order for reversals.
- Hover any row to read start, end, and signed change together.
- sort orders rows by the end value.
- Use startLabel and endLabel (e.g. "2010" / "2020" or "Plan" / "Actual") so endpoints are self-explanatory.
- Tighten valueAxis.min when values cluster far above zero.

## Related Charts

- [Slope](../../category/slope/): When direction and rank crossings matter across fewer items.
- [Lollipop](../../category/lollipop/): When you have one value per item rather than two.
- [Forest](../../category/forest/): When the span is a confidence interval around a point estimate.

