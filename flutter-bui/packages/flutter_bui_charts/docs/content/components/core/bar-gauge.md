---
title: "Bar Gauge"
weight: 7
description: "A filled bar for each value against a known range, coloured by how close it is to trouble."
---

**Base Chart · #7** · Family: [Core Charts](../) · Widget: `BuiBarGauge` · **14 runnable examples**

A filled bar for each value against a known range, coloured by how close it is to trouble.

{{< flutter-stage id="chart-stage" route="/chart/bar-gauge?variant=0" height="460px" title="Bar Gauge" subtitle="Disk usage" >}}

## Overview

Where a bar chart asks how big each item is, a bar gauge asks how full each item is between a known minimum and maximum: disk at 83%, error budget at 12%, or queue depth against capacity.

Supports three display modes — smooth threshold `gradient`, studio-meter segmented `lcd` cells, and flat `basic` bars with a crisp leading edge — arranged as horizontal rows or vertical columns.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (14)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Disk usage" subtitle="One bar per row, gradient through the default thresholds." route="/chart/bar-gauge?variant=0" open="true" >}}
One bar per row, gradient through the default thresholds.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Retro LCD" subtitle="Cells lit up to the value, each coloured by its own threshold." route="/chart/bar-gauge?variant=1" >}}
Cells lit up to the value, each coloured by its own threshold.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  display: BuiBarDisplay.lcd,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Basic" subtitle="Flat bars with a solid edge." route="/chart/bar-gauge?variant=2" >}}
Flat bars with a solid edge.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  display: BuiBarDisplay.basic,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Columns" subtitle="Vertical bars side by side." route="/chart/bar-gauge?variant=3" >}}
Vertical bars side by side.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  orientation: BuiBarOrientation.vertical,
  display: BuiBarDisplay.lcd,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Reduce a frame" subtitle="One bar per field, showing its last value." route="/chart/bar-gauge?variant=4" >}}
One bar per field, showing its last value.

```dart
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  reduce: const BuiGaugeReduce.calc(BuiCalc.last),
  max: 400,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Pick fields" subtitle="Only some fields, reduced to their mean." route="/chart/bar-gauge?variant=5" >}}
Only some fields, reduced to their mean.

```dart
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
  fields: const ['api', 'worker'],
  max: 300,
  display: BuiBarDisplay.basic,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Percentage thresholds" subtitle="Your own steps, as a percentage of the range." route="/chart/bar-gauge?variant=6" >}}
Your own steps, as a percentage of the range.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  thresholds: BuiThresholds.percentage(steps),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Colour scheme" subtitle="A continuous gradient instead of thresholds." route="/chart/bar-gauge?variant=7" >}}
A continuous gradient instead of thresholds.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  color: const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Palette colours" subtitle="Each bar takes the next palette colour." route="/chart/bar-gauge?variant=8" >}}
Each bar takes the next palette colour.

```dart
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  color: const BuiGaugeColor.palette(),
  orientation: BuiBarOrientation.vertical,
  max: 400,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Names on the left" subtitle="Name beside the bar, value in the text colour." route="/chart/bar-gauge?variant=9" >}}
Name beside the bar, value in the text colour.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  valueMode: BuiBarValueMode.text,
  namePlacement: BuiBarNamePlacement.left,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Manual sizing" subtitle="Thin rows with a fixed maximum height." route="/chart/bar-gauge?variant=10" >}}
Thin rows with a fixed maximum height.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  sizing: const BuiGaugeSizing.manual(minWidth: 8, minHeight: 16, maxHeight: 24),
  namePlacement: BuiBarNamePlacement.left,
  display: BuiBarDisplay.lcd,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Units and range" subtitle="Custom range and value text, no unfilled track." route="/chart/bar-gauge?variant=11" >}}
Custom range and value text, no unfilled track.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used * 10.24,
  min: 0,
  max: 1024,
  format: (v) => '${v.toStringAsFixed(0)} GiB',
  showUnfilled: false,
  color: const BuiGaugeColor.fixed(Color(0xFF1E66F5)),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Live data" subtitle="A signal as data: bars move when it changes." route="/chart/bar-gauge?variant=12" >}}
A signal as data: bars move when it changes.

```dart
BuiBarGauge<Disk>(
  data: BuiDataset.listenable(disksNotifier),
  name: (d) => d.mount,
  value: (d) => d.used,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="With a legend" subtitle="A legend you can click to hide bars." route="/chart/bar-gauge?variant=13" >}}
