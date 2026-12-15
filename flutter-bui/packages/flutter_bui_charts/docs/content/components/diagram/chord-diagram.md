---
title: "Chord Diagram"
weight: 49
description: "Groups arranged on a circle, with ribbons showing how much flows between each pair, in both directions."
---

**Derived Chart · #49** · Family: [Diagram Charts](../) · Widget: `BuiChordDiagram` · **10 runnable examples**

Groups arranged on a circle, with ribbons showing how much flows between each pair, in both directions.

{{< flutter-stage id="chart-stage" route="/chart/chord-diagram?variant=0" height="460px" title="Chord Diagram" subtitle="Migration between regions" >}}

## Overview

Some questions are not about where things end up but about who is trading with whom. Migration between countries, calls between departments, money between banks, users switching between apps: every group sends to every other, and also receives. A table of this is a square matrix, and a square matrix of twelve by twelve is an exercise in eye strain.

A [chord diagram](https://en.wikipedia.org/wiki/Chord_diagram_%28information_visualization%29) bends that matrix into a circle. Each group gets an arc whose length is how much it sends out. Inside the circle, a ribbon joins each pair of groups, and its width at each end is how much goes in that direction. The ribbons cross in the middle, which looks messy and is the entire point: the picture tells you immediately which pairs are tightly connected and which barely speak.

The form became popular in the genomics world through Circos, and spread from there to anything with a matrix and a designer. It is the one chart here that is both a serious tool for the right data and the most photographed thing in a pitch deck. Use it for the first reason.

Each group's arc is its outflow. One ribbon joins each pair; its two ends are the flows each way, and it takes the colour of the larger side. The diagonal draws ribbons back into the same group.

Zoom: hold Ctrl (Cmd on macOS) and scroll, or pinch on a trackpad, to zoom about the pointer. Drag to pan once zoomed in, and double-click to reset.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Migration between regions" subtitle="Each arc is a region's outflow; ribbons join both directions. Hover to compare." route="/chart/chord-diagram?variant=0" open="true" >}}
Each arc is a region's outflow; ribbons join both directions. Hover to compare.

```dart
BuiChordDiagram(
  names: const ['Africa', 'Americas', 'Asia', 'Europe', 'Oceania'],
  matrix: migrationMatrix,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Wider gaps" subtitle="pad_angle 8° separates the groups." route="/chart/chord-diagram?variant=1" >}}
pad_angle 8° separates the groups.

```dart
BuiChordDiagram(
  names: regions,
  matrix: migrationMatrix,
  padAngle: 8.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Faint ribbons" subtitle="ribbon_opacity 0.3." route="/chart/chord-diagram?variant=2" >}}
ribbon_opacity 0.3.

```dart
BuiChordDiagram(
  names: regions,
  matrix: migrationMatrix,
  ribbonOpacity: 0.3,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="With a legend" subtitle="Click a region to remove it." route="/chart/chord-diagram?variant=3" >}}
Click a region to remove it.

```dart
BuiChordDiagram(
  names: regions,
  matrix: migrationMatrix,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Trade flows" subtitle="Six partners." route="/chart/chord-diagram?variant=4" >}}
Six partners.

```dart
BuiChordDiagram(
  names: const ['USA', 'China', 'EU', 'Japan', 'Mexico', 'Canada'],
  matrix: tradeMatrix,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Three groups" subtitle="A small matrix." route="/chart/chord-diagram?variant=5" >}}
A small matrix.

```dart
BuiChordDiagram(
  names: const ['Red', 'Green', 'Blue'],
  matrix: const [0, 4, 2, 3, 0, 5, 1, 6, 0],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Co-usage" subtitle="A symmetric matrix: equal both ways." route="/chart/chord-diagram?variant=6" >}}
A symmetric matrix: equal both ways.

```dart
BuiChordDiagram(
  names: const ['Rust', 'Go', 'Python', 'TypeScript', 'Java'],
  matrix: symmetricMatrix,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Ten groups" subtitle="Thin arcs with a 1° gap." route="/chart/chord-diagram?variant=7" >}}
Thin arcs with a 1° gap.

```dart
BuiChordDiagram(
  names: const ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'],
  matrix: tenByTenMatrix,
  padAngle: 1.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Self links" subtitle="The diagonal draws ribbons that return to their own group." route="/chart/chord-diagram?variant=8" >}}
The diagonal draws ribbons that return to their own group.

```dart
BuiChordDiagram(
  names: const ['Team A', 'Team B', 'Team C'],
  matrix: const [5, 2, 1, 1, 6, 2, 3, 1, 4],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="One-way flows" subtitle="Flows in only one direction." route="/chart/chord-diagram?variant=9" >}}
Flows in only one direction.

```dart
BuiChordDiagram(
  names: const ['Source', 'Hub', 'Sink', 'Edge'],
  matrix: const [0, 8, 0, 2, 0, 0, 7, 1, 0, 0, 0, 0, 0, 3, 1, 0],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiChordDiagram`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `names` | `List<String>` | *required* | Configures names. |
| `matrix` | `List<double>` | *required* | Configures matrix. |
| `padAngle` | `double` | `2.0` | Configures pad angle. |
| `ribbonOpacity` | `double` | `0.65` | Configures ribbon opacity. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheel` | Camera wheel and marquee drag-zoom interaction mode. |
| `semanticLabel` | `String` | `'Chord Diagram chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You have a **matrix of flows or relations between the same set of groups**: trade, migration, calls, transfers, co-occurrence.
- Flows go in both directions and both matter. The two ends of each ribbon have separate widths.
- The number of groups is small, say 4 to 12. Each group is an arc and each pair a ribbon.
- You want to see at a glance which group is the hub, which pairs are strong and which groups are isolated.

### When to Avoid

- Flows run one way through stages. A [Sankey](../../flow/sankey/) is clearer, with source on the left and destination on the right.
- You need to read exact values. Ribbon widths are hard to compare across the circle. Use a [sankey matrix](../../hybrid/sankey-matrix/), which draws the same data as a grid of squares.
- You have more than a dozen groups or most cells are filled. The circle becomes a hairball, and a heatmap is better.
- Links connect positions inside long segments, as in a genome. [Circos](../../diagram/circos/) is the same idea with positions.

## Reading & Practical Tips

- Start with the arcs: a longer arc is a group that sends more.
- Pick a group and follow its ribbons out. Where a ribbon is wide at one end and thin at the other, the flow is lopsided.
- The ribbon takes the colour of the bigger sender. A ribbon in the colour of group A that ends in group B's arc means A sends more to B than B does to A.
- Hover an arc for total out and total in, and a ribbon for both directions. Click a legend entry to hide a group.
- **Row to column.** The matrix is read as from row to column. If your matrix is the other way round, transpose it, or the ribbon colours will point the wrong way.
- **Arc length is what a group sends.** A group that mostly receives has a small arc and many ribbons ending in other arcs. It is not that small groups are unimportant.
- **Ribbons are per pair.** Both directions share one ribbon, so you cannot hide one direction. If it is the net flow you care about, compute it first.
- **Wrong size, wrong order.** The `matrix` must be exactly $n \times n$ in row-major order. A matrix of the wrong length silently reads as zeros.
- **Order matters for readability.** Groups are laid out in input order. Put related groups next to each other to keep the crossings in the middle down.

## Related Charts

- [Sankey](../../flow/sankey/): When flows are one-directional and move through stages.
- [Sankey Matrix](../../hybrid/sankey-matrix/): When you need exact values for every pair of groups.
- [Arc Diagram](../../diagram/arc-diagram/): When the order of the nodes has a meaning, such as time, and links are sparse.
- [Circos](../../diagram/circos/): When links join positions along long segments instead of whole groups.

