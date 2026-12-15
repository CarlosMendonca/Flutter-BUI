---
title: "Horizon"
weight: 37
description: "A line chart sliced into bands and folded down, so a dozen series fit where one used to."
---

**Derived Chart · #37** · Family: [Distribution Charts](../) · Widget: `BuiHorizon` · **10 runnable examples**

A line chart sliced into bands and folded down, so a dozen series fit where one used to.

{{< flutter-stage id="chart-stage" route="/chart/horizon?variant=0" height="460px" title="Horizon" subtitle="Three metrics" >}}

## Overview

Dashboards have a standing problem: forty series, one screen, and a line chart that is about as readable at that density as a plate of noodles. Making each line chart shorter does not help for long, because once a line is 30 pixels tall the wiggles are lost in the pixel grid.

The [horizon chart](https://en.wikipedia.org/wiki/Horizon_chart) is a way to cheat the height. Cut the vertical range of a series into equal slices, tint each slice a bit darker than the one below it, and then lay all of the slices on top of one another in a single short row. The tallest peaks are now the darkest patches, and the whole row is a quarter, or a third, of its original height. The technique was introduced for time series by Saito and colleagues in the mid-2000s, and tested rather carefully by Jeffrey Heer and his co-authors in a 2009 paper called [*Sizing the Horizon*](https://doi.org/10.1145/1518701.1518897), which is a title no other chart has earned.

The price is a small amount of learning. Nobody reads a horizon chart correctly on the first glance. But after a minute of explanation (darker means larger) the eye picks it up, and the chart becomes the best tool there is for scanning a lot of series for the one that did something.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Three metrics" subtitle="Each row folds its values into 3 bands; darker means further from zero, red is below zero." route="/chart/horizon?variant=0" open="true" >}}
Each row folds its values into 3 bands; darker means further from zero, red is below zero.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu),
    BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory),
    BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Five bands" subtitle="More bands fit a wider range in the same height." route="/chart/horizon?variant=1" >}}
More bands fit a wider range in the same height.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 5,
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu),
    BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Custom colours" subtitle="Blue above zero, orange below." route="/chart/horizon?variant=2" >}}
Blue above zero, orange below.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  positive: Color(0xFF1E66F5),
  negative: Color(0xFFFE640B),
  xAxis: BuiAxisConfig.time(),
  series: [BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="One metric" subtitle="A single compact row for CPU." route="/chart/horizon?variant=3" >}}
A single compact row for CPU.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  xAxis: BuiAxisConfig.time(),
  series: [BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Two bands" subtitle="Fewer bands give a lighter, simpler fold." route="/chart/horizon?variant=4" >}}
Fewer bands give a lighter, simpler fold.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 2,
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory),
    BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Green and purple" subtitle="Green above zero, purple below, for two rows." route="/chart/horizon?variant=5" >}}
Green above zero, purple below, for two rows.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  positive: Color(0xFF40A02B),
  negative: Color(0xFF8839EF),
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu),
    BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Eight bands" subtitle="Eight bands squeeze a wide range into a thin row." route="/chart/horizon?variant=6" >}}
Eight bands squeeze a wide range into a thin row.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 8,
  xAxis: BuiAxisConfig.time(),
  series: [BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Recent window" subtitle="Only the last 80 minutes of the three metrics, in four bands." route="/chart/horizon?variant=7" >}}
Only the last 80 minutes of the three metrics, in four bands.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks.sublist(220)),
  x: (t) => t.time,
  bands: 4,
  xAxis: BuiAxisConfig.time(),
  series: [...],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Teal and red" subtitle="Four bands with teal above zero and red below." route="/chart/horizon?variant=8" >}}
Four bands with teal above zero and red below.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 4,
  positive: Color(0xFF179299),
  negative: Color(0xFFD20F39),
  xAxis: BuiAxisConfig.time(),
  series: [...],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Tall rows" subtitle="Six bands in taller rows for three metrics." route="/chart/horizon?variant=9" >}}
Six bands in taller rows for three metrics.

```dart
BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 6,
  xAxis: BuiAxisConfig.time(),
  series: [...],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiHorizon`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `series` | `List<BuiTrendSeriesSpec<T>>` | *required* | Series definitions configuring accessors, colors, and styling. |
| `bands` | `int` | `3` | Configures bands. |
| `positive` | `Color?` | `null` | Configures positive. |
| `negative` | `Color?` | `null` | Configures negative. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Horizon'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have many series over the same time axis and not enough vertical room: servers, sensors, stocks, sales regions.
- You are scanning for the one series that behaves differently, and a picture of ten rows in the height of two lines makes it easier to find.
- Your data has both signs and a meaningful zero: deltas, returns, deviations from a target.
- The viewer will see the chart often enough to learn it. A dashboard on a wall is the ideal setting.

### When to Avoid

- You need to read exact values. Layers tell you the order of magnitude, not the number. Use a [time series](../../core/time-series/) for that.
- You have three series and plenty of room. A plain line chart is clearer, and the horizon's compactness buys you nothing.
- The audience will see it once and has no time to learn the encoding. A chart that needs a two-line legend to read is a bad one for a single slide.
- You need to compare magnitudes across series. Each series has its own band height, so a dark row in one series is not the same size as a dark row in another.

## Reading & Practical Tips

- Darker means larger. The faint layer is the first slice of the range, the darkest is the last.
- Green (by default) is above zero and red is below. A row that flips between them is crossing its baseline.
- Look across rows for the same place on the time axis: a column of dark patches means that many series spiked together.
- To read a row's size, look at the band value printed beside its name: one full layer is that much, and the shades stack.
- There is no hover in a horizon. The rows are for scanning. Use a line chart for the series that catch your eye.
- **Comparing darkness across rows.** Each series is scaled to its own largest value. A dark row means "large for this series", not "large". Read the band value beside the name.
- **One huge outlier flattens the rest.** The band height comes from the largest absolute value, so a single spike makes every other point fall in the faint layer. Clip or winsorise first if the spike is noise.
- **Too many bands.** More than four shades are hard to tell apart. Three is usually the right trade between height and legibility.
- **Using it for strictly positive data with no baseline.** It works, but only half the colour scheme is used and the zero is arbitrary. A [time series](../../core/time-series/) with a filled area is clearer.

## Related Charts

- [Time Series](../../core/time-series/): When you have a few series and enough height to read the exact values.
- [Heatmap](../../core/heatmap/): When you want to see magnitude as colour over time and value buckets, not folded bands.
- [Ridgeline](../../distribution/ridgeline/): When the rows are distributions of a value instead of series over time.

