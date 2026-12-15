---
title: "Dendrogram"
weight: 54
description: "A tree that shows which rows are most alike, built by repeatedly merging the two closest groups."
---

**Derived Chart · #54** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiDendrogram` · **10 runnable examples**

A tree that shows which rows are most alike, built by repeatedly merging the two closest groups.

{{< flutter-stage id="chart-stage" route="/chart/dendrogram?variant=0" height="460px" title="Dendrogram" subtitle="Three clusters" >}}

## Overview

Performs agglomerative hierarchical clustering directly on row feature vectors using Euclidean distance and Lance-Williams linkage updates (Single, Complete, Average, or Ward), colouring subtrees below any chosen cluster cut.

Labelled leaves along the categorical axis; orthogonal U-shaped merge brackets positioned at exact merge distance heights; neutral links above the cut and categorical cluster colours below.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Three clusters" subtitle="Average linkage on speed, size, sociability and diet; the tree is cut into three coloured clusters." route="/chart/dendrogram?variant=0" open="true" >}}
Average linkage on speed, size, sociability and diet; the tree is cut into three coloured clusters.

```dart
BuiDendrogram(data: animals, name: (a) => a.name, features: (a) => a.traits, clusters: 3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Ward, horizontal" subtitle="Ward linkage cut into four clusters, with the leaves down the side." route="/chart/dendrogram?variant=1" >}}
Ward linkage cut into four clusters, with the leaves down the side.

```dart
BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.ward, clusters: 4, horizontal: true, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Single linkage" subtitle="Single linkage chains close neighbours together." route="/chart/dendrogram?variant=2" >}}
Single linkage chains close neighbours together.

```dart
BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.single, color: Color(0xFF179299), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Complete linkage" subtitle="Complete linkage joins by the farthest members." route="/chart/dendrogram?variant=3" >}}
Complete linkage joins by the farthest members.

```dart
BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.complete, clusters: 3, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Five clusters" subtitle="Ward linkage cut into five small groups." route="/chart/dendrogram?variant=4" >}}
Ward linkage cut into five small groups.

```dart
BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.ward, clusters: 5, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Countries" subtitle="Income, life expectancy and schooling grouped by Ward linkage." route="/chart/dendrogram?variant=5" >}}
Income, life expectancy and schooling grouped by Ward linkage.

```dart
BuiDendrogram(data: countries, linkage: BuiDendrogramLinkage.ward, clusters: 3, horizontal: true, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Foods" subtitle="Twelve foods clustered by calories, protein, carbs, fat and fibre." route="/chart/dendrogram?variant=6" >}}
Twelve foods clustered by calories, protein, carbs, fat and fibre.

```dart
BuiDendrogram(data: foods, clusters: 4, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="City climates" subtitle="Temperature, rainfall and sunshine, leaves down the side." route="/chart/dendrogram?variant=7" >}}
Temperature, rainfall and sunshine, leaves down the side.

```dart
BuiDendrogram(data: climates, linkage: BuiDendrogramLinkage.complete, clusters: 3, horizontal: true, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="One colour" subtitle="No cut, so the whole tree takes the chosen colour." route="/chart/dendrogram?variant=8" >}}
No cut, so the whole tree takes the chosen colour.

```dart
BuiDendrogram(data: animals, color: Color(0xFFD20F39), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Six animals" subtitle="A small horizontal tree cut into two clusters." route="/chart/dendrogram?variant=9" >}}
A small horizontal tree cut into two clusters.

```dart
BuiDendrogram(data: sixAnimals, linkage: BuiDendrogramLinkage.single, clusters: 2, horizontal: true, ...)
```
{{< /flutter-variant >}}

## API Reference (`BuiDendrogram`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `features` | `List<double> Function(T row)` | *required* | Callback or accessor for features. |
| `linkage` | `BuiDendrogramLinkage` | `BuiDendrogramLinkage.average` | Configures linkage. |
| `clusters` | `int` | `1` | Configures clusters. |
| `horizontal` | `bool` | `false` | Controls whether horizontal is enabled. |
| `color` | `Color?` | `null` | Configures color. |
| `valueAxis` | `BuiAxisConfig?` | `null` | Configures value axis. |
| `semanticLabel` | `String` | `'Dendrogram'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to discover natural groupings among rows without committing to k in advance.
- You want to compare Single, Complete, Average, and Ward linkages on multivariate items.

### When to Avoid

- Features have wildly different unnormalised units — rescale features first.
- Row count is in the thousands where labels cannot fit and O(n^3) clustering is unsuitable.

## Reading & Practical Tips

- Trace two leaves to their lowest common U-bracket: lower join height means greater similarity.
- Look for long vertical (or horizontal) stretches without merges to identify clean cluster cuts.
- Only join height encodes similarity; adjacent leaf order does not imply closeness across separate subtrees.
- Set horizontal: true when leaf labels are long country, city, or species names.

## Related Charts

- [Heatmap](../../core/heatmap/): Displays the underlying feature matrix values alongside clustered rows.
- [Icicle](../../flow/icicle/): Renders known size hierarchies rather than distance-discovered cluster trees.
- [Parallel Coordinates](../../flow/parallel-coordinates/): Shows per-feature profiles across grouped items.

