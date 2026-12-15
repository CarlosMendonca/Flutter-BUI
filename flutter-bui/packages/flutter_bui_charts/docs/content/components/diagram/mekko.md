---
title: "Mekko"
weight: 32
description: "A stacked bar where the width of each column carries information too."
---

**Derived Chart · #32** · Family: [Diagram Charts](../) · Widget: `BuiMekko` · **10 runnable examples**

A stacked bar where the width of each column carries information too.

{{< flutter-stage id="chart-stage" route="/chart/mekko?variant=0" height="460px" title="Mekko" subtitle="Phone market" >}}

## Overview

Also called a Marimekko chart, Mekko answers "how big is each category?" via column width and "what is its mix?" via 100% stacked segment heights — making every block's 2D area proportional to its share of the grand total.

0%..100% vertical share scale, variable-width columns separated by configurable gap, outlined segment blocks with in-cell percentage labels, column totals below, and interactive segment legend rescaling.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Phone market" subtitle="Column width is each region's sales; heights split it by brand. Hover a block for its shares." route="/chart/mekko?variant=0" open="true" >}}
Column width is each region's sales; heights split it by brand. Hover a block for its shares.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Without labels" subtitle="show_values off leaves only the blocks." route="/chart/mekko?variant=1" >}}
show_values off leaves only the blocks.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  showValues: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="No gaps" subtitle="gap 0 joins the columns into one block." route="/chart/mekko?variant=2" >}}
gap 0 joins the columns into one block.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  gap: 0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Legend on the right" subtitle="Click a brand to hide it; the columns re-scale." route="/chart/mekko?variant=3" >}}
Click a brand to hide it; the columns re-scale.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Similar sizes" subtitle="Smaller totals give narrower columns." route="/chart/mekko?variant=4" >}}
Smaller totals give narrower columns.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(phones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Sales channels" subtitle="Products by channel." route="/chart/mekko?variant=5" >}}
Products by channel.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(productChannels),
  segments: const ['Online', 'Retail', 'Partners'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Department budgets" subtitle="Spend type within each department." route="/chart/mekko?variant=6" >}}
Spend type within each department.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(deptBudgets),
  segments: const ['Salaries', 'Tools', 'Campaigns', 'Travel'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Renewals and new" subtitle="Two segments per quarter." route="/chart/mekko?variant=7" >}}
Two segments per quarter.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(quarterMix),
  segments: const ['Renewals', 'New'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Twelve months" subtitle="Many thin columns with a 1 px gap." route="/chart/mekko?variant=8" >}}
Many thin columns with a 1 px gap.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(monthlyMekko),
  segments: const ['Web', 'App', 'Store'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  showValues: false,
  gap: 1,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="No legend" subtitle="Hover the blocks to read them." route="/chart/mekko?variant=9" >}}
Hover the blocks to read them.

```dart
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiMekko`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `segments` | `List<String>` | *required* | Configures segments. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row, int segmentIndex)` | *required* | Callback or accessor for value. |
| `showValues` | `bool` | `true` | Renders formatted numeric value labels directly on marks when enabled. |
| `gap` | `double` | `2.0` | Configures gap. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Mekko chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Both category size and internal composition matter together (regional market share, department spend mix, channel breakdown).
- Categories vary substantially in total volume.

### When to Avoid

- All columns have nearly identical totals — a standard 100% stacked bar is simpler.
- Data contains negative values or more than ~7 segments.

## Reading & Practical Tips

- Scan column widths first to see where most of the market or budget lives.
- Follow one segment colour across columns to compare mix, and judge block area for overall share.
- Click legend segments to toggle them; remaining segments and columns dynamically re-normalise.
- Place the primary segment of interest first so it rests on the flat 0% baseline.
- Set gap: 0 to join columns into a continuous mosaic.

## Related Charts

- [Waffle](../../matrix/waffle/): Displays part-to-whole shares as countable unit cells.
- [Sunburst](../../diagram/sunburst/): Displays multi-level nested hierarchies radially.
- [Sankey Matrix](../../hybrid/sankey-matrix/): Connects two categorical dimensions with explicit flow ribbons.

