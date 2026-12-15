---
title: "Beeswarm"
weight: 35
description: "Every value as a dot, nudged sideways just enough that no two dots overlap."
---

**Derived Chart · #35** · Family: [Distribution Charts](../) · Widget: `BuiBeeswarm` · **10 runnable examples**

Every value as a dot, nudged sideways just enough that no two dots overlap.

{{< flutter-stage id="chart-stage" route="/chart/beeswarm?variant=0" height="460px" title="Beeswarm" subtitle="Treatment groups" >}}

## Overview

Put a hundred dots on a number line and some of them will land on top of each other. You can make them see-through, which turns clumps into smudges. You can add random jitter, which makes the picture different every time you open it and, in a bad mood, slightly dishonest. Or you can do what the beeswarm does: place each dot at its true value along one axis, and use the other axis only to keep the dots from touching.

The result looks like the insects it is named after, hovering where the data is dense. It is a one-dimensional scatter plot with the free dimension put to honest use. The horizontal position is exact. The vertical wobble is just packing, so it carries no information and the spread of a swarm is itself a rough picture of the density.

That is why people like it more than a [box plot](https://en.wikipedia.org/wiki/Box_plot), which is a drawing of five numbers, and more than a [violin](https://en.wikipedia.org/wiki/Violin_plot), which is a drawing of a smoother. A beeswarm shows each observation, and you can still see the shape.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Treatment groups" subtitle="Every value as a dot, pushed apart so none overlap." route="/chart/beeswarm?variant=0" open="true" >}}
Every value as a dot, pushed apart so none overlap.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="One group" subtitle="Response times without groups." route="/chart/beeswarm?variant=1" >}}
Response times without groups.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  pointSize: 4.0,
  xAxis: BuiAxisConfig(label: 'Response time (ms)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="With legend" subtitle="App ratings per platform." route="/chart/beeswarm?variant=2" >}}
App ratings per platform.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  legend: BuiLegendConfig.list(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Legend on the right" subtitle="Salaries by team with a list legend beside the plot." route="/chart/beeswarm?variant=3" >}}
Salaries by team with a list legend beside the plot.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(salaries),
  value: (m) => m.value,
  group: (m) => m.group,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Hidden legend" subtitle="The same salaries without a legend and with an axis label." route="/chart/beeswarm?variant=4" >}}
The same salaries without a legend and with an axis label.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(salaries),
  value: (m) => m.value,
  group: (m) => m.group,
  legend: BuiLegendConfig.hidden(),
  xAxis: BuiAxisConfig(label: 'Salary (k$)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Large dots" subtitle="Twenty-five large dots per cohort." route="/chart/beeswarm?variant=5" >}}
Twenty-five large dots per cohort.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(cohorts),
  value: (m) => m.value,
  group: (m) => m.group,
  pointSize: 7.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Tiny dots" subtitle="Four hundred 2px dots in one swarm." route="/chart/beeswarm?variant=6" >}}
Four hundred 2px dots in one swarm.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  pointSize: 2.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No tooltip" subtitle="Before and after readings with the tooltip hidden." route="/chart/beeswarm?variant=7" >}}
Before and after readings with the tooltip hidden.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Two populations" subtitle="Heights in centimetres with a right-hand legend." route="/chart/beeswarm?variant=8" >}}
Heights in centimetres with a right-hand legend.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(heights),
  value: (m) => m.value,
  group: (m) => m.group,
  xAxis: BuiAxisConfig(label: 'Height (cm)'),
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Five seasons" subtitle="Daily temperatures in five seasons, drawn with small dots." route="/chart/beeswarm?variant=9" >}}
Daily temperatures in five seasons, drawn with small dots.

```dart
BuiBeeswarm<Measure>(
  data: BuiDataset.list(seasons),
  value: (m) => m.value,
  group: (m) => m.group,
  pointSize: 3.0,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiBeeswarm`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `group` | `String Function(T row)?` | `null` | Callback or accessor for group. |
| `pointSize` | `double` | `5.0` | Marker diameter in logical pixels. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Beeswarm'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have a few dozen to a few hundred observations per group, and each one is worth seeing: lab replicates, race times, survey scores.
- You want to compare groups and show the sample size at the same time. A group of six dots looks different from a group of six hundred, which a box plot hides.
- Your audience does not like abstractions. Dots are the most literal chart there is.
- You suspect two clusters (bimodality) that a mean or a box would flatten.

### When to Avoid

- You have thousands of points per group. The swarm will fill its width and fall back to the center line. Use a [ridgeline](../../distribution/ridgeline/) or a [histogram](../../core/histogram/).
- You need the vertical position to mean something. Here it never does, if the second axis is data, you want a scatter plot.
- Values are tied a lot (counts, ratings from 1 to 5). Ties become neat piles, which are fine, but a bar chart of the counts may say it better.
- You need to compare an exact quantile. Dots do not give you a median. Draw a [barcode](../../distribution/barcode/) with a marker, or compute the number and print it.

## Reading & Practical Tips

- Horizontal position is the value. Vertical position inside a swarm means nothing. Ignore it as a coordinate.
- The width of a swarm at a given value tells you how crowded that value is. Where the swarm is wide, many observations share it.
- Count the dots if you need a sample size. Unlike a box plot, nothing is hidden.
- Compare groups by where their swarms sit and how they are shaped, not by their height on the page.
- Hover a dot for its value. The legend (if you turn it on with `legend`) names the groups by colour.
- **Reading the swarm's vertical spread as a measurement.** It is a packing artefact. Two swarms of equal density but different sizes will look different in width.
- **Too many dots.** When the swarm exceeds its room, dots fall back to the center line and overlap. If you see a dark spine, lower `point_size` or switch chart.
- **Different dot sizes across charts.** The spread is derived from the value range, so the same data on a different axis range packs differently. Compare dot patterns within one chart, not between two.
- **Group order.** Groups follow the order of their first row. Sort your data before you pass it in, or the strips come out in an accident.

## Related Charts

- [Barcode](../../distribution/barcode/): When you have more values than room for dots and want only positions, not packing.
- [Ridgeline](../../distribution/ridgeline/): When you would rather see smooth shapes for many groups than individual points.
- [Histogram](../../core/histogram/): When the sample is large and counts per bucket are the question.

