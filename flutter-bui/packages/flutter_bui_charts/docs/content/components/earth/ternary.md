---
title: "Ternary"
weight: 75
description: "Three parts that add up to a whole, plotted as a point inside a triangle."
---

**Derived Chart · #75** · Family: [Earth & Lab Science Charts](../) · Widget: `BuiTernary` · **10 runnable examples**

Three parts that add up to a whole, plotted as a point inside a triangle.

{{< flutter-stage id="chart-stage" route="/chart/ternary?variant=0" height="460px" title="Ternary" subtitle="Soil texture" >}}

## Overview

Normalizes three non-negative components (a, b, c) to unit sum and projects them into an equilateral barycentric simplex with three-way percentage gridlines and interactive group legends.

Bottom-left corner is 100% A, bottom-right is 100% B, top apex is 100% C. Three families of parallel gridlines mark constant percentage shares.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Soil texture" subtitle="Sand, silt and clay shares of 45 samples; the grid reads in tens of percent." route="/chart/ternary?variant=0" open="true" >}}
Sand, silt and clay shares of 45 samples; the grid reads in tens of percent.

```dart
BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, corners: ["Sand", "Silt", "Clay"])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Defaults" subtitle="Corners A, B and C and a 10% grid." route="/chart/ternary?variant=1" >}}
Corners A, B and C and a 10% grid.

```dart
BuiTernary(data: BuiDataset.list(samples), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Four divisions" subtitle="A 25% grid." route="/chart/ternary?variant=2" >}}
A 25% grid.

```dart
BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, divisions: 4, corners: ["Sand", "Silt", "Clay"])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Larger points" subtitle="point_size 9 and named points in the tooltip." route="/chart/ternary?variant=3" >}}
point_size 9 and named points in the tooltip.

```dart
BuiTernary(data: BuiDataset.list(runs), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, name: (m) => m.label, pointSize: 9)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Three-party vote" subtitle="Vote shares by district, grouped by region." route="/chart/ternary?variant=4" >}}
Vote shares by district, grouped by region.

```dart
BuiTernary(data: BuiDataset.list(votes), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, corners: ["Red", "Blue", "Green"])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Copper alloys" subtitle="Cu, Sn and Zn fractions." route="/chart/ternary?variant=5" >}}
Cu, Sn and Zn fractions.

```dart
BuiTernary(data: BuiDataset.list(alloys), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, corners: ["Cu", "Sn", "Zn"])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Legend on the right" subtitle="Click a group to hide it." route="/chart/ternary?variant=6" >}}
Click a group to hide it.

```dart
BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Meal macros" subtitle="Carbohydrate, protein and fat." route="/chart/ternary?variant=7" >}}
Carbohydrate, protein and fat.

```dart
BuiTernary(data: BuiDataset.list(meals), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, corners: ["Carbs", "Protein", "Fat"])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Raw counts" subtitle="Values need not add up to 100; each row is normalised." route="/chart/ternary?variant=8" >}}
Values need not add up to 100; each row is normalised.

```dart
BuiTernary(data: BuiDataset.list(batches), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, corners: ["Pass", "Rework", "Scrap"])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Compact" subtitle="Small points and no legend." route="/chart/ternary?variant=9" >}}
Small points and no legend.

```dart
BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, pointSize: 3, legend: BuiLegendConfig.hidden())
```
{{< /flutter-variant >}}

## API Reference (`BuiTernary`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `a` | `double Function(T row)` | *required* | Callback or accessor for a. |
| `b` | `double Function(T row)` | *required* | Callback or accessor for b. |
| `c` | `double Function(T row)` | *required* | Callback or accessor for c. |
| `name` | `String Function(T row)?` | `null` | Callback or accessor for name. |
| `group` | `String Function(T row)?` | `null` | Callback or accessor for group. |
| `corners` | `List<String>` | `const <String>['A', 'B', 'C']` | Configures corners. |
| `divisions` | `int` | `10` | Configures divisions. |
| `pointSize` | `double` | `5.0` | Marker diameter in logical pixels. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheelAndDrag` | Camera wheel and marquee drag-zoom interaction mode. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Ternary'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Every observation is a three-part composition, blend, texture, or vote share.
- Linear mixing between two end-members matters—mixtures lie on the straight segment joining them.
- You want to spot compositional clusters across groups such as soil types, alloys, or regions.

### When to Avoid

- You have four or more components—use Parallel Coordinates instead.
- Absolute totals matter as much as proportions (normalization discards row sums).
- Two components are nearly zero so all points pile into a single corner.

## Reading & Practical Tips

- Points near a corner consist predominantly of that pure component.
- Follow the gridline parallel to the side opposite a corner to read that corner share.
- Linear streaks indicate binary mixing between two end-members.
- Hover any point for exact percentages; click legend items to isolate groups.
- Raw counts work directly—each row is normalized automatically.
- Use divisions: 4 or 5 for a calmer 25%/20% grid on small thumbnails.

## Related Charts

- [Ternary Contour](../../earth/ternary-contour/): Continuous response surface and contours across the entire simplex.
- [Piper](../../earth/piper/): Paired cation/anion ternary triangles plus a central hydrochemical diamond.
- [Waffle](../../matrix/waffle/): Showing parts of a single whole without multi-sample comparison.

