---
title: "Node Graph"
weight: 15
description: "Services as circles, calls as arrows, and the health of each one drawn around its edge."
---

**Derived Chart · #15** · Family: [Core Charts](../) · Widget: `BuiNodeGraph` · **13 runnable examples**

Services as circles, calls as arrows, and the health of each one drawn around its edge.

{{< flutter-stage id="chart-stage" route="/chart/node-graph?variant=0" height="460px" title="Node Graph" subtitle="Service map" >}}

## Overview

Ported from Grafana’s Node Graph panel, each node displays primary and secondary metrics inside a circle surrounded by proportional health arcs, connected by directed call arrows in layered, force-directed, or sortable grid layouts.

Circular service nodes with clockwise perimeter health arcs and dual stats; directed solid/dashed arrows with hover stat pills; top-right zoom & layout controls; node-limit frontier markers for large topologies.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (13)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Service map" subtitle="Services left to right in layers, with success and error arcs. Hover a node or an edge." route="/chart/node-graph?variant=0" open="true" >}}
Services left to right in layers, with success and error arcs. Hover a node or an edge.

```dart
BuiNodeGraph(nodes: services, edges: calls, arcs: healthArcs)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Force layout" subtitle="The same services placed by a force simulation." route="/chart/node-graph?variant=1" >}}
The same services placed by a force simulation.

```dart
BuiNodeGraph(nodes: services, edges: calls, arcs: healthArcs, layout: BuiNodeGraphLayout.force)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Grid layout" subtitle="Nodes in a grid. Click an arc in the legend to sort by it." route="/chart/node-graph?variant=2" >}}
Nodes in a grid. Click an arc in the legend to sort by it.

```dart
BuiNodeGraph(nodes: services, edges: calls, arcs: healthArcs, layout: BuiNodeGraphLayout.grid)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Node colours" subtitle="No arcs: each node's outline in its own colour." route="/chart/node-graph?variant=3" >}}
No arcs: each node's outline in its own colour.

```dart
BuiNodeGraph(nodes: coloredNodes, edges: calls)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Highlighted" subtitle="A highlighted node and the edges into it." route="/chart/node-graph?variant=4" >}}
A highlighted node and the edges into it.

```dart
BuiNodeGraph(nodes: nodesWithHighlight, edges: edgesWithHighlight, arcs: healthArcs)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Edge styles" subtitle="Thicker, coloured and dashed edges." route="/chart/node-graph?variant=5" >}}
Thicker, coloured and dashed edges.

```dart
BuiNodeGraph(nodes: services, edges: styledEdges)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Node sizes" subtitle="A radius per node." route="/chart/node-graph?variant=6" >}}
A radius per node.

```dart
BuiNodeGraph(nodes: sizedNodes, edges: calls)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Node limit" subtitle="61 nodes shown 19 at a time; click a marker to explore further." route="/chart/node-graph?variant=7" >}}
61 nodes shown 19 at a time; click a marker to explore further.

```dart
BuiNodeGraph(nodes: pipelineNodes, edges: pipelineEdges, nodeLimit: 19)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Click callbacks" subtitle="onNodeClick and onEdgeClick instead of the details popover." route="/chart/node-graph?variant=8" >}}
onNodeClick and onEdgeClick instead of the details popover.

```dart
BuiNodeGraph(nodes: services, edges: calls, onNodeClick: ..., onEdgeClick: ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Number formats" subtitle="Numeric stats formatted with BuiNodeGraphStatFormats." route="/chart/node-graph?variant=9" >}}
Numeric stats formatted with BuiNodeGraphStatFormats.

```dart
BuiNodeGraph(nodes: numericNodes, edges: numericEdges, formats: BuiNodeGraphStatFormats(...))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Cycles" subtitle="The layered layout handles loops." route="/chart/node-graph?variant=10" >}}
The layered layout handles loops.

```dart
BuiNodeGraph(nodes: cyclicNodes, edges: cyclicEdges)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Greedy zoom" subtitle="The wheel zooms without holding Ctrl; no legend." route="/chart/node-graph?variant=11" >}}
The wheel zooms without holding Ctrl; no legend.

```dart
BuiNodeGraph(nodes: treeNodes, edges: treeEdges, zoomMode: BuiZoomMode.greedy, legend: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Live data" subtitle="Signals as data: the stats update in place." route="/chart/node-graph?variant=12" >}}
Signals as data: the stats update in place.

```dart
BuiNodeGraph(listenableNodes: nodesNotifier, listenableEdges: edgesNotifier)
```
{{< /flutter-variant >}}

## API Reference (`BuiNodeGraph`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `nodes` | `List<BuiNodeGraphNode>` | `const <BuiNodeGraphNode>[]` | Graph or hierarchy nodes plotted by the visualization. |
| `edges` | `List<BuiNodeGraphEdge>` | `const <BuiNodeGraphEdge>[]` | Directed or weighted connections linking nodes or groups. |
| `listenableNodes` | `ValueListenable<List<BuiNodeGraphNode>>?` | `null` | Configures listenable nodes. |
| `listenableEdges` | `ValueListenable<List<BuiNodeGraphEdge>>?` | `null` | Configures listenable edges. |
| `arcs` | `List<BuiNodeGraphArcSection>` | `const <BuiNodeGraphArcSection>[]` | Configures arcs. |
| `layout` | `BuiNodeGraphLayout` | `BuiNodeGraphLayout.layered` | Configures layout. |
| `nodeLimit` | `int` | `200` | Configures node limit. |
| `zoomMode` | `BuiZoomMode` | `BuiZoomMode.cooperative` | Configures zoom mode. |
| `legend` | `bool` | `true` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `formats` | `BuiNodeGraphStatFormats` | `const BuiNodeGraphStatFormats()` | Configures formats. |
| `onNodeClick` | `ValueChanged<BuiNodeGraphNode>?` | `null` | Callback or accessor for on node click. |
| `onEdgeClick` | `ValueChanged<BuiNodeGraphEdge>?` | `null` | Callback or accessor for on edge click. |
| `semanticLabel` | `String` | `'Node Graph'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to see how services depend on each other alongside request rate and error share in one map.
- You are triaging an incident where a red error arc and incoming arrows immediately point to the failing downstream.
- Your data forms a dependency graph, pipeline DAG, or lineage network.

### When to Avoid

- You are inspecting one timed request — use Traces.
- Edge widths must strictly conserve flow volume — use Sankey.
- A few groups have dense bidirectional matrix flows — use Chord Diagram or Sankey Matrix.

## Reading & Practical Tips

- In Layered layout, roots sit on the left and calls flow rightward across hop columns.
- Scan node perimeters first: segmented green/red arcs show success vs error share before reading numbers.
- Hover any node or edge to dim non-neighbours and reveal call latency/rate pills; click for detail popovers.
- Perimeter arc values represent fractions in [0, 1] summing to at most 1.0.
- When node count exceeds nodeLimit, frontier subgraphs collapse into clickable "+N nodes" markers.
- In Grid mode, click an arc item in the bottom legend to sort nodes by that metric.

## Related Charts

- [Traces](../../core/traces/): Inspects a single request across time rather than aggregated topology.
- [Sankey](../../flow/sankey/): Encodes conserved flow magnitudes in ribbon widths.
- [Chord Diagram](../../diagram/chord-diagram/): Compares dense bidirectional flows among a compact set of groups.

