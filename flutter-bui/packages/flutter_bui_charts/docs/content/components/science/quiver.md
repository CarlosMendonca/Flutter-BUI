---
title: "Quiver"
weight: 70
description: "A grid of little arrows showing which way a field points and how hard it pushes at each spot."
---

**Derived Chart · #70** · Family: [Science Charts](../) · Widget: `BuiQuiver` · **11 runnable examples**

A grid of little arrows showing which way a field points and how hard it pushes at each spot.

{{< flutter-stage id="chart-stage" route="/chart/quiver?variant=0" height="460px" title="Quiver" subtitle="Vortex" >}}

## Overview

Draws 2D vectors (u, v) anchored at (x, y) with automatic cell-proportional scaling, proportional arrowheads, and 1:1 equal-aspect axes so angles remain true.

Each arrow starts at (x_i, y_i) and extends to (x_i + k·u_i, y_i + k·v_i). Equal unit scaling preserves true physical direction, while arrow length encodes field magnitude.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (11)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Vortex" subtitle="A rotating flow; arrow length follows speed, scaled so the longest fits its cell." route="/chart/quiver?variant=0" open="true" >}}
A rotating flow; arrow length follows speed, scaled so the longest fits its cell.

```dart
BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Electric dipole" subtitle="The field direction between a positive and a negative charge." route="/chart/quiver?variant=1" >}}
The field direction between a positive and a negative charge.

```dart
BuiQuiver(data: BuiDataset.list(dipoleGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Shear flow" subtitle="A fixed scale and a stretched aspect." route="/chart/quiver?variant=2" >}}
A fixed scale and a stretched aspect.

```dart
BuiQuiver(data: BuiDataset.list(shearGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, scale: 0.06, equalAspect: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Point source" subtitle="A radial flow with arrows pointing away from the origin." route="/chart/quiver?variant=3" >}}
A radial flow with arrows pointing away from the origin.

```dart
BuiQuiver(data: BuiDataset.list(sourceGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Saddle flow" subtitle="Inflow along y and outflow along x." route="/chart/quiver?variant=4" >}}
Inflow along y and outflow along x.

```dart
BuiQuiver(data: BuiDataset.list(saddleGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Uniform field" subtitle="Every arrow identical." route="/chart/quiver?variant=5" >}}
Every arrow identical.

```dart
BuiQuiver(data: BuiDataset.list(uniformGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => 1.0, v: (a) => 0.5)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Wave field" subtitle="Sinusoidal components in both directions." route="/chart/quiver?variant=6" >}}
Sinusoidal components in both directions.

```dart
BuiQuiver(data: BuiDataset.list(waveGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Long arrows" subtitle="scale 0.3 lets arrows overlap their neighbours." route="/chart/quiver?variant=7" >}}
scale 0.3 lets arrows overlap their neighbours.

```dart
BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, scale: 0.3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Short arrows" subtitle="scale 0.03 shrinks them to ticks." route="/chart/quiver?variant=8" >}}
scale 0.03 shrinks them to ticks.

```dart
BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, scale: 0.03)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Axis labels" subtitle="Labelled x and y axes." route="/chart/quiver?variant=9" >}}
Labelled x and y axes.

```dart
BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, xAxis: BuiAxisConfig(label: "x (m)"), yAxis: BuiAxisConfig(label: "y (m)"))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="No tooltip" subtitle="Tooltip hidden." route="/chart/quiver?variant=10" >}}
Tooltip hidden.

```dart
BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, tooltip: BuiTooltipConfig.hidden())
```
{{< /flutter-variant >}}

## API Reference (`BuiQuiver`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `y` | `double Function(T row)` | *required* | Accessor extracting the vertical value from each datum. |
| `u` | `double Function(T row)` | *required* | Callback or accessor for u. |
| `v` | `double Function(T row)` | *required* | Callback or accessor for v. |
| `scale` | `double?` | `null` | Configures scale. |
| `equalAspect` | `bool` | `true` | Controls whether equal aspect is enabled. |
| `color` | `Color?` | `null` | Configures color. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Quiver'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have 2D velocity, wind, current, gradient, or electromagnetic field samples.
- Both direction and local strength matter—swirls, sources, sinks, and stagnation zones.
- Samples lie on a grid or reasonably even spatial scatter.

### When to Avoid

- Only scalar magnitude matters—use a Heatmap or Contour plot instead.
- Thousands of irregular points overlap into an unreadable haystack.
- Horizontal and vertical components do not share comparable physical units.

## Reading & Practical Tips

- Spot the longest arrows first—by default the peak vector spans 90% of one grid cell.
- Trace arrows head-to-tail to follow streamlines visually.
- Identify vortices (curling rings), sources/sinks, and quiet stagnation pockets.
- Hover any arrow tail to read position, components, and magnitude.
- Keep equalAspect enabled whenever true vector angles matter.
- Adjust scale by factors of 2 if arrows look either too sparse or overlapping.

## Related Charts

- [Phase Portrait](../../science/phase-portrait/): When vectors come from an ODE and you also want integrated trajectories.
- [Hodograph](../../science/hodograph/): When plotting the tip of a vector changing with height or time from one origin.
- [Heatmap](../../core/heatmap/): When scalar intensity matters without directional arrows.

