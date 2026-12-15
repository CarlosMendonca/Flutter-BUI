---
title: "Stat"
weight: 11
description: "One big number, how it got there, and whether it has moved since you last looked."
---

**Derived Chart · #11** · Family: [Core Charts](../) · Widget: `BuiStat` · **14 runnable examples**

One big number, how it got there, and whether it has moved since you last looked.

{{< flutter-stage id="chart-stage" route="/chart/stat?variant=0" height="460px" title="Stat" subtitle="Single value" >}}

## Overview

The Stat panel reduces each series or DataFrame field to a headline KPI figure sized to fill its tile, paired with threshold or value-mapped colour, optional first-to-last percent change, and an embedded sparkline.

Automatically adapts each tile across four responsive layouts (`WideChart`, `WideText`, `StackedChart`, `StackedText`) and aligns font sizes across multi-tile grids.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (14)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Single value" subtitle="The last CPU reading, coloured by thresholds, with a sparkline." route="/chart/stat?variant=0" open="true" >}}
The last CPU reading, coloured by thresholds, with a sparkline.

```dart
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  reduce: const BuiGaugeReduce.calc(BuiCalc.last),
  thresholds: loadThresholds,
  format: (v) => '${v.toStringAsFixed(1)}%',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Background" subtitle="Gradient background in the value's colour." route="/chart/stat?variant=1" >}}
Gradient background in the value's colour.

```dart
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.requests,
  x: (s) => s.time,
  color: const BuiGaugeColor.fixed(Color(0xFF1E66F5)),
  colorMode: BuiStatColorMode.background,
  format: (v) => '${(v / 1000).toStringAsFixed(2)}k req/s',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Solid background" subtitle="A flat background and no graph." route="/chart/stat?variant=2" >}}
A flat background and no graph.

```dart
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  colorMode: BuiStatColorMode.backgroundSolid,
  thresholds: loadThresholds,
  graphMode: BuiStatGraphMode.none,
  format: (v) => '${v.toStringAsFixed(1)}%',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Line graph" subtitle="graph_mode Line: the sparkline without a fill." route="/chart/stat?variant=3" >}}
graph_mode Line: the sparkline without a fill.

```dart
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.requests,
  x: (s) => s.time,
  graphMode: BuiStatGraphMode.line,
  color: const BuiGaugeColor.palette(),
  format: (v) => '${(v / 1000).toStringAsFixed(2)}k req/s',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Many values" subtitle="Every field of a frame, laid out in a grid." route="/chart/stat?variant=4" >}}
Every field of a frame, laid out in a grid.

```dart
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  color: const BuiGaugeColor.thresholds(),
  thresholds: loadThresholds,
  decimals: 1,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Horizontal list" subtitle="Three fields stacked as rows, coloured on a scheme." route="/chart/stat?variant=5" >}}
Three fields stacked as rows, coloured on a scheme.

```dart
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-west', 'us-east', 'ap-south'],
  orientation: BuiBarOrientation.horizontal,
  colorMode: BuiStatColorMode.background,
  color: const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
  min: 0,
  max: 100,
  decimals: 0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Percent change" subtitle="Change between the first and last value." route="/chart/stat?variant=6" >}}
Change between the first and last value.

```dart
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.requests,
  x: (s) => s.time,
  showPercentChange: true,
  color: const BuiGaugeColor.fixed(Color(0xFF7287FD)),
  format: _fmtRate,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Inverted change" subtitle="Rising CPU is bad: increases are red." route="/chart/stat?variant=7" >}}
Rising CPU is bad: increases are red.

```dart
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  showPercentChange: true,
  percentChangeColor: BuiPercentChangeColor.inverted,
  thresholds: loadThresholds,
  format: _fmtPct1,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Names only" subtitle="text_mode Name: the field names, coloured by value." route="/chart/stat?variant=8" >}}
text_mode Name: the field names, coloured by value.

```dart
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-west', 'us-west'],
  textMode: BuiGaugeTextMode.name,
  colorMode: BuiStatColorMode.backgroundSolid,
  thresholds: loadThresholds,
  graphMode: BuiStatGraphMode.none,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Centred" subtitle="justify_mode Center with name and mean value." route="/chart/stat?variant=9" >}}
justify_mode Center with name and mean value.

```dart
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-north', 'ap-south', 'sa-east'],
  justifyMode: BuiStatJustifyMode.center,
  reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
  decimals: 1,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Stacked layout" subtitle="wide_layout off: name above value even when wide." route="/chart/stat?variant=10" >}}
wide_layout off: name above value even when wide.

