---
title: "Histogram"
weight: 9
description: "Counts of values per bucket, so you can see the shape of a whole distribution at once."
---

**Derived Chart · #9** · Family: [Core Charts](../) · Widget: `BuiHistogramChart` · **13 runnable examples**

Counts of values per bucket, so you can see the shape of a whole distribution at once.

{{< flutter-stage id="chart-stage" route="/chart/histogram?variant=0" height="460px" title="Histogram" subtitle="Latency" >}}

## Overview

Histogram bins raw numeric observations (or renders pre-counted [xMin, xMax] buckets) into contiguous bars so unimodal, bimodal, skewed, and long-tail distributions are immediately visible. Supports multi-series overlays, additive stacking, combined totals, bucket offsets, and opacity/hue gradients.

Half-open [low, high) X bucket edges rounded to nice 94-step widths, count Y axis anchored at softMin 0, bar marks per series (overlaid, stacked, or combined), range hover highlight, and legend.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (13)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Latency" subtitle="800 request times, 30 buckets sized automatically." route="/chart/histogram?variant=0" open="true" >}}
800 request times, 30 buckets sized automatically.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  series: [BuiHistogramSeriesSpec(name: 'GET ms', value: (r) => r.getMs)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Two series" subtitle="GET and POST bucketed together and drawn over each other." route="/chart/histogram?variant=1" >}}
GET and POST bucketed together and drawn over each other.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  fillOpacity: 0.4,
  series: [
    BuiHistogramSeriesSpec(name: 'GET', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST', value: (r) => r.postMs),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Stacked" subtitle="The same two series stacked." route="/chart/histogram?variant=2" >}}
The same two series stacked.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  stacking: BuiTrendStacking.normalDefault,
  series: [
    BuiHistogramSeriesSpec(name: 'GET', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST', value: (r) => r.postMs),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Combined" subtitle="combine merges every series into one Count." route="/chart/histogram?variant=3" >}}
combine merges every series into one Count.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  combine: true,
  series: [
    BuiHistogramSeriesSpec(name: 'GET', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST', value: (r) => r.postMs),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Bucket size" subtitle="Fixed 25 ms buckets." route="/chart/histogram?variant=4" >}}
Fixed 25 ms buckets.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  bucketSize: 25,
  series: [BuiHistogramSeriesSpec(name: 'POST ms', value: (r) => r.postMs)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Bucket offset" subtitle="20 ms buckets that start at 10, 30, 50…" route="/chart/histogram?variant=5" >}}
20 ms buckets that start at 10, 30, 50…

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  bucketSize: 20,
  bucketOffset: 10,
  series: [BuiHistogramSeriesSpec(name: 'GET ms', value: (r) => r.getMs)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Bucket count" subtitle="bucket_count 8 on a skewed distribution, thicker outline." route="/chart/histogram?variant=6" >}}
bucket_count 8 on a skewed distribution, thicker outline.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  bucketCount: 8,
  lineWidth: 2,
  series: [BuiHistogramSeriesSpec(name: 'Payload KB', value: (r) => r.sizeKb)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Pre-counted buckets" subtitle="Rows that are already buckets, of uneven widths." route="/chart/histogram?variant=7" >}}
Rows that are already buckets, of uneven widths.

```dart
BuiHistogramChart<(double, double, double)>(
  data: BuiDataset.list(buckets),
  xMin: (b) => b.$1,
  xMax: (b) => b.$2,
  series: [BuiHistogramSeriesSpec(name: 'requests', value: (b) => b.$3)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="xMin / xMax frame" subtitle="A frame with xMin and xMax fields is read as buckets." route="/chart/histogram?variant=8" >}}
A frame with xMin and xMax fields is read as buckets.

```dart
BuiHistogramChart<List<double>>(data: BuiDataset.frame(bucketFrame))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Opacity gradient" subtitle="Every numeric field of a frame, with an opacity gradient." route="/chart/histogram?variant=9" >}}
Every numeric field of a frame, with an opacity gradient.

```dart
BuiHistogramChart<List<double>>(
  data: BuiDataset.frame(scoresFrame),
  gradient: BuiTrendGradientMode.opacity,
  fillOpacity: 0.9,
  bucketSize: 5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Hue gradient" subtitle="A custom colour with a hue gradient." route="/chart/histogram?variant=10" >}}
A custom colour with a hue gradient.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  gradient: BuiTrendGradientMode.hue,
  series: [
    BuiHistogramSeriesSpec(
      name: 'POST ms',
      value: (r) => r.postMs,
      color: Color(0xFF8839EF),
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Legend and tooltip" subtitle="Legend on the right, every series in the tooltip." route="/chart/histogram?variant=11" >}}
Legend on the right, every series in the tooltip.

```dart
BuiHistogramChart<List<double>>(
  data: BuiDataset.frame(scoresFrame),
  bucketSize: 10,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  tooltip: BuiTooltipConfig.multi(),
  yAxis: BuiAxisConfig(label: 'students'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Live data" subtitle="A signal as data: buckets are recounted when it changes." route="/chart/histogram?variant=12" >}}
A signal as data: buckets are recounted when it changes.

```dart
BuiHistogramChart<Request>(
  data: BuiDataset.listenable(requestsNotifier),
  series: [
    BuiHistogramSeriesSpec(name: 'GET ms', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST ms', value: (r) => r.postMs),
  ],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiHistogramChart`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `series` | `List<BuiHistogramSeriesSpec<T>>` | `const <BuiHistogramSeriesSpec<Never>>[]` | Series definitions configuring accessors, colors, and styling. |
| `xMin` | `double Function(T row)?` | `null` | Callback or accessor for x min. |
| `xMax` | `double Function(T row)?` | `null` | Callback or accessor for x max. |
| `bucketCount` | `int` | `30` | Number of histogram or density bins along the distribution axis. |
| `bucketSize` | `double?` | `null` | Configures bucket size. |
| `bucketOffset` | `double` | `0.0` | Configures bucket offset. |
| `combine` | `bool` | `false` | Controls whether combine is enabled. |
| `fillOpacity` | `double` | `0.8` | Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`). |
| `gradient` | `BuiTrendGradientMode` | `BuiTrendGradientMode.none` | Configures gradient. |
| `lineWidth` | `double` | `1.0` | Stroke width in logical pixels for series lines and outlines. |
| `stacking` | `BuiTrendStacking` | `const BuiTrendStacking.none()` | Series stacking mode (`none`, `normal`, or `percent`). |
| `hideFrom` | `BuiHideFrom` | `BuiHideFrom.none` | Configures hide from. |
| `thresholds` | `BuiThresholds?` | `null` | Stepped absolute or percentage threshold bands for visual reference and coloring. |
| `scheme` | `BuiChartColorRamp?` | `null` | Built-in theme gradient scheme (`BuiChartScheme`) or color ramp mapped across values. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Histogram chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to see the shape of a numeric variable: spread, skew, bimodality, or outliers.
- You are comparing two populations (e.g. GET vs POST latency, math vs reading scores).
- You have raw samples or pre-bucketed Prometheus/OpenTelemetry [xMin, xMax] counts.

### When to Avoid

- You need to see how a distribution evolves over time — use Heatmap.
- Sample count is tiny (< 15 values) — use Barcode or Beeswarm.
- You are comparing two continuous variables per item — use XY Chart.

## Reading & Practical Tips

- Locate the tallest bar(s) (modes): two distinct humps indicate two underlying subpopulations.
- Inspect tail asymmetry: a long right tail pulls the mean far above the median.
- Check bucket width before comparing heights; hover any bar to read exact [low - high] bounds and counts.
- Test both coarser and finer bucketSize / bucketCount values to confirm gaps or secondary peaks are real.
- For more than two series, prefer stacking or Ridgeline over translucent overlays.
- Half-open intervals [low, high) place boundary integers into the upper bucket.

## Related Charts

- [Heatmap](../../core/heatmap/): One histogram per time slice shaded by color.
- [Ridgeline](../../distribution/ridgeline/): Overlapping smooth density curves across many groups.
- [Barcode](../../distribution/barcode/): Individual tick per observation for small or medium samples.
- [Beeswarm](../../distribution/beeswarm/): Non-overlapping individual dots per category.

