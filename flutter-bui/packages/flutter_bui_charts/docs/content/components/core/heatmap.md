---
title: "Heatmap"
weight: 4
description: "A grid of cells shaded by count or value: either a distribution over time, or a value for every pair of two categories."
---

**Base Chart · #4** · Family: [Core Charts](../) · Widget: `BuiHeatmap` · **14 runnable examples**

A grid of cells shaded by count or value: either a distribution over time, or a value for every pair of two categories.

{{< flutter-stage id="chart-stage" route="/chart/heatmap?variant=0" height="460px" title="Heatmap" subtitle="Latency over time" >}}

## Overview

A line chart of average latency is a polite lie. It says the service takes 120 ms, and does not mention that half the requests take 40 and a stubborn few take four seconds. A heatmap keeps the whole population. Time runs along x, the measured value runs up y, and each cell is shaded by how many samples landed in it. Instead of one line you get a landscape, and landscapes have mountains.

Shaded grids are older than computers. In the 1870s the French statistician [Toussaint Loua](https://en.wikipedia.org/wiki/Toussaint_Loua) shaded a table of social statistics for the districts of Paris, one of the early cases of a matrix drawn as colours rather than numbers. Monitoring tools later gave the idea a second life as the picture of latency over time, and now every on-call engineer has stared at one at three in the morning, trying to decide if that orange smear is new.

The chart does two jobs, and it helps to keep them apart. In **sample mode** you hand it raw events and it counts them into buckets. In **cell mode** you hand it a number per pair of categories (day and hour, region and service) and it paints each one. The colour scale is the same in both. The question changes from *where did my samples land?* to *what is the value here?*

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (14)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Latency over time" subtitle="Raw request samples, counted into 4-minute by 20 ms buckets." route="/chart/heatmap?variant=0" open="true" >}}
Raw request samples, counted into 4-minute by 20 ms buckets.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: BuiHeatmapCalculation(
    xBuckets: BuiHeatmapBuckets.size(240000),
    yBuckets: BuiHeatmapBuckets.size(20),
  ),
  xAxis: BuiAxisConfig.time(),
  yAxis: BuiAxisConfig(label: 'ms'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Log buckets" subtitle="Log2 latency buckets, 30 columns, Viridis." route="/chart/heatmap?variant=1" >}}
Log2 latency buckets, 30 columns, Viridis.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: BuiHeatmapCalculation(
    xBuckets: BuiHeatmapBuckets.count(30),
    yBuckets: BuiHeatmapBuckets.size(4),
    yScale: BuiHeatmapBucketScale.log2,
  ),
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.viridis),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Histogram buckets" subtitle="Prometheus-style bucket fields (le), one row per bucket." route="/chart/heatmap?variant=2" >}}
Prometheus-style bucket fields (le), one row per bucket.

```dart
BuiHeatmap<List<double>>(
  data: BuiDataset.frame(prometheusFrame),
  bucketLayout: BuiHeatmapBucketLayout.le,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.spectral),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Cells with values" subtitle="One row per cell, values shown in every cell, gaps and rounded corners." route="/chart/heatmap?variant=3" >}}
One row per cell, values shown in every cell, gaps and rounded corners.

```dart
BuiHeatmap<Slot>(
  data: BuiDataset.list(deploys),
  x: (s) => s.hour,
  y: (s) => s.day,
  value: (s) => s.deploys,
  showValue: BuiVisibilityMode.always,
  hideLe: double.negativeInfinity,
  cellGap: 3.0,
  cellRadius: 4.0,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.greens),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Opacity mode" subtitle="One colour, stronger for higher counts." route="/chart/heatmap?variant=4" >}}
One colour, stronger for higher counts.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  color: BuiHeatmapColor.opacity(Color(0xFF1E66F5), exponent: 0.5),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="16 steps, no gap" subtitle="Turbo quantised to 16 colours, cells touching." route="/chart/heatmap?variant=5" >}}
Turbo quantised to 16 colours, cells touching.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.turbo, steps: 16),
  cellGap: 0.0,
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Theme scheme" subtitle="A colour scheme from your theme file." route="/chart/heatmap?variant=6" >}}
A colour scheme from your theme file.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  color: BuiHeatmapColor.theme(BuiChartScheme.greenYellowRed),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Tooltip histogram" subtitle="The tooltip shows the whole column and where the value sits on the scale." route="/chart/heatmap?variant=7" >}}
The tooltip shows the whole column and where the value sits on the scale.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  tooltip: BuiHeatmapTooltip.single(yHistogram: true, colorScale: true),
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.magma),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Fixed colour range" subtitle="Colours pinned to 0–40, legend on the right." route="/chart/heatmap?variant=8" >}}
Colours pinned to 0–40, legend on the right.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  legend: BuiHeatmapLegend.right(width: 120),
  colorMin: 0,
  colorMax: 40,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.ylOrRd),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Hidden cells" subtitle="Cells with 3 or fewer, or 30 or more, are left out." route="/chart/heatmap?variant=9" >}}
