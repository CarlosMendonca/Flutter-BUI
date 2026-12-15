---
title: "Icicle"
weight: 55
description: "A tree drawn as stacked rows of blocks, root at the top, each block as wide as the value it holds."
---

**Derived Chart · #55** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiIcicle` · **10 runnable examples**

A tree drawn as stacked rows of blocks, root at the top, each block as wide as the value it holds.

{{< flutter-stage id="chart-stage" route="/chart/icicle?variant=0" height="460px" title="Icicle" subtitle="CPU profile" >}}

## Overview

Described by Kruskal and Landwehr (1983), an icicle plot places the root across the full width at the top and hangs children downward in aligned level rows proportional to value, supporting click-to-zoom and search.

Top-down level rows of uniform height where horizontal width encodes share of the active root; optional search and reset header bar; hover tooltips and click context menu.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="CPU profile" subtitle="The root on top and each call below its caller; click to zoom." route="/chart/icicle?variant=0" open="true" >}}
The root on top and each call below its caller; click to zoom.

```dart
BuiIcicle(data: cpuProfile)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="With search" subtitle="The header adds search and reset." route="/chart/icicle?variant=1" >}}
The header adds search and reset.

```dart
BuiIcicle(data: cpuProfile, header: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Game frame" subtitle="One frame split into update, render and present." route="/chart/icicle?variant=2" >}}
One frame split into update, render and present.

```dart
BuiIcicle(data: gameFrameProfile)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Compiler" subtitle="Where a Rust build spends its time, with search." route="/chart/icicle?variant=3" >}}
Where a Rust build spends its time, with search.

```dart
BuiIcicle(data: compilerProfile, header: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Database query" subtitle="A query plan dominated by scans and joins." route="/chart/icicle?variant=4" >}}
A query plan dominated by scans and joins.

```dart
BuiIcicle(data: queryProfile)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="System boot" subtitle="Kernel and service start-up, with search." route="/chart/icicle?variant=5" >}}
Kernel and service start-up, with search.

```dart
BuiIcicle(data: bootProfile, header: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Allocator" subtitle="Small and large allocations against frees." route="/chart/icicle?variant=6" >}}
Small and large allocations against frees.

```dart
BuiIcicle(data: allocatorProfile)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Build and test" subtitle="A make run from compile to integration tests." route="/chart/icicle?variant=7" >}}
A make run from compile to integration tests.

```dart
BuiIcicle(data: makeProfile)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Deep stacks" subtitle="Narrow, deeply nested calls with the header." route="/chart/icicle?variant=8" >}}
Narrow, deeply nested calls with the header.

```dart
BuiIcicle(data: deepProfile, header: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Thread pool" subtitle="Many equal siblings next to idle time." route="/chart/icicle?variant=9" >}}
Many equal siblings next to idle time.

```dart
BuiIcicle(data: workerPoolProfile)
```
{{< /flutter-variant >}}

## API Reference (`BuiIcicle`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiProfile?` | `null` | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `listenableData` | `ValueListenable<BuiProfile>?` | `null` | Configures listenable data. |
| `header` | `bool` | `false` | Controls whether header is enabled. |
| `unit` | `BuiFlameSampleUnit` | `BuiFlameSampleUnit.count` | Display unit suffix applied to formatted values and axis labels. |
| `colorScheme` | `BuiFlameColors?` | `null` | Configures color scheme. |
| `collapsing` | `bool` | `true` | Controls whether collapsing is enabled. |
| `format` | `String Function(double value)?` | `null` | Callback or accessor for format. |
| `semanticLabel` | `String` | `'Icicle'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have a tree with sizes (disk usage, allocator bytes, compiler phases, query plans) and want root-at-top orientation.
- The hierarchy is deep or irregular and readers want width comparisons across branches at the same depth.

### When to Avoid

- You need Top Table, Call Tree, Sandwich view, or differential profile comparison — use Flame Graph.
- The hierarchy is shallow and compact area packing is preferred — use Treemap Force or Sunburst.

## Reading & Practical Tips

- Start at the root row on top and scan downward row-by-row; wide columns reaching deep rows pinpoint heavy branches.
- Click any block to focus/zoom it to full width; double-click or press Reset to return to the root.
- Width (not area) encodes magnitude because all depth rows share uniform height.
- Enable header: true to add live text search and one-click reset.

## Related Charts

- [Flame Graph](../../core/flame-graph/): Adds Top Table, Call Tree, Sandwich callers/callees, and differential profiles.
- [Sunburst](../../diagram/sunburst/): Wraps the same partition hierarchy into concentric rings.
- [Treemap Force](../../hybrid/treemap-force/): Packs groups into area-proportional rectangles with network links.

