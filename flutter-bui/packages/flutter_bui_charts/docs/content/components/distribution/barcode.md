---
title: "Barcode"
weight: 34
description: "Every value as a thin tick on a number line, one strip per group."
---

**Derived Chart · #34** · Family: [Distribution Charts](../) · Widget: `BuiBarcode` · **10 runnable examples**

Every value as a thin tick on a number line, one strip per group.

{{< flutter-stage id="chart-stage" route="/chart/barcode?variant=0" height="460px" title="Barcode" subtitle="One distribution" >}}

## Overview

The honest way to show a distribution is to show the data. A histogram shows a summary of the data, a box plot shows a summary of the summary, and a density curve shows what a smoothing function thinks about the data. A barcode skips all of that: it takes each value and puts a thin vertical mark where it belongs on the axis. If you have 300 response times, you get 300 marks.

Statisticians call close cousins of this a [rug plot](https://en.wikipedia.org/wiki/Rug_plot) (the little ticks along the bottom of a density plot, like fringe on a carpet) or a strip plot. The idea is old and unglamorous, which is part of its charm. Nothing is binned. Nothing is smoothed. Where the marks bunch up the strip looks dark, where they thin out it looks pale, and the gaps are as informative as the clusters.

That is the case for it: it is the chart you reach for when you do not yet trust a summary. Draw the barcode first, look at where the values actually sit, and then decide whether you need a histogram to say it more loudly.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="One distribution" subtitle="One tick per value." route="/chart/barcode?variant=0" open="true" >}}
One tick per value.

```dart
BuiBarcode<Measure>(data: BuiDataset.list(data), value: (m) => m.value)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Per plant" subtitle="One row of ticks per group." route="/chart/barcode?variant=1" >}}
One row of ticks per group.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Thicker ticks" subtitle="Wider ticks in one colour." route="/chart/barcode?variant=2" >}}
Wider ticks in one colour.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tickWidth: 3.0,
  color: Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Hairline ticks" subtitle="Two hundred values per group drawn with 1px ticks." route="/chart/barcode?variant=3" >}}
Two hundred values per group drawn with 1px ticks.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tickWidth: 1.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Labelled axis" subtitle="Request latencies in orange with an axis label." route="/chart/barcode?variant=4" >}}
Request latencies in orange with an axis label.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  color: Color(0xFFFE640B),
  xAxis: BuiAxisConfig(label: 'Latency (ms)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Five regions" subtitle="Five rows of ticks, one per sales region." route="/chart/barcode?variant=5" >}}
Five rows of ticks, one per sales region.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(regionsData),
  value: (m) => m.value,
  group: (m) => m.group,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="Day and night readings with the tooltip hidden." route="/chart/barcode?variant=6" >}}
Day and night readings with the tooltip hidden.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Few values" subtitle="Fifteen wide ticks show a small sample." route="/chart/barcode?variant=7" >}}
Fifteen wide ticks show a small sample.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(pilot),
  value: (m) => m.value,
  tickWidth: 6.0,
  color: Color(0xFFDF8E1D),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Exam scores" subtitle="Four subjects compared on one labelled axis." route="/chart/barcode?variant=8" >}}
Four subjects compared on one labelled axis.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(scores),
  value: (m) => m.value,
  group: (m) => m.group,
  xAxis: BuiAxisConfig(label: 'Score'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Six hundred values" subtitle="A dense standard-normal sample in green." route="/chart/barcode?variant=9" >}}
A dense standard-normal sample in green.

```dart
BuiBarcode<Measure>(
  data: BuiDataset.list(normalSample),
  value: (m) => m.value,
  tickWidth: 1.0,
  color: Color(0xFF40A02B),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiBarcode`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `group` | `String Function(T row)?` | `null` | Callback or accessor for group. |
| `tickWidth` | `double` | `1.5` | Configures tick width. |
| `color` | `Color?` | `null` | Configures color. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Barcode'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have up to a few hundred values and every one should be visible: response times of a small batch, test scores for a class, sensor readings from a short run.
- You are comparing groups on the same scale and care about gaps, clusters and outliers more than the mean.
- You are doing exploratory analysis and want to see what the data looks like before picking a summary.
- You need something compact: a barcode strip is a few pixels tall, so ten groups fit where one histogram would.

### When to Avoid

- You have tens of thousands of values. The strip turns into a solid bar and nothing can be told apart. Use a [histogram](../../core/histogram/) or a [ridgeline](../../distribution/ridgeline/).
- You need to see how many values share one spot exactly. Identical values stack on top of each other. A [beeswarm](../../distribution/beeswarm/) spreads them out.
- You want to compare shapes of many distributions at once. A [ridgeline](../../distribution/ridgeline/) shows shapes. A barcode shows positions.
- Your values are heavily rounded. Integer data will form a comb of ticks, and the comb looks like structure that is only your rounding.

## Reading & Practical Tips

- Read position along the axis: each tick is one observation, so the horizontal position is its value.
- Look for dark and pale stretches in a strip. Dark means many values live there, pale means few.
- Look for gaps, and for isolated ticks far from the rest. Those are your outliers, and in a barcode they cannot hide inside a bin.
- Compare strips by their position, not their height. All strips are the same height. The tick pattern is the information.
- The tooltip is off by default, since a thousand ticks make a bad hover target. Pass your own `tooltip` if you want one.
- **Overplotting looks like a verdict.** When 80 values fall on the same few pixels the strip goes solid. That means "crowded", not "exactly this many". If you need counts, bin.
- **Rounded data forms combs.** Whole numbers, or readings from a coarse sensor, land on a lattice of ticks. Do not read structure into the spacing of a lattice.
- **Different scales per group are not supported.** All strips share the value axis, which is the point. Groups on different units do not belong in one barcode.
- **Tick width changes the feel.** A wide tick makes sparse data look more crowded than it is. Pick a width once and keep it when you compare charts side by side.

## Related Charts

- [Beeswarm](../../distribution/beeswarm/): When values collide and you want each one to get its own spot, at a modest cost in space.
- [Histogram](../../core/histogram/): When there are too many values for ticks and counts per bucket are enough.
- [Ridgeline](../../distribution/ridgeline/): When you want to compare the shapes of many groups instead of their individual values.

