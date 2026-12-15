---
title: "Arc Diagram"
weight: 51
description: "Nodes on a single line, with a half-circle arc for every link between them."
---

**Derived Chart · #51** · Family: [Diagram Charts](../) · Widget: `BuiArcDiagram` · **10 runnable examples**

Nodes on a single line, with a half-circle arc for every link between them.

{{< flutter-stage id="chart-stage" route="/chart/arc-diagram?variant=0" height="460px" title="Arc Diagram" subtitle="Shared scenes" >}}

## Overview

Network diagrams have a reputation. You feed them forty nodes and a few hundred edges and get back a hairball: a glossy, force-directed tangle that looks impressive in a slide and answers no question at all. Everyone has seen one. Everyone has nodded at one. Nobody has ever read one.

An [arc diagram](https://en.wikipedia.org/wiki/Arc_diagram) makes a deal with you. It takes away the freedom to put nodes anywhere and lays them out in a row, like beads on a string. Each link becomes a semicircle hung over the line between its two ends. Short arcs join neighbours, tall arcs join distant things, and because the order of the nodes is something *you* chose, the picture is only as tangled as your ordering is. Martin Wattenberg used the form in 2002 to show repeated structure inside strings, such as the repeats in a piece of music, and it has been quietly useful ever since for anything that has a natural order: chapters of a book, positions in a genome, steps in a process, names sorted by date.

That is the whole trick. A force layout hides the order and shows you a shape. An arc diagram keeps the order and shows you the links. If your nodes have a sequence, the links *across* that sequence are usually the interesting part, and now they are the only part.

Nodes sit on a line in the order they first appear, sized by their total weight. Arcs are half-circles above the line, flattened when they would not fit. Labels alternate between two rows when they would overlap.

Zoom: hold Ctrl (Cmd on macOS) and scroll, or pinch, to zoom about the pointer. Drag a rectangle to zoom into it, Shift and drag to pan, and double-click to reset.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Shared scenes" subtitle="Nodes on a line, arcs sized by weight and coloured by source. Hover an arc or a node." route="/chart/arc-diagram?variant=0" open="true" >}}
Nodes on a line, arcs sized by weight and coloured by source. Hover an arc or a node.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(scenes),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Unweighted" subtitle="Without value every link counts as 1." route="/chart/arc-diagram?variant=1" >}}
Without value every link counts as 1.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(scenes),
  source: (e) => e.from,
  target: (e) => e.to,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Module imports" subtitle="A dependency graph read left to right." route="/chart/arc-diagram?variant=2" >}}
A dependency graph read left to right.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(moduleImports),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Flight routes" subtitle="Airports linked by weekly flights." route="/chart/arc-diagram?variant=3" >}}
Airports linked by weekly flights.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(flightRoutes),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="A chain" subtitle="Neighbours only." route="/chart/arc-diagram?variant=4" >}}
Neighbours only.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(chainEdges),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="A hub" subtitle="One node links to all others." route="/chart/arc-diagram?variant=5" >}}
One node links to all others.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(hubEdges),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Twenty nodes" subtitle="Labels alternate rows when crowded." route="/chart/arc-diagram?variant=6" >}}
Labels alternate rows when crowded.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(twentyNodeEdges),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Citations" subtitle="Newer papers citing older ones." route="/chart/arc-diagram?variant=7" >}}
Newer papers citing older ones.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(citations),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="One link" subtitle="The smallest case." route="/chart/arc-diagram?variant=8" >}}
The smallest case.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(const [Edge('Alice', 'Bob', 4)]),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="No tooltip" subtitle="Shapes only." route="/chart/arc-diagram?variant=9" >}}
Shapes only.

```dart
BuiArcDiagram<Edge>(
  data: BuiDataset.list(scenes),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiArcDiagram`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `source` | `String Function(T row)` | *required* | Callback or accessor for source. |
| `target` | `String Function(T row)` | *required* | Callback or accessor for target. |
| `value` | `double Function(T row)?` | `null` | Callback or accessor for value. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheelAndDrag` | Camera wheel and marquee drag-zoom interaction mode. |
| `semanticLabel` | `String` | `'Arc Diagram chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- Your nodes have a **natural order** and you want to see which ones are linked across it: chapters that reference each other, genome positions that interact, versions that depend on older versions.
- A force-directed layout of the same data would be a hairball, and you have already tried it. Moving the same graph onto a line costs you the freedom of position and pays you back in legibility.
- You want to compare *distances* between linked nodes. Short arcs versus tall arcs is a question the chart answers without being asked.
- The graph is moderately dense (tens of nodes, tens to a couple of hundred links) and you can sort it into an order that means something.

### When to Avoid

- The order is arbitrary. If the nodes are first-seen-in-the-CSV order, tall arcs will look like findings and they are accidents of the file.
- You need to see direction. Every arc bows upward whichever way the link points, and the only cue is the colour of the source. Use [Sankey](../../flow/sankey/) or a [chord diagram](../../diagram/chord-diagram/) when who-to-whom matters.
- You have hundreds of nodes. There is a limit to how many labels fit on a line, and the chart will start staggering them on two levels well before that.
- You want to find communities or hubs by structure alone. Without a good ordering, an arc diagram cannot cluster. A [node graph](../../core/node-graph/) can.

## Reading & Practical Tips

- Read along the baseline first: that is the order, and it carries the meaning. Left to right might be time, position, or whatever you sorted by.
- Look at arc height. A tall arc is a link between nodes far apart in the order. A run of tiny arcs is a neighbourhood talking to itself.
- Follow colour for direction. Each arc takes its source's colour, so a rainbow of arcs landing on one node means many different sources point at it.
- Judge importance by dot size and arc thickness: dots scale with total value touching the node, strokes with the value of that single link.
- Hover an arc for its source, target and value, or a dot for the node's total.
- **Order is the chart.** Nodes appear in first-seen order, source column first within each row. Sort your rows deliberately or you are drawing your data entry habits.
- **Self-links and non-positive values vanish.** A node that only links to itself will not appear, and a zero or negative value drops the whole link, not just its width.
- **Duplicate rows stack.** Two rows with the same pair draw two arcs in the same place. Sum them yourself if you want one thicker arc.
- **Direction is weak.** The arc always goes up, never has an arrowhead, and is coloured by source. If direction is the point, pick a chart that shows it.
- **Tall arcs get squashed.** When the widest arc would not fit, every arc is flattened equally. Heights stay comparable, but they are no longer semicircles.

## Related Charts

- [Chord Diagram](../../diagram/chord-diagram/): Same links, but nodes sit on a circle, so no order is implied and direction can be shown.
- [Sankey](../../flow/sankey/): When the links carry amounts that flow one way and you want the widths to add up.
- [Node Graph](../../core/node-graph/): When the layout should come from the structure of the links, not from an order you imposed.