A legend you can click to hide bars.

```dart
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  color: const BuiGaugeColor.palette(),
  max: 400,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  textMode: BuiGaugeTextMode.value,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiBarGauge`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying rows or columnar frames to summarize into bars. |
| `name` | `String Function(T row)?` | `null` | Accessor returning the display label for each row. |
| `value` | `double Function(T row)?` | `null` | Accessor returning the numeric value for each row. |
| `reduce` | `BuiGaugeReduce?` | `null` | Reduction strategy (`last`, `mean`, `max`, etc.) when reducing series columns. |
| `fields` | `List<String>?` | `null` | Optional list of frame column names to include when auto-reducing a frame. |
| `display` | `BuiBarDisplay` | `BuiBarDisplay.gradient` | Bar fill style (`basic`, `gradient`, or segmented `lcd` cells). |
| `valueMode` | `BuiBarValueMode` | `BuiBarValueMode.color` | Coloring mode for the value readout (`color`, `text`, or `hidden`). |
| `namePlacement` | `BuiBarNamePlacement` | `BuiBarNamePlacement.auto` | Placement of bar labels (`auto`, `top`, `left`, or `hidden`). |
| `textMode` | `BuiGaugeTextMode` | `BuiGaugeTextMode.auto` | Controls which text elements (title, value, or both) are rendered. |
| `orientation` | `BuiBarOrientation` | `BuiBarOrientation.auto` | Bar layout orientation (`auto`, `horizontal`, or `vertical`). |
| `showUnfilled` | `bool` | `true` | Draws the unfilled background track behind each bar when `true`. |
| `sizing` | `BuiGaugeSizing` | `const BuiGaugeSizing.auto()` | Controls automatic vs manual bar thickness and spacing constraints. |
| `titleSize` | `double?` | `null` | Explicit font size in logical pixels for bar titles (`null` auto-fits). |
| `valueSize` | `double?` | `null` | Explicit font size in logical pixels for bar values (`null` auto-fits). |
| `min` | `double` | `0.0` | Lower bound of the gauge scale domain. |
| `max` | `double` | `100.0` | Upper bound of the gauge scale domain. |
| `thresholds` | `BuiThresholds?` | `null` | Stepped threshold bands determining bar fill and value colors. |
| `color` | `BuiGaugeColor` | `const BuiGaugeColor.thresholds()` | Coloring strategy (`thresholds`, `scheme`, `palette`, or `fixed`). |
| `format` | `String Function(double value)?` | `null` | Custom value formatter applied to bar readouts and tooltip entries. |
| `decimals` | `int?` | `null` | Fixed decimal places used by the default numeric formatter. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Legend configuration for multi-bar gauges. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Hover tooltip configuration. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller for synchronized hover/legend state. |
| `semanticLabel` | `String` | `'Bar gauge'` | Screen-reader label announced for the bar gauge. |

## Design Guidance

### When to Use

- Each value has a known capacity or range and you care how full it is.
- You are comparing many hosts, disks, or services against shared threshold limits.
- Readers need a fast visual verdict (good, warning, critical) before reading exact digits.
- You want to reduce each field of a BuiDataFrame to its latest, mean, or peak scalar.

### When to Avoid

- Values have no natural maximum — use a plain category chart instead of inventing a cap.
- How a metric evolved over time is the story — use Trend or Time Series.
- A single metric needs both a target marker and qualitative background bands — use Bullet.

## Reading & Practical Tips

- Check the colour first to see which threshold band a bar has crossed.
- Compare bar lengths along the shared `[min, max]` scale across rows or columns.
- In Retro LCD mode, count lit cells at a glance from across a room.
- Hover any bar for its exact formatted value and fill percentage.
- Use `BuiThresholds.percentage` when thresholds should scale automatically with `min` and `max`.
- Set `valueMode: BuiBarValueMode.text` when pale threshold colours reduce label contrast.
- Reserve `BuiGaugeColor.palette()` for distinguishing categories, not for good/bad judgements.

## Related Charts

- [Gauge](../../core/gauge/): One value on a dial when a single metric deserves the whole panel.
- [Bullet](../../category/bullet/): One bar with a comparative target marker and qualitative ranges behind it.
- [Stat](../../core/stat/): When you want the headline number large with a sparkline behind it.

