---
title: "Ternary Contour"
weight: 76
description: "A colour map and contour lines over every possible three-part mixture, for a property you can compute but not afford to measure everywhere."
---

**Derived Chart · #76** · Family: [Earth & Lab Science Charts](../) · Widget: `BuiTernaryContour` · **10 runnable examples**

A colour map and contour lines over every possible three-part mixture, for a property you can compute but not afford to measure everywhere.

{{< flutter-stage id="chart-stage" route="/chart/ternary-contour?variant=0" height="460px" title="Ternary Contour" subtitle="A single peak" >}}

## Overview

Evaluates a response function f(a, b, c) over a subdivided simplex lattice, shading n² micro-triangles via a scientific palette and tracing isolines by marching triangles.

Equilateral ternary simplex tiled into n² shaded triangular cells, overlaid with L equal-value contour lines, 10% composition rules, and a right-hand colorbar.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="A single peak" subtitle="A field over the triangle with eight contour levels; hover a cell for its value." route="/chart/ternary-contour?variant=0" open="true" >}}
A field over the triangle with eight contour levels; hover a cell for its value.

```dart
BuiTernaryContour(field: (a, b, c) => exp(-((a - 0.5)² + (b - 0.3)² + (c - 0.2)²) * 12))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Mixing energy" subtitle="An entropy-like surface over a three-metal alloy." route="/chart/ternary-contour?variant=1" >}}
An entropy-like surface over a three-metal alloy.

```dart
BuiTernaryContour(field: mixingEnergy, corners: ["Fe", "Ni", "Cr"], scheme: BuiHeatmapScheme.plasma)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Visible mesh" subtitle="A 12-step mesh with its triangle edges drawn." route="/chart/ternary-contour?variant=2" >}}
A 12-step mesh with its triangle edges drawn.

```dart
BuiTernaryContour(field: (a, b, _) => a * b, resolution: 12, mesh: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Fine mesh" subtitle="80 steps and 12 levels." route="/chart/ternary-contour?variant=3" >}}
80 steps and 12 levels.

```dart
BuiTernaryContour(field: (a, b, c) => sin(9*a) + cos(7*b) + c, resolution: 60, levels: 12, scheme: BuiHeatmapScheme.turbo)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No contours" subtitle="levels 0 keeps only the colour mesh." route="/chart/ternary-contour?variant=4" >}}
levels 0 keeps only the colour mesh.

```dart
BuiTernaryContour(field: (a, _, c) => a - c, levels: 0, scheme: BuiHeatmapScheme.rdBu)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Concrete strength" subtitle="A response surface for three binders." route="/chart/ternary-contour?variant=5" >}}
A response surface for three binders.

```dart
BuiTernaryContour(field: strengthMPa, corners: ["Cement", "Slag", "Fly ash"], scheme: BuiHeatmapScheme.greens)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="A ridge" subtitle="Highest where A equals B." route="/chart/ternary-contour?variant=6" >}}
Highest where A equals B.

```dart
BuiTernaryContour(field: (a, b, _) => exp(-(a - b)² * 30), scheme: BuiHeatmapScheme.inferno, levels: 5)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Two peaks" subtitle="Two optima." route="/chart/ternary-contour?variant=7" >}}
Two optima.

```dart
BuiTernaryContour(field: bimodalField, scheme: BuiHeatmapScheme.cividis)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Coarse" subtitle="Eight steps and three levels." route="/chart/ternary-contour?variant=8" >}}
Eight steps and three levels.

```dart
BuiTernaryContour(field: (a, b, c) => a * b * c, resolution: 8, mesh: true, levels: 3, scheme: BuiHeatmapScheme.oranges)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Melting temperature" subtitle="A liquidus-like surface." route="/chart/ternary-contour?variant=9" >}}
A liquidus-like surface.

```dart
BuiTernaryContour(field: liquidus, corners: ["Fo", "An", "Di"], scheme: BuiHeatmapScheme.ylOrRd)
```
{{< /flutter-variant >}}

## API Reference (`BuiTernaryContour`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `field` | `double Function(double a, double b, double c)` | *required* | Callback or accessor for field. |
| `corners` | `List<String>` | `const <String>['A', 'B', 'C']` | Configures corners. |
| `resolution` | `int` | `30` | Configures resolution. |
| `levels` | `int` | `8` | Configures levels. |
| `scheme` | `BuiHeatmapScheme` | `BuiHeatmapScheme.viridis` | Built-in `d3-scale-chromatic` color scheme (`BuiHeatmapScheme`) mapped across values. |
| `mesh` | `bool` | `false` | Controls whether mesh is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.off` | Camera wheel and marquee drag-zoom interaction mode. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Ternary Contour'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have a thermodynamic, mixture-regression, or phase-diagram formula f(a, b, c).
- You want to locate optima, ridges, cliffs, or specification regions across all blends.
- You are designing three-component alloys, concretes, or chemical formulations.

### When to Avoid

- You only have a few noisy lab points without a defensible surface model—use Ternary scatter.
- More than three components vary simultaneously.

## Reading & Practical Tips

- Check the colorbar on the right to see the numeric range from low to high.
- Closely packed contour lines indicate a steep gradient; wide spacing indicates a flat plateau.
- Check pure-component values at the three corners first to sanity-check the model.
- Hover any triangular cell to read its evaluated surface value.
- Guard log(0) or 0/0 at simplex boundaries where a, b, or c equals 0.
- Increase resolution (e.g. 60–80) for sharply curved surfaces.

## Related Charts

- [Ternary](../../earth/ternary/): Plotting discrete measured mixture samples on the same triangle.
- [Heatmap](../../core/heatmap/): Rectangular 2D scalar fields.
- [Stüve](../../earth/stuve/): Another domain chart built over a physical coordinate grid.