Cells with 3 or fewer, or 30 or more, are left out.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  hideLe: 3,
  hideGe: 30,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.blues),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Exemplars" subtitle="Individual samples marked over the buckets." route="/chart/heatmap?variant=10" >}}
Individual samples marked over the buckets.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  exemplars: marks,
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Box zoom" subtitle="Drag to zoom into both axes; on_select reports the range." route="/chart/heatmap?variant=11" >}}
Drag to zoom into both axes; on_select reports the range.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  selection: BuiSelectionMode.xy,
  onSelect: (range) => debugPrint('Selected ${range.y}'),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Reversed y axis" subtitle="Largest buckets on top of the axis turned upside down, on the right." route="/chart/heatmap?variant=12" >}}
Largest buckets on top of the axis turned upside down, on the right.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  yAxis: BuiAxisConfig(placement: BuiAxisPlacement.right, reverse: true, label: 'ms'),
  legend: BuiHeatmapLegend.hidden(),
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.cividis),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Live data" subtitle="A signal as data: the heatmap redraws when it changes." route="/chart/heatmap?variant=13" >}}
A signal as data: the heatmap redraws when it changes.

```dart
BuiHeatmap<Request>(
  data: BuiDataset.listenable(requestsNotifier),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiHeatmap`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying explicit `(x, y, value)` cells, raw samples, or bucketed frames. |
| `x` | `double Function(T row)?` | `null` | Accessor returning the cell X start (or sample X coordinate). |
| `y` | `double Function(T row)?` | `null` | Accessor returning the cell Y start (or sample Y coordinate). |
| `value` | `double Function(T row)?` | `null` | Accessor returning the numeric intensity value for each cell. |
| `xEnd` | `double Function(T row)?` | `null` | Optional accessor returning the exclusive upper X edge of variable-width cells. |
| `yEnd` | `double Function(T row)?` | `null` | Optional accessor returning the exclusive upper Y edge of variable-height cells. |
| `calculate` | `BuiHeatmapCalculation?` | `null` | Optional 2D binning configuration to aggregate raw `(x, y)` points into cells. |
| `xField` | `String?` | `null` | Optional column name used as the X axis when reading a `BuiDataFrame`. |
| `bucketLayout` | `BuiHeatmapBucketLayout` | `BuiHeatmapBucketLayout.auto` | Interpretation of Prometheus/histogram bucket bounds (`auto`, `le`, `ge`, `mid`). |
| `bucketScale` | `BuiScaleKind?` | `null` | Scale override (`linear`, `log`, etc.) applied to bucketed Y edges. |
| `color` | `BuiHeatmapColor` | `const BuiHeatmapColor.scheme(BuiHeatmapScheme.oranges)` | Palette configuration (`BuiHeatmapColor.scheme`, `.theme`, or `.opacity`). |
| `colorMin` | `double?` | `null` | Optional explicit lower bound clamping the color scale domain. |
| `colorMax` | `double?` | `null` | Optional explicit upper bound clamping the color scale domain. |
| `cellGap` | `double` | `1.0` | Gap in logical pixels between adjacent heatmap cells. |
| `cellRadius` | `double` | `0.0` | Corner radius in logical pixels applied to each cell rectangle. |
| `showValue` | `BuiVisibilityMode` | `BuiVisibilityMode.never` | Visibility rule for contrasting in-cell text values (`never`, `auto`, `always`). |
| `cellFormat` | `String Function(double value)?` | `null` | Custom formatter applied to in-cell text labels and tooltip cell readouts. |
| `cellDecimals` | `int?` | `null` | Fixed decimal places used by the default cell value formatter. |
| `hideLe` | `double?` | `null` | Hides cells whose value is less than or equal to this threshold. |
| `hideGe` | `double?` | `null` | Hides cells whose value is greater than or equal to this threshold. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal X-axis scale, label, tick, and grid configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical Y-axis scale, label, tick, and grid configuration. |
| `tooltip` | `BuiHeatmapTooltip` | `const BuiHeatmapTooltip.single()` | Heatmap hover tooltip configuration (including optional column histogram). |
| `legend` | `BuiHeatmapLegend` | `const BuiHeatmapLegend.shown()` | Colorbar legend placement and visibility configuration. |
| `exemplars` | `List<(double, double)>` | `const <(double, double)>[]` | Highlighted `(x, y)` exemplar coordinates drawn over the cell grid. |
| `exemplarColor` | `Color` | `const Color(0xFF00FFB3)` | Fill color used for [exemplars] overlay dots. |
| `selection` | `BuiSelectionMode` | `BuiSelectionMode.x` | Axes enabled for marquee drag-zoom selection (`x`, `xy`, or `none`). |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user drags a zoom/selection range. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller shared across linked charts. |
| `semanticLabel` | `String` | `'Heatmap'` | Screen-reader label announced for the heatmap. |

