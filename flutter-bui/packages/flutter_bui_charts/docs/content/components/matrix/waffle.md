---
title: "Waffle"
weight: 40
description: "A grid of squares, filled in order, so a share of a whole is something you can count."
---

**Derived Chart · #40** · Family: [Matrix Charts](../) · Widget: `BuiWaffle` · **10 runnable examples**

A grid of squares, filled in order, so a share of a whole is something you can count.

{{< flutter-stage id="chart-stage" route="/chart/waffle?variant=0" height="460px" title="Waffle" subtitle="Energy mix" >}}

## Overview

Tell a room that 37% of its users are on mobile and the room nods. Show it a hundred squares with thirty-seven of them coloured in and the room *sees* it, because the human visual system is better at counting small things than at judging the angle of a pie slice. That is the whole case for the waffle chart.

It is the pie chart's friendlier cousin, named for the grid it looks like on the plate, and it has become a favourite of infographic designers and newsrooms. The classic form is ten rows by ten columns, so every square is exactly one percent, and the reader never needs a ruler or a calculator. It also survives the thing that quietly destroys pie charts, which is having an audience that cannot judge angles but can count.

It does have one limit worth knowing before you start: a waffle is a part-to-whole picture of a single whole. It shows you what share each category has, and nothing else. For that job it is hard to beat, for anything harder, it will politely stay quiet.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Energy mix" subtitle="100 squares, one per percent, filled in order." route="/chart/waffle?variant=0" open="true" >}}
100 squares, one per percent, filled in order.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (s) => s.$1,
  value: (s) => s.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="5 × 20" subtitle="A wide grid for a survey result." route="/chart/waffle?variant=1" >}}
A wide grid for a survey result.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(survey),
  name: (s) => s.$1,
  value: (s) => s.$2,
  rows: 5,
  columns: 20,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Small gaps" subtitle="Task status with almost no gap." route="/chart/waffle?variant=2" >}}
Task status with almost no gap.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(tasks),
  name: (s) => s.$1,
  value: (s) => s.$2,
  gap: 0.04,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Household budget" subtitle="Seven categories with the legend on the right." route="/chart/waffle?variant=3" >}}
Seven categories with the legend on the right.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(budget),
  name: (s) => s.$1,
  value: (s) => s.$2,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No legend or tooltip" subtitle="Device split drawn as bare squares." route="/chart/waffle?variant=4" >}}
Device split drawn as bare squares.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(devices),
  name: (s) => s.$1,
  value: (s) => s.$2,
  legend: BuiLegendConfig.hidden(),
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Seats" subtitle="A 7 × 20 grid with 140 squares, one per seat." route="/chart/waffle?variant=5" >}}
A 7 × 20 grid with 140 squares, one per seat.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(seats),
  name: (s) => s.$1,
  value: (s) => s.$2,
  rows: 7,
  columns: 20,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="A day in hours" subtitle="A 4 × 6 grid where each square is one hour." route="/chart/waffle?variant=6" >}}
A 4 × 6 grid where each square is one hour.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(dayHours),
  name: (s) => s.$1,
  value: (s) => s.$2,
  rows: 4,
  columns: 6,
  gap: 0.2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Progress strip" subtitle="A single row of twenty squares for 13 of 20 tests passed." route="/chart/waffle?variant=7" >}}
A single row of twenty squares for 13 of 20 tests passed.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list([('Complete', 13), ('Remaining', 7)]),
  name: (s) => s.$1,
  value: (s) => s.$2,
  rows: 1,
  columns: 20,
  gap: 0.25,
  legend: BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="20 × 20" subtitle="400 squares with a hair-thin gap for vaccination coverage." route="/chart/waffle?variant=8" >}}
400 squares with a hair-thin gap for vaccination coverage.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(vaccination),
  name: (s) => s.$1,
  value: (s) => s.$2,
  rows: 20,
  columns: 20,
  gap: 0.02,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Wide gaps" subtitle="Test results with gaps of 40% of a square." route="/chart/waffle?variant=9" >}}
Test results with gaps of 40% of a square.

```dart
BuiWaffle<(String, double)>(
  data: BuiDataset.list(results),
  name: (s) => s.$1,
  value: (s) => s.$2,
  gap: 0.4,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiWaffle`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `rows` | `int` | `10` | Primary data items rendered by the chart. |
| `columns` | `int` | `10` | Configures columns. |
| `gap` | `double` | `0.12` | Configures gap. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Waffle'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to show a handful of shares of one whole and have people take away the number: 12% of orders, 37% on mobile.
- The audience is general, or in a hurry, or both. Counting squares needs no training.
- You want a percentage to feel like people. A grid of a hundred can stand for a hundred users, and that is a different message from a slice.
- You have between two and six categories. That is where colours stay distinguishable and the blocks stay chunky.

### When to Avoid

- Differences between shares are small. Two blocks of 31 and 33 squares look alike, and the chart cannot help. A sorted bar chart is sharper.
- There are many categories. Past about six, colours blur and tiny categories shrink to one or two squares that nobody can find.
- You need to compare shares across several totals. The chart shows one whole at a time. Use a [Mekko](../../diagram/mekko/) when the size of the whole varies too.
- You need exactness beyond a square. At 10 by 10 the resolution is 1%. A share of 0.4% rounds to zero or to one full square, depending on the leftovers.

## Reading & Practical Tips

- Count squares of one colour. On the default 10 by 10 grid, each square is 1% of the whole.
- Read the grid in reading order: the first category in your data starts at the top left and the later ones follow.
- Compare blocks by how many rows they fill, not by area impressions. A block of 20 squares is two rows, easy to see.
- Hover a square for its category name, and use the legend to switch categories off.
- **Rounding is visible.** The squares sum to exactly the grid, but a category's share is rounded to the nearest square. On a 10 by 10 grid, 12.4% and 11.6% both become 12 squares.
- **Tiny categories.** A share below half a square can end up with zero squares or with one, depending on how the leftovers fall. Group tiny categories into "Other" so the chart is not deciding for you.
- **Order carries a message.** Blocks fill from the top left in data order, and the eye treats the first as the most important. Sort on purpose.
- **A waffle is not a time series.** Two waffles side by side for two periods are fine for a quick before-and-after, for more than two, switch to a chart whose axis is time.

## Related Charts

- [Mekko](../../diagram/mekko/): When the whole is not one thing: columns of different sizes, each split into shares.
- [Warped Waffle](../../diagram/warped-waffle/): When you want the same count-the-squares feeling in a shape that is not a plain grid.
- [Lollipop](../../category/lollipop/): When comparing the exact sizes of a few categories matters more than the count.