```dart
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-west', 'us-east'],
  wideLayout: false,
  textMode: BuiGaugeTextMode.valueAndName,
  reduce: const BuiGaugeReduce.calc(BuiCalc.max),
  decimals: 0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Value mappings" subtitle="Status codes mapped to names and colours." route="/chart/stat?variant=11" >}}
Status codes mapped to names and colours.

```dart
BuiStat<(String, double)>(
  data: BuiDataset.list(checks),
  name: (c) => c.$1,
  value: (c) => c.$2,
  reduce: const BuiGaugeReduce.all(),
  mappings: httpCodeMappings,
  colorMode: BuiStatColorMode.background,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Fixed text sizes" subtitle="title_size and value_size instead of fitted text, with the name shown." route="/chart/stat?variant=12" >}}
title_size and value_size instead of fitted text, with the name shown.

```dart
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['us-east'],
  reduce: const BuiGaugeReduce.calc(BuiCalc.max),
  textMode: BuiGaugeTextMode.valueAndName,
  titleSize: 14,
  valueSize: 40,
  color: const BuiGaugeColor.fixed(Color(0xFFD20F39)),
  decimals: 0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Live data" subtitle="A signal as data: value, sparkline and change update." route="/chart/stat?variant=13" >}}
A signal as data: value, sparkline and change update.

```dart
BuiStat<Sample>(
  data: BuiDataset.listenable(samplesNotifier),
  value: (s) => s.cpu,
  x: (s) => s.time,
  showPercentChange: true,
  thresholds: loadThresholds,
  format: _fmtPct1,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiStat`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying rows or time-series columns for each KPI tile. |
| `name` | `String Function(T row)?` | `null` | Accessor returning the display title for each row. |
| `value` | `double Function(T row)?` | `null` | Accessor returning the numeric value for each row. |
| `x` | `double Function(T row)?` | `null` | Optional X-axis accessor ordering sparkline history samples. |
| `xField` | `String?` | `null` | Optional column name used as the X axis when reading a `BuiDataFrame`. |
| `reduce` | `BuiGaugeReduce` | `BuiGaugeReduce.last` | Reduction applied to series columns (`last`, `mean`, `max`, etc.). |
| `fields` | `List<String>?` | `null` | Optional list of frame column names to render as separate tiles. |
| `colorMode` | `BuiStatColorMode` | `BuiStatColorMode.value` | Controls whether threshold color styles the value text, background, or none. |
| `graphMode` | `BuiStatGraphMode` | `BuiStatGraphMode.area` | Controls whether a background sparkline area is painted (`area` or `none`). |
| `justifyMode` | `BuiStatJustifyMode` | `BuiStatJustifyMode.auto` | Text alignment inside each tile (`auto` or `center`). |
| `textMode` | `BuiGaugeTextMode` | `BuiGaugeTextMode.auto` | Controls which text elements (title, value, or both) are rendered. |
| `orientation` | `BuiBarOrientation` | `BuiBarOrientation.auto` | Multi-tile grid orientation (`auto`, `horizontal`, or `vertical`). |
| `wideLayout` | `bool` | `true` | Places title and value side-by-side in wide single-row layouts when `true`. |
| `showPercentChange` | `bool` | `false` | Displays a delta percentage indicator comparing first and last samples. |
| `percentChangeColor` | `BuiPercentChangeColor` | `BuiPercentChangeColor.standard` | Color semantics (`standard` vs `inverted`) for the percent-change badge. |
| `titleSize` | `double?` | `null` | Explicit font size in logical pixels for tile titles (`null` auto-fits). |
| `valueSize` | `double?` | `null` | Explicit font size in logical pixels for tile values (`null` auto-fits). |
| `percentSize` | `double?` | `null` | Explicit font size in logical pixels for percent-change text (`null` auto-fits). |
| `min` | `double?` | `null` | Optional explicit lower bound for percentage thresholds and sparklines. |
| `max` | `double?` | `null` | Optional explicit upper bound for percentage thresholds and sparklines. |
| `thresholds` | `BuiThresholds?` | `null` | Stepped threshold bands determining tile text or background color. |
| `color` | `BuiGaugeColor` | `const BuiGaugeColor.thresholds()` | Coloring mode (`thresholds`, `scheme`, `palette`, or `fixed`). |
| `mappings` | `BuiValueMappings?` | `null` | Value-to-text/color mappings overriding raw numeric readouts. |
| `format` | `String Function(double value)?` | `null` | Custom formatter applied to displayed values and tooltip entries. |
| `decimals` | `int?` | `null` | Fixed decimal precision used by the default formatter. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Hover tooltip configuration. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller. |
| `semanticLabel` | `String` | `'Stat'` | Screen-reader label announced for the stat widget. |

## Design Guidance

### When to Use

- You have one headline question per tile: current CPU, orders today, open incidents, or p99 latency.
- Viewers read wall monitors from a distance (`backgroundSolid` colour mode).
- You want a compact KPI row or grid with directional sparkline context.
- Status codes (`200`, `429`, `503`) should map to readable words and colours.

### When to Avoid

- Readers need calibrated axes and timestamps on the curve — use Time Series.
- The metric must be judged visually against hard min/max dial bounds — use Gauge.
- Dozens of items need length-based ranking on a shared baseline — use Bar Gauge.

## Reading & Practical Tips

- Read the headline value first, then check its threshold colour.
- Glance at the sparkline for recent trajectory (note each tile auto-scales its own sparkline Y range).
- Read the arrow and percentage for first-to-last change over the window.
- Use `BuiPercentChangeColor.inverted` for error rate, latency, or backlog where an increase is bad.
- Pick `BuiGaugeReduce.calc(BuiCalc.mean)` or `BuiCalc.max` explicitly when `last` does not tell the whole story.
- Set `wideLayout: false` when you always want titles stacked above values regardless of aspect ratio.

## Related Charts

- [Gauge](../../core/gauge/): When the number sits inside a physical or rated min/max range.
- [Bar Gauge](../../core/bar-gauge/): When comparing many values side by side on a shared linear scale.
- [Time Series](../../core/time-series/): When the historical curve and its axes are the primary focus.