## Design Guidance

### When to Use

- You want how a **distribution** changes over time, not how a single statistic does: latency, request size, job duration.
- You have a value for every pair of two categories, such as day by hour, region by service, or feature by cohort.
- Hundreds of thousands of samples would overwhelm a scatter plot. Counting them is cheaper and clearer.
- You suspect two populations (fast and slow paths, cache hits and misses) and want to see them as two bands.

### When to Avoid

- You want one number's trajectory. [Trend](../../core/trend/) or [Time Series](../../core/time-series/) will be faster to read.
- You need exact values. Colour is a poor ruler. Use a table or turn on `show_value` for small grids.
- The data is mostly one value. The scale will paint everything the same shade and call it a day.
- States rather than counts, such as up or down. [State Timeline](../../core/state-timeline/) merges equal neighbours into readable blocks.

## Reading & Practical Tips

- Start with the brightest band, which is where most of the samples are. A line through its middle is roughly the median you would have plotted anyway.
- Look at the width of that band. A thin band means consistent behaviour. A fat one means the average is hiding variation.
- Then look for second bands and sudden shifts. A new band that appears at a certain time is a new code path, a new customer, or a new bug.
- Hover a cell for its value and bucket range. Drag to zoom in time (or in a box, with `SelectionMode::XY`) and use `exemplars` to jump to individual slow requests.
- **Colour range drifts.** The scale defaults to the data's own min and max, so two charts of different days are not comparable. Fix `color_min` and `color_max` when they should be.
- **Too many steps.** 64 smooth steps look nice and are impossible to compare. Eight to sixteen make bands easy to tell apart.
- **Rainbow palettes.** They create edges that are not in the data. Use Viridis, Magma or Cividis for fine differences, and a single-hue scheme for more-is-hotter.
- **Bucket size mismatch.** Buckets much smaller than your sample count per bucket give noisy cells. Start with `Buckets::Auto` and only then set a `Size`.
- **Log axes drop non-positive values.** Zero and negative samples are silently excluded from log buckets.

## Related Charts

- [State Timeline](../../core/state-timeline/): When each moment has a state, not a count, and equal neighbours should merge.
- [Histogram](../../core/histogram/): The distribution at a single moment, with each bucket drawn as a bar.
- [Ridgeline](../../distribution/ridgeline/): Several distributions stacked with overlap, when you have a handful of groups instead of a time axis.
- [Spectrogram](../../matrix/spectrogram/): A heatmap of signal strength over frequency and time.

