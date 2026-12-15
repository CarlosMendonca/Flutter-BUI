---
title: "Treemap Force"
weight: 48
description: "A treemap of groups, with each group’s items drawn as circles that cluster by their links."
---

**Derived Chart · #48** · Family: [Hybrid Charts](../) · Widget: `BuiTreemapForce` · **12 runnable examples**

A treemap of groups, with each group’s items drawn as circles that cluster by their links.

{{< flutter-stage id="chart-stage" route="/chart/treemap-force?variant=0" height="460px" title="Treemap Force" subtitle="Microservices" >}}

## Overview

Combines Bruls-Huizing-van Wijk squarified treemap cells for group totals with a bounded spring-and-collision force simulation of linked item circles inside each group pen.

Outer squarified group rectangles sized by summed group value; inner circles sized by within-group share; straight weighted link lines pulling coupled nodes toward shared borders.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (12)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Microservices" subtitle="Each team is a treemap cell sized by its nodes' values; calls are pulled across cells." route="/chart/treemap-force?variant=0" open="true" >}}
Each team is a treemap cell sized by its nodes' values; calls are pulled across cells.

```dart
BuiTreemapForce(data: services, name: (n) => n.name, group: (n) => n.group, value: (n) => n.value, links: serviceLinks)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="No links" subtitle="Without links, nodes just pack into their cells." route="/chart/treemap-force?variant=1" >}}
Without links, nodes just pack into their cells.

```dart
BuiTreemapForce(data: services, links: const [], ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Without labels" subtitle="showLabels off keeps only the circles." route="/chart/treemap-force?variant=2" >}}
showLabels off keeps only the circles.

```dart
BuiTreemapForce(data: services, links: serviceLinks, showLabels: false, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Loose" subtitle="distance 40 holds linked nodes further apart." route="/chart/treemap-force?variant=3" >}}
distance 40 holds linked nodes further apart.

```dart
BuiTreemapForce(data: services, links: serviceLinks, distance: 40, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Tight" subtitle="distance 2 pulls linked nodes together." route="/chart/treemap-force?variant=4" >}}
distance 2 pulls linked nodes together.

```dart
BuiTreemapForce(data: services, links: serviceLinks, distance: 2, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Legend on the right" subtitle="Click a team to hide it; the remaining cells grow." route="/chart/treemap-force?variant=5" >}}
Click a team to hide it; the remaining cells grow.

```dart
BuiTreemapForce(data: services, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No legend" subtitle="Cell titles already name the groups." route="/chart/treemap-force?variant=6" >}}
Cell titles already name the groups.

```dart
BuiTreemapForce(data: services, legend: BuiLegendConfig.hidden(), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Modules" subtitle="Random weighted links between module nodes." route="/chart/treemap-force?variant=7" >}}
Random weighted links between module nodes.

```dart
BuiTreemapForce(data: crateModules, links: wiredLinks, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Teams" subtitle="Who works with whom across three teams." route="/chart/treemap-force?variant=8" >}}
Who works with whom across three teams.

```dart
BuiTreemapForce(data: people, links: collabLinks, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Seventy nodes" subtitle="Many small nodes still settle without overlapping." route="/chart/treemap-force?variant=9" >}}
Many small nodes still settle without overlapping.

```dart
BuiTreemapForce(data: seventyNodes, showLabels: false, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Few iterations" subtitle="20 iterations leave the layout half-settled." route="/chart/treemap-force?variant=10" >}}
20 iterations leave the layout half-settled.

```dart
BuiTreemapForce(data: services, links: serviceLinks, iterations: 20, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Two groups" subtitle="The smallest useful treemap." route="/chart/treemap-force?variant=11" >}}
The smallest useful treemap.

```dart
BuiTreemapForce(data: twoGroups, links: links, ...)
```
{{< /flutter-variant >}}

## API Reference (`BuiTreemapForce`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `group` | `String Function(T row)` | *required* | Callback or accessor for group. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `links` | `List<BuiForceLink>` | `const <BuiForceLink>[]` | Directed or weighted connections linking nodes or groups. |
| `iterations` | `int` | `240` | Configures iterations. |
| `distance` | `double` | `14.0` | Configures distance. |
| `showLabels` | `bool` | `true` | Controls whether show labels is enabled. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Treemap Force'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Items belong to groups with meaningful total sizes AND individual items have cross-group or intra-group dependency links.
- You want to spot cross-team or cross-module coupling without sacrificing treemap space efficiency.

### When to Avoid

- Items have no links — use Sunburst or a plain categorical chart.
- Groups contain hundreds of tiny items without aggregation.

## Reading & Practical Tips

- Compare outer rectangle areas first to judge group totals.
- Compare circle sizes within each group pen, then trace lines crossing cell borders to spot inter-group dependencies.
- Click legend items to hide groups and repack remaining cells.
- BuiForceLink source and target index into data.rows in input order.
- Tune distance and iterations to control cluster tightness.

## Related Charts

- [Node Graph](../../core/node-graph/): Focuses on directed call topology and health rings without area-sized group pens.
- [Sunburst](../../diagram/sunburst/): Shows nested multi-level hierarchies when item-to-item links are absent.

