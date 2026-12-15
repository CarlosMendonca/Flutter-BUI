---
title: "Pareto"
weight: 20
description: "Bars sorted from biggest to smallest, with a running total that shows where the problem really lives."
---

**Derived Chart · #20** · Family: [Quality Charts](../) · Widget: `BuiPareto` · **10 runnable examples**

Bars sorted from biggest to smallest, with a running total that shows where the problem really lives.

{{< flutter-stage id="chart-stage" route="/chart/pareto?variant=0" height="460px" title="Pareto" subtitle="Defect causes" >}}

## Overview

Named after Vilfredo Pareto and popularized in quality engineering by Joseph Juran, the Pareto chart separates the vital few causes from the trivial many by pairing descending count bars on the left axis with a 0..100% cumulative curve and cutoff line on the right axis.

Automatically sorts input categories largest-first, plots bars against the left Y scale, overlays a cumulative percentage polyline with point markers against a right-hand 0..100% axis, and draws a dashed horizontal cutoff at `threshold` (default 80%).

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Defect causes" subtitle="Bars sorted largest first and the cumulative share; the dashed line marks 80%." route="/chart/pareto?variant=0" open="true" >}}
Bars sorted largest first and the cumulative share; the dashed line marks 80%.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(defects),
  name: (d) => d.cause,
  value: (d) => d.count,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Labels and 90% line" subtitle="Counts written on the bars and a 90% threshold." route="/chart/pareto?variant=1" >}}
Counts written on the bars and a 90% threshold.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(defects),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 90,
  color: const Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Support tickets" subtitle="Which areas cause most tickets." route="/chart/pareto?variant=2" >}}
Which areas cause most tickets.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(tickets),
  name: (d) => d.cause,
  value: (d) => d.count,
  lineColor: const Color(0xFFDF8E1D),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="No legend or tooltip" subtitle="The defect chart with only bars and lines." route="/chart/pareto?variant=3" >}}
The defect chart with only bars and lines.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(defects),
  name: (d) => d.cause,
  value: (d) => d.count,
  legend: const BuiLegendConfig.hidden(),
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Legend on the right" subtitle="Order returns with the legend beside the plot." route="/chart/pareto?variant=4" >}}
Order returns with the legend beside the plot.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(returns),
  name: (d) => d.cause,
  value: (d) => d.count,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Returns at 70%" subtitle="Custom colours, labels and a 70% threshold." route="/chart/pareto?variant=5" >}}
Custom colours, labels and a 70% threshold.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(returns),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 70,
  color: const Color(0xFF04A5E5),
  lineColor: const Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Machine downtime" subtitle="Ten machines, minutes lost, with labels and a 75% line." route="/chart/pareto?variant=6" >}}
Ten machines, minutes lost, with labels and a 75% line.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(downtime),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 75,
  color: const Color(0xFFFE640B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Three causes" subtitle="Complaints where one cause is already 70%." route="/chart/pareto?variant=7" >}}
Complaints where one cause is already 70%.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(few),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 90,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Twelve categories" subtitle="A long tail of tenant complaints against a 60% line." route="/chart/pareto?variant=8" >}}
A long tail of tenant complaints against a 60% line.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(complaints),
  name: (d) => d.cause,
  value: (d) => d.count,
  threshold: 60,
  color: const Color(0xFF40A02B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Small batch" subtitle="Only seven defects in a batch, with a 95% threshold." route="/chart/pareto?variant=9" >}}
Only seven defects in a batch, with a 95% threshold.

```dart
BuiPareto<Defect>(
  data: BuiDataset.list(batch),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 95,
  lineColor: const Color(0xFF7287FD),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiPareto`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `threshold` | `double` | `80.0` | Configures threshold. |
| `color` | `Color?` | `null` | Configures color. |
| `lineColor` | `Color?` | `null` | Configures line color. |
| `showValues` | `bool` | `false` | Renders formatted numeric value labels directly on marks when enabled. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Pareto chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have defect counts, downtime minutes, customer complaints, or cost categories and need to prioritize fixes.
- You want to demonstrate visually that a handful of causes drive most of the impact.
- Categories are discrete, mutually exclusive, and additive.

### When to Avoid

- Categories have an inherent order such as months or age brackets — use Histogram or a bar chart.
- Values are rates or averages that cannot be summed meaningfully into 100%.
- Single incidents are double-counted across multiple overlapping categories.

## Reading & Practical Tips

- Read the tallest bars on the left to identify the largest individual contributors.
- Check the slope of the cumulative curve: a steep initial rise confirms a strong vital-few concentration.
- Find where the cumulative curve crosses the dashed threshold line — bars to the left form your priority list.
- Weight by cost or lost minutes rather than raw count when rare failures are much more expensive.
- Bucket dozens of single-occurrence tail items into an "Other" category to keep labels legible.
- Adjust `threshold` (`70`, `80`, `90`, `95`) to match your engineering target.

## Related Charts

- [Histogram](../../core/histogram/): When X is a continuous numeric variable rather than ranked categories.
- [Control Chart](../../quality/control-chart/): When checking whether a process is stable over time.
- [Ishikawa](../../diagram/ishikawa/): When brainstorming root-cause branches behind the top Pareto bar.

