---
title: "Warped Waffle"
weight: 43
description: "A waffle chart bent into a ring: a fixed number of cells, shared out by value, filled around the circle."
---

**Derived Chart · #43** · Family: [Diagram Charts](../) · Widget: `BuiWarpedWaffle` · **10 runnable examples**

A waffle chart bent into a ring: a fixed number of cells, shared out by value, filled around the circle.

{{< flutter-stage id="chart-stage" route="/chart/warped-waffle?variant=0" height="460px" title="Warped Waffle" subtitle="Energy mix" >}}

## Overview

A waffle chart is a grid of 100 squares in which 37 are one colour. It is the pie chart for people who have been told that pie charts are bad, and it has one real virtue: you can count. Nobody has ever had to estimate an angle to find out that 37 squares are 37 per cent.

A warped waffle takes the same idea and wraps the grid around a circle. The rows become rings, the columns become sectors, and the whole thing ends up looking like a radar screen or a dartboard that has been taught about percentages. It is a good deal more decorative than a square grid, and you should say so out loud before anyone else does.

That makes it a chart for dashboards, report covers and the middle of a slide where the number in the hole is the headline. It is a poor choice for a technical appendix. But as a "here is the split, and here is the total" graphic it is hard to beat, because the cells are still countable and the middle is empty enough to carry the figure that matters.

A waffle bent into a ring. Cells fill sector by sector, so each category takes a slice. Shares use the same largest-remainder rounding as `<Waffle>`. Hidden categories give their cells to the rest. The centre shows the total.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Energy mix" subtitle="A waffle bent into a ring: 100 cells over 5 rings and 20 sectors, filled around." route="/chart/warped-waffle?variant=0" open="true" >}}
A waffle bent into a ring: 100 cells over 5 rings and 20 sectors, filled around.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.$1,
  value: (i) => i.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="No hole" subtitle="hole 0 fills to the centre." route="/chart/warped-waffle?variant=1" >}}
hole 0 fills to the centre.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.$1,
  value: (i) => i.$2,
  hole: 0.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Thin ring" subtitle="Two rings of 50 sectors." route="/chart/warped-waffle?variant=2" >}}
Two rings of 50 sectors.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.$1,
  value: (i) => i.$2,
  rings: 2,
  sectors: 50,
  hole: 0.6,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="No gaps" subtitle="gap 0." route="/chart/warped-waffle?variant=3" >}}
gap 0.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.$1,
  value: (i) => i.$2,
  gap: 0.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Survey" subtitle="Three answers." route="/chart/warped-waffle?variant=4" >}}
Three answers.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(const [('Yes', 62), ('No', 31), ('Undecided', 7)]),
  name: (i) => i.$1,
  value: (i) => i.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Coarse cells" subtitle="24 large cells." route="/chart/warped-waffle?variant=5" >}}
24 large cells.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.$1,
  value: (i) => i.$2,
  rings: 3,
  sectors: 8,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Fine cells" subtitle="400 small cells." route="/chart/warped-waffle?variant=6" >}}
400 small cells.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.$1,
  value: (i) => i.$2,
  rings: 10,
  sectors: 40,
  gap: 0.2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Legend on the right" subtitle="Click a status to hide it; the rest re-share the cells." route="/chart/warped-waffle?variant=7" >}}
Click a status to hide it; the rest re-share the cells.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(statuses),
  name: (i) => i.$1,
  value: (i) => i.$2,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Eight teams" subtitle="More categories." route="/chart/warped-waffle?variant=8" >}}
More categories.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(teams),
  name: (i) => i.$1,
  value: (i) => i.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Used and free" subtitle="Two parts." route="/chart/warped-waffle?variant=9" >}}
Two parts.

```dart
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(const [('Used', 73), ('Free', 27)]),
  name: (i) => i.$1,
  value: (i) => i.$2,
  rings: 4,
  sectors: 25,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiWarpedWaffle`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `rings` | `int` | `5` | Configures rings. |
| `sectors` | `int` | `20` | Configures sectors. |
| `hole` | `double` | `0.35` | Configures hole. |
| `gap` | `double` | `0.12` | Configures gap. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Warped Waffle chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You want to show **parts of a whole** with a handful of categories, and a number or a label in the middle is part of the message.
- The reader may want to count: 62 of 100 patients, 17 of 100 servers. The cell grid makes small shares tangible in a way that an angle does not.
- The chart sits on a dashboard or a cover slide, where the ring shape fits the layout better than a rectangle and a little decoration is welcome.

### When to Avoid

- You need to compare shares accurately between two charts. The cells grow outward, so equal counts do not always look equal. Use a [waffle](../../matrix/waffle/) or a bar chart.
- There are more than about six categories. The slices get thin and the colours run out, at which point a sorted bar chart does a better job.
- A share is under one cell (1% with 100 cells). It rounds to zero cells and silently vanishes. Increase `rings` or `sectors`, or show it in a table.
- The values are not parts of one whole (for example, each is a separate percentage of something else).

## Reading & Practical Tips

- Read the centre first: it holds the total, or **shown** if some categories are hidden.
- Pick a colour and count its cells. With the default 5 by 20 layout, each cell is 1% of the whole.
- Follow the colour around the ring. Each category is a continuous run, so you can see where one ends and the next begins.
- Hover a cell for the category name, its value, its share and how many cells it was given. Click a legend entry to hide a category and the rest refill the ring.
- **Rounding hides small values.** With 100 cells a value under 0.5% may get no cell. The total in the middle will still include it.
- **Cells are not equal in area.** Outer cells are bigger. Count cells, do not compare areas, and never compare two warped waffles by eye.
- **The ring is sorted by your input order.** Categories fill the ring in the order they appear, so sort the data if you want the biggest first.
- **Hiding a category re-shares the cells.** After a legend click, the remaining categories get more cells each. The middle label changes to **shown** to tell you the total no longer includes everything.
- **Very large holes.** A hole above about 0.7 leaves rings too thin to read. The hole is clamped at 0.9 and that is still too much.

## Related Charts

- [Waffle](../../matrix/waffle/): The square version: cells are equal in area and easier to compare across charts.
- [Sunburst](../../diagram/sunburst/): When the parts have sub-parts and you want a ring with more than one level.
- [Mekko](../../diagram/mekko/): When the whole itself differs in size between groups and you need both size and mix.

