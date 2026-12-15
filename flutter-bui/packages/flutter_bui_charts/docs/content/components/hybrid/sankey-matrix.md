---
title: "Sankey Matrix"
weight: 47
description: "A grid of squares sized by value, with a shrinking band behind each row showing how its total is spent as you move across."
---

**Derived Chart · #47** · Family: [Hybrid Charts](../) · Widget: `BuiSankeyMatrix` · **11 runnable examples**

A grid of squares sized by value, with a shrinking band behind each row showing how its total is spent as you move across.

{{< flutter-stage id="chart-stage" route="/chart/sankey-matrix?variant=0" height="460px" title="Sankey Matrix" subtitle="Migration" >}}

## Overview

Pairs a crossover-free origin-by-destination matrix of area-proportional squares with depleting horizontal flow bands and column-total header bars.

Source labels on the left, destination labels and total bars along the top, cell squares scaled by square root of value, and a pale row flow band narrowing left-to-right as each cell spends part of the row total.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (11)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Migration" subtitle="Rows are origins, columns destinations. The band leaving each row thins as its flow is spent." route="/chart/sankey-matrix?variant=0" open="true" >}}
Rows are origins, columns destinations. The band leaving each row thins as its flow is spent.

```dart
BuiSankeyMatrix(data: migration, source: (f) => f.from, target: (f) => f.to, value: (f) => f.amount)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Department spend" subtitle="Square area is the amount; hover for the shares of row, column and total." route="/chart/sankey-matrix?variant=1" >}}
Square area is the amount; hover for the shares of row, column and total.

```dart
BuiSankeyMatrix(data: spend, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Site traffic" subtitle="Visits by source and landing page. Bars above the columns are page totals." route="/chart/sankey-matrix?variant=2" >}}
Visits by source and landing page. Bars above the columns are page totals.

```dart
BuiSankeyMatrix(data: traffic, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Course grades" subtitle="Students per mark in each course." route="/chart/sankey-matrix?variant=3" >}}
Students per mark in each course.

```dart
BuiSankeyMatrix(data: grades, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Energy use" subtitle="Fuel into sector, in terawatt-hours." route="/chart/sankey-matrix?variant=4" >}}
Fuel into sector, in terawatt-hours.

```dart
BuiSankeyMatrix(data: energy, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Without values" subtitle="showValues off leaves only the squares." route="/chart/sankey-matrix?variant=5" >}}
showValues off leaves only the squares.

```dart
BuiSankeyMatrix(data: migration, showValues: false, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Legend on the right" subtitle="Click a row in the legend to hide it; the matrix re-scales." route="/chart/sankey-matrix?variant=6" >}}
Click a row in the legend to hide it; the matrix re-scales.

```dart
BuiSankeyMatrix(data: spend, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No legend" subtitle="Row names are already on the left." route="/chart/sankey-matrix?variant=7" >}}
Row names are already on the left.

```dart
BuiSankeyMatrix(data: traffic, legend: BuiLegendConfig.hidden(), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Twelve columns" subtitle="Wide matrices keep their squares readable." route="/chart/sankey-matrix?variant=8" >}}
Wide matrices keep their squares readable.

```dart
BuiSankeyMatrix(data: monthlyMatrix, showValues: false, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Sparse" subtitle="Empty cells stay empty." route="/chart/sankey-matrix?variant=9" >}}
Empty cells stay empty.

```dart
BuiSankeyMatrix(data: sparseFlows, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Two rows" subtitle="Even a pair of rows reads as a Sankey." route="/chart/sankey-matrix?variant=10" >}}
Even a pair of rows reads as a Sankey.

```dart
BuiSankeyMatrix(data: planTransitions, ...)
```
{{< /flutter-variant >}}

## API Reference (`BuiSankeyMatrix`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `source` | `String Function(T row)` | *required* | Callback or accessor for source. |
| `target` | `String Function(T row)` | *required* | Callback or accessor for target. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `showValues` | `bool` | `true` | Renders formatted numeric value labels directly on marks when enabled. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Sankey Matrix'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want a two-sided flow diagram where readers can compare exact numbers across rows and columns without crossing ribbons.
- Many source-target pairs are populated and a traditional Sankey would tangle.

### When to Avoid

- Flows pass through three or more sequential stages — use Alluvial or Sankey.
- Colour-only encoding without flow depletion bands suffices — use Heatmap.

## Reading & Practical Tips

- Read across a row to see where an origin spends its total; square area encodes flow magnitude.
- Watch the pale band behind each row narrow as flow is allocated across columns.
- Click legend entries to hide/isolate rows and dynamically rescale the remaining matrix.
- Square side grows with sqrt(value) so visual area remains strictly proportional to value.
- Hover any square for exact shares of its row, column, and grand total.

## Related Charts

- [Sankey](../../flow/sankey/): Uses continuous ribbons across arbitrary multi-hop stages.
- [Heatmap](../../core/heatmap/): Encodes matrix magnitudes by colour tone rather than square area.

