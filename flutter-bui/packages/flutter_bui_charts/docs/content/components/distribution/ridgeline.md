---
title: "Ridgeline"
weight: 36
description: "Stacked, overlapping density curves, one per group, on a shared axis."
---

**Derived Chart · #36** · Family: [Distribution Charts](../) · Widget: `BuiRidgeline` · **10 runnable examples**

Stacked, overlapping density curves, one per group, on a shared axis.

{{< flutter-stage id="chart-stage" route="/chart/ridgeline?variant=0" height="460px" title="Ridgeline" subtitle="Temperatures by month" >}}

## Overview

Comparing the distribution of one number across twelve groups is an awkward job. Twelve histograms side by side are too small to read. Twelve overlaid on one set of axes are a spaghetti plate. Twelve box plots show you five numbers each and ask you to imagine the rest. The ridgeline plot's answer is to draw each group as a smooth curve, give each its own row, and let the rows overlap a little so the page is used well.

The most famous ridgeline in the world is on a record sleeve: the cover of Joy Division's [*Unknown Pleasures*](https://en.wikipedia.org/wiki/Unknown_Pleasures) shows successive radio pulses from the [pulsar CP 1919](https://en.wikipedia.org/wiki/PSR_B1919%2B21), stacked in a pile of white lines on black. The picture came out of a 1970 astronomy thesis and became the shorthand for this layout, which is why the chart is also known as a joyplot. Ridgeline is the more neutral name and the one this library uses.

The pleasure of the chart is in the comparison. Because every curve shares the same horizontal axis, you can run an eye down one value and see which groups put weight there. Shifts, spreads and second humps appear as a landscape, not as a table.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Temperatures by month" subtitle="One density curve per month, overlapping." route="/chart/ridgeline?variant=0" open="true" >}}
One density curve per month, overlapping.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  xAxis: BuiAxisConfig(label: '°C'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Less overlap" subtitle="overlap 0.9 and opaque fills." route="/chart/ridgeline?variant=1" >}}
overlap 0.9 and opaque fills.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 0.9,
  fillOpacity: 0.9,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Wide bandwidth" subtitle="A fixed 5-unit bandwidth smooths the curves." route="/chart/ridgeline?variant=2" >}}
A fixed 5-unit bandwidth smooths the curves.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(sizes),
  value: (m) => m.value,
  group: (m) => m.group,
  bandwidth: 5.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Translucent fills" subtitle="Fill opacity 0.4 lets overlapping curves show through." route="/chart/ridgeline?variant=3" >}}
Fill opacity 0.4 lets overlapping curves show through.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  fillOpacity: 0.4,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Separated rows" subtitle="overlap 0.2 keeps each month in its own band." route="/chart/ridgeline?variant=4" >}}
overlap 0.2 keeps each month in its own band.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 0.2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Exam scores" subtitle="Four classes with a 3-point bandwidth and a labelled axis." route="/chart/ridgeline?variant=5" >}}
Four classes with a 3-point bandwidth and a labelled axis.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(classes),
  value: (m) => m.value,
  group: (m) => m.group,
  bandwidth: 3.0,
  xAxis: BuiAxisConfig(label: 'Score'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="Before and after curves with the tooltip hidden." route="/chart/ridgeline?variant=6" >}}
Before and after curves with the tooltip hidden.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Narrow bandwidth" subtitle="A 0.8 bandwidth keeps the sharp peaks of two commute hours." route="/chart/ridgeline?variant=7" >}}
A 0.8 bandwidth keeps the sharp peaks of two commute hours.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(commute),
  value: (m) => m.value,
  group: (m) => m.group,
  bandwidth: 0.8,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Customer ages" subtitle="Five plans with overlap 0.6." route="/chart/ridgeline?variant=8" >}}
Five plans with overlap 0.6.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(plans),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 0.6,
  xAxis: BuiAxisConfig(label: 'Age'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Heavy overlap" subtitle="overlap 1.2 piles the curves on top of each other." route="/chart/ridgeline?variant=9" >}}
overlap 1.2 piles the curves on top of each other.

```dart
BuiRidgeline<Measure>(
  data: BuiDataset.list(days),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 1.2,
  fillOpacity: 0.7,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiRidgeline`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `group` | `String Function(T row)` | *required* | Callback or accessor for group. |
| `bandwidth` | `double?` | `null` | Configures bandwidth. |
| `overlap` | `double` | `1.6` | Configures overlap. |
| `fillOpacity` | `double` | `0.75` | Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`). |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Ridgeline'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You compare the shape of one measure across many groups: salaries by department, temperatures by month, scores by school.
- The groups have a natural order (months, years, doses), so the stack reads as a story of change.
- Group sizes are large enough for a smooth estimate: dozens of values or more per group.
- You want a picture that is compact and a bit beautiful, and you have ten or twenty groups.

### When to Avoid

- Groups have very few values. A kernel estimate of five points is a guess in a nice dress. Show the points with a [beeswarm](../../distribution/beeswarm/) or [barcode](../../distribution/barcode/).
- You care about exact values or counts. The curve is a density, not a tally, and the heights are relative.
- Your data has hard limits (non-negative amounts, percentages). The kernel spills past the limit and shows density where no value can exist.
- You have only two or three groups. Overlaid or side-by-side [histograms](../../core/histogram/) are easier to compare.

## Reading & Practical Tips

- Read the horizontal position of a peak as the typical value for that group.
- Read the width of a curve as spread: a narrow hump is a consistent group, a wide one is a varied group.
- Because all curves share a scale, a taller curve is a more concentrated one. Compare heights as well as positions.
- Look for second humps. They usually mean two populations hiding in one group.
- Tooltips are off by default, because the picture is about shape. Pass `tooltip` if you need one.
- **Oversmoothing.** The default bandwidth assumes one bell. If a group has two peaks, pass a smaller `bandwidth`, otherwise the second one is melted away.
- **Smoothing past a boundary.** A distribution that cannot go below zero will show curve to the left of zero. The kernel does not know about your limits.
- **Reading overlap as data.** Curves reach into the row above because `overlap` says so. A curve that covers part of its neighbour is not hiding anything underneath, but a tall one can hide a short one: lower `overlap` when it does.
- **Tiny groups look as confident as large ones.** Every curve is a smooth shape whatever the sample size. Show group sizes in the labels if they differ a lot.

## Related Charts

- [Histogram](../../core/histogram/): When counts per bucket are what you need, and for one or two groups.
- [Beeswarm](../../distribution/beeswarm/): When groups are small and every observation should be visible.
- [Horizon](../../distribution/horizon/): When the thing that changes across rows is a time series, not a distribution.

