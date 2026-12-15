---
title: "Sunburst"
weight: 56
description: "A hierarchy as concentric rings, where each slice's angle is its share of its parent."
---

**Derived Chart · #56** · Family: [Diagram Charts](../) · Widget: `BuiSunburst` · **10 runnable examples**

A hierarchy as concentric rings, where each slice's angle is its share of its parent.

{{< flutter-stage id="chart-stage" route="/chart/sunburst?variant=0" height="460px" title="Sunburst" subtitle="Repository size" >}}

## Overview

A [pie chart](https://en.wikipedia.org/wiki/Pie_chart) has one level. That is both its charm and its problem: ask it about a company's revenue by region, and it is fine. Ask it about revenue by region, then product, then plan, and you are suddenly looking at three pies and a headache. A sunburst is what you get when you decide that a pie chart should have children.

The centre is the whole. The first ring splits it into its top-level parts, the way a normal pie would. The second ring splits each of those parts in turn, directly outside its parent and within the same angular span, and so on, ring after ring. A slice's angle is its share of the parent, and its position tells you what it belongs to. The form goes back to John Stasko's work on space-filling hierarchy displays around 2000, and became popular for exactly one reason: it fits a lot of structure into a circle and still looks good on a poster.

In bui-charts it is also clickable. Click a slice and it becomes the new centre, with its descendants filling the rings. Click the centre to climb back out. That is the difference between a nice picture and a thing you can actually explore.

Rows with the same path add up; parents are the sum of their children. Colours follow the top-level branch and get lighter with depth. Click a slice to make it the centre; click the centre to go back up. The tooltip shows the value, the share of the parent and the share of the total.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Repository size" subtitle="Rings go from folders to subfolders; click a slice to zoom in and the centre to zoom out." route="/chart/sunburst?variant=0" open="true" >}}
Rings go from folders to subfolders; click a slice to zoom in and the centre to zoom out.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.$1,
  value: (l) => l.$2,
  root: 'repo',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Two rings" subtitle="levels caps how many rings are drawn." route="/chart/sunburst?variant=1" >}}
levels caps how many rings are drawn.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.$1,
  value: (l) => l.$2,
  levels: 2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Monthly budget" subtitle="Categories and items." route="/chart/sunburst?variant=2" >}}
Categories and items.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(monthlyBudget),
  path: (l) => l.$1,
  value: (l) => l.$2,
  root: 'Budget',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="World population" subtitle="A dot separator and a custom root label." route="/chart/sunburst?variant=3" >}}
A dot separator and a custom root label.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(populationM),
  path: (l) => l.$1,
  value: (l) => l.$2,
  separator: '.',
  root: 'World (M)',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Headcount" subtitle="Departments, groups and teams." route="/chart/sunburst?variant=4" >}}
Departments, groups and teams.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(orgTree),
  path: (l) => l.$1,
  value: (l) => l.$2,
  root: 'Headcount',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="One level" subtitle="A flat list makes a donut." route="/chart/sunburst?variant=5" >}}
A flat list makes a donut.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(browsers),
  path: (l) => l.$1,
  value: (l) => l.$2,
  root: 'Browsers',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Deep tree" subtitle="Up to four levels with repeated paths summed." route="/chart/sunburst?variant=6" >}}
Up to four levels with repeated paths summed.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(deepLeaves),
  path: (l) => l.$1,
  value: (l) => l.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Revenue by city" subtitle="Region, country and city." route="/chart/sunburst?variant=7" >}}
Region, country and city.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(cityRevenue),
  path: (l) => l.$1,
  value: (l) => l.$2,
  root: 'Revenue',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No tooltip" subtitle="Labels only." route="/chart/sunburst?variant=8" >}}
Labels only.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.$1,
  value: (l) => l.$2,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Small" subtitle="Labels drop out as slices shrink." route="/chart/sunburst?variant=9" >}}
Labels drop out as slices shrink.

```dart
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.$1,
  value: (l) => l.$2,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiSunburst`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `path` | `String Function(T row)` | *required* | Callback or accessor for path. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `separator` | `String` | `'/'` | Configures separator. |
| `root` | `String` | `'Total'` | Configures root. |
| `levels` | `int?` | `null` | Configures levels. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Sunburst chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You have a **hierarchy with sizes** and want to see the shape of the whole *and* drill into parts: sales by region, product and plan. Budget by division and project.
- There are two to four levels and each has a handful of children. That is where the rings stay readable.
- Parts of a whole is the story, and the nesting matters: what belongs to what is as important as how big it is.
- The audience will click. The drill-down centre makes this a tool for exploration, not only a picture.

### When to Avoid

- You need to compare sizes precisely. Angles are harder to judge than lengths, and the same angle looks bigger on an outer ring. Use [Icicle](../../flow/icicle/) or a bar chart.
- The tree is deep (more than five levels) or very lopsided. The outer rings become tangles of slivers.
- The data is not nested. A sunburst of one level is a pie chart with extra steps.
- Values can be negative or zero in meaningful ways. Non-positive rows are dropped, so they cannot be shown.

## Reading & Practical Tips

- Start in the centre: that is the whole, with its name and total printed in the hole.
- Read the first ring as an ordinary pie. Each slice is a top-level group. Its colour is the family colour for everything beneath it.
- Move outward. A slice's children sit directly outside it within its angle. Pale wedges are deeper levels.
- Click any wedge to make it the centre and give its children the full circle. Click the centre to go back up one level.
- Hover for value, share of parent and share of total.
- **The path is the structure.** `Plants/Herbs` and `plants/herbs` are different nodes. The chart splits on the separator and trims spaces, but it does not change case.
- **Angle is the encoding, not area.** An outer-ring wedge with the same angle covers more area than an inner one, and looks bigger than it is.
- **Non-positive values vanish.** A row with a zero or negative value is dropped, and so is its path if nothing else shares it.
- **Wedges under about 0.002 radians are not drawn.** A tiny slice is not a bug. Zoom in by clicking its parent.
- **Order is first appearance.** Siblings are placed in the order the data introduces them, so sort your rows if you want them ranked by size.

## Related Charts

- [Icicle](../../flow/icicle/): The same tree as rows of blocks. Widths are easier to compare than angles.
- [Mekko](../../diagram/mekko/): When you only have two levels and want area to carry the answer.
- [Waffle](../../matrix/waffle/): When you want a single level and need people to count units, not judge angles.

