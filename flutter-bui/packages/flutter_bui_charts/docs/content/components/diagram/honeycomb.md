---
title: "HoneyComb"
weight: 13
description: "A hexagon per thing, coloured by how it is doing, packed to fill the panel."
---

**Derived Chart · #13** · Family: [Diagram Charts](../) · Widget: `BuiHoneyComb` · **10 runnable examples**

A hexagon per thing, coloured by how it is doing, packed to fill the panel.

{{< flutter-stage id="chart-stage" route="/chart/honeycomb?variant=0" height="460px" title="HoneyComb" subtitle="Server load" >}}

## Overview

A rack of servers is a surprisingly hard thing to draw. Each host gets a pointy-top hexagon cell, coloured from your threshold steps, and packed into offset rows so the entire panel is filled without axes to decode.

Your eye lands on out-of-range cells in a fraction of a second while hexagons tile cleanly with uniform gaps.

Hexagons in offset rows, coloured by threshold, with the value and name inside when they fit. Missing values are greyed out.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Server load" subtitle="One hexagon per server, coloured by threshold; the grid fills the space." route="/chart/honeycomb?variant=0" open="true" >}}
One hexagon per server, coloured by threshold; the grid fills the space.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('web', 24, 1, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
  unit: '%',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Default thresholds" subtitle="Without thresholds, good below 80 and bad above." route="/chart/honeycomb?variant=1" >}}
Without thresholds, good below 80 and bad above.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('db', 12, 2, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Percentage thresholds" subtitle="Steps at 50% and 90% of a 2 000 GB range." route="/chart/honeycomb?variant=2" >}}
Steps at 50% and 90% of a 2 000 GB range.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('disk', 16, 3, 2000, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  max: 2000,
  unit: ' GB',
  thresholds: BuiThresholds.percentage([
    (double.negativeInfinity, Color(0xFF1E66F5)),
    (50, Color(0xFF8839EF)),
    (90, Color(0xFFD20F39)),
  ]),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Two decimals" subtitle="decimals fixes the value format." route="/chart/honeycomb?variant=3" >}}
decimals fixes the value format.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(loadAverages),
  name: (i) => i.name,
  value: (i) => i.value,
  decimals: 2,
  thresholds: BuiThresholds.absolute([
    (double.negativeInfinity, Color(0xFF40A02B)),
    (2.0, Color(0xFFD20F39)),
  ]),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Nine columns" subtitle="columns sets the grid width." route="/chart/honeycomb?variant=4" >}}
columns sets the grid width.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('pod', 18, 5, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  columns: 9,
  thresholds: serverSteps,
  unit: '%',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Eighty services" subtitle="Labels hide when cells get small; hover to read them." route="/chart/honeycomb?variant=5" >}}
Labels hide when cells get small; hover to read them.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('svc', 80, 6, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Three cells" subtitle="A few large cells." route="/chart/honeycomb?variant=6" >}}
A few large cells.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list([('api', 42), ('web', 77), ('worker', 93)]),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
  unit: '%',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Up or down" subtitle="0 and 1 as red and green." route="/chart/honeycomb?variant=7" >}}
0 and 1 as red and green.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('check', 20, 7, 1, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: BuiThresholds.absolute([
    (double.negativeInfinity, Color(0xFFD20F39)),
    (1.0, Color(0xFF40A02B)),
  ]),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Endpoint latency" subtitle="Millisecond steps at 100 and 300." route="/chart/honeycomb?variant=8" >}}
Millisecond steps at 100 and 300.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(endpoints),
  name: (i) => i.name,
  value: (i) => i.value,
  unit: ' ms',
  thresholds: BuiThresholds.absolute([
    (double.negativeInfinity, Color(0xFF40A02B)),
    (100.0, Color(0xFFDF8E1D)),
    (300.0, Color(0xFFD20F39)),
  ]),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Missing values" subtitle="Cells with no value are greyed out." route="/chart/honeycomb?variant=9" >}}
Cells with no value are greyed out.

```dart
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(hostsWithMissing),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
  unit: '%',
)
```
{{< /flutter-variant >}}

## API Reference (`BuiHoneyComb`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `thresholds` | `BuiThresholds?` | `null` | Stepped absolute or percentage threshold bands for visual reference and coloring. |
| `min` | `double` | `0.0` | Lower bound override for the value domain. |
| `max` | `double` | `100.0` | Upper bound override for the value domain. |
| `decimals` | `int?` | `null` | Fixed decimal precision used when formatting numeric labels. |
| `unit` | `String` | `''` | Display unit suffix applied to formatted values and axis labels. |
| `columns` | `int?` | `null` | Configures columns. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'HoneyComb chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have tens to a few hundred similar things (hosts, pods, sensors, stores) and want the state of the whole set at a glance.
- The question is "which ones are out of range?", not "what is the exact value?".
- You have natural thresholds, such as good under 80% and bad above, and a colour per step is enough resolution.
- You need the layout to adapt to whatever size the panel is: the grid shape recomputes itself.

### When to Avoid

- You need to compare values precisely. Colour is a poor measuring tool — use Bar Gauge or Lollipop.
- The order of items carries meaning, such as time — use Status History for samples over time.
- You have thousands of cells where each becomes a few pixels — use Heatmap instead.
- You want to see a distribution — use Histogram.

## Reading & Practical Tips

- Look at the colour field first. A mostly uniform panel is good news; ask which cells stand out.
- Find the outliers. Order is data order, so sort your data (by region, rack, or value) if you want outliers to cluster.
- Read the labels where they fit: the value on top and the name below. Hover smaller cells for full details.
- Grey cells have no finite value — treat non-reporting hosts separately from healthy ones.
- Data order is layout order: cells fill left to right, row by row.
- Odd rows shift right by half a cell, so vertical alignment does not imply a shared column.
- Resizing reflows the grid unless columns is fixed explicitly.
- Default thresholds are good below 80 and bad above; invert them for metrics like free disk or battery.

## Related Charts

- [Status History](../../core/status-history/): When you need the state of each item over time, not just now.
- [Waffle](../../matrix/waffle/): When you need to count units that make up a share, not diagnose individual items.
- [Bar Gauge](../../core/bar-gauge/): When values need to be compared by length rather than colour.

