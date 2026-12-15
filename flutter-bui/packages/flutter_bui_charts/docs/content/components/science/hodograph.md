---
title: "Hodograph"
weight: 71
description: "The tip of a wind vector traced from the ground upward, drawn on rings of speed around calm."
---

**Derived Chart · #71** · Family: [Science Charts](../) · Widget: `BuiHodograph` · **10 runnable examples**

The tip of a wind vector traced from the ground upward, drawn on rings of speed around calm.

{{< flutter-stage id="chart-stage" route="/chart/hodograph?variant=0" height="460px" title="Hodograph" subtitle="Veering winds" >}}

## Overview

Plots vertical wind-vector components (u, v) from a common calm origin over concentric equal-speed rings, tinting each level by altitude.

Origin (0, 0) represents calm wind; concentric circles mark constant wind speed steps; the connected curve joins levels from ground upward with color encoding height.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Veering winds" subtitle="Winds turn clockwise with height, a curved hodograph; points are coloured from the ground up." route="/chart/hodograph?variant=0" open="true" >}}
Winds turn clockwise with height, a curved hodograph; points are coloured from the ground up.

```dart
BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Straight-line shear" subtitle="Little turning, rings every 10 m/s." route="/chart/hodograph?variant=1" >}}
Little turning, rings every 10 m/s.

```dart
BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 10, unit: "m/s")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Backing winds" subtitle="Winds turn anticlockwise with height." route="/chart/hodograph?variant=2" >}}
Winds turn anticlockwise with height.

```dart
BuiHodograph(data: BuiDataset.list(backingLevels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, unit: "m/s")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Strong veering" subtitle="Fast, sharply turning winds with rings every 20 m/s." route="/chart/hodograph?variant=3" >}}
Fast, sharply turning winds with rings every 20 m/s.

```dart
BuiHodograph(data: BuiDataset.list(strongLevels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 20, unit: "m/s")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Weak winds" subtitle="Light winds with rings every 5 m/s." route="/chart/hodograph?variant=4" >}}
Light winds with rings every 5 m/s.

```dart
BuiHodograph(data: BuiDataset.list(weakLevels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 5, unit: "m/s")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Single colour" subtitle="Without a height accessor the points share one colour." route="/chart/hodograph?variant=5" >}}
Without a height accessor the points share one colour.

```dart
BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, color: Color(0xFFD20F39))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Reds scheme" subtitle="Height mapped through the Reds scheme." route="/chart/hodograph?variant=6" >}}
Height mapped through the Reds scheme.

```dart
BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, scheme: BuiChartColorRamp.builtin(BuiChartScheme.reds))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Legend on the right" subtitle="A side legend for the height scale." route="/chart/hodograph?variant=7" >}}
A side legend for the height scale.

```dart
BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No tooltip" subtitle="Tooltip hidden." route="/chart/hodograph?variant=8" >}}
Tooltip hidden.

```dart
BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, tooltip: BuiTooltipConfig.hidden())
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Knots" subtitle="Rings every 15 kt." route="/chart/hodograph?variant=9" >}}
Rings every 15 kt.

```dart
BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 15, unit: "kt")
```
{{< /flutter-variant >}}

## API Reference (`BuiHodograph`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `u` | `double Function(T row)` | *required* | Callback or accessor for u. |
| `v` | `double Function(T row)` | *required* | Callback or accessor for v. |
| `height` | `double Function(T row)?` | `null` | Optional explicit height constraint in logical pixels. |
| `ringStep` | `double?` | `null` | Configures ring step. |
| `unit` | `String` | `'kt'` | Display unit suffix applied to formatted values and axis labels. |
| `scheme` | `BuiChartColorRamp` | `const BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed)` | Built-in theme gradient scheme (`BuiChartScheme`) or color ramp mapped across values. |
| `color` | `Color?` | `null` | Configures color. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Hodograph'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have wind or velocity vectors sampled across altitude or time.
- Vertical wind shear, veering, and storm helicity are the primary questions.
- You want a compact companion beside a Stüve or Tephigram sounding.

### When to Avoid

- You need to read exact wind speeds against a linear altitude axis.
- Rows are unordered so joining points produces a meaningless tangle.
- Vectors are distributed across a 2D map rather than a vertical column (use Quiver).

## Reading & Practical Tips

- Start at the lowest-altitude point and follow the curve upward through the color ramp.
- Distance from (0, 0) against the rings gives wind speed; bearing from (0, 0) gives motion direction.
- Clockwise curvature indicates veering winds with height; anticlockwise indicates backing.
- Hover any level dot for u, v, total speed, and height.
- Convert meteorological "wind from" bearings into (u, v) motion components before plotting.
- Keep u and v in identical speed units (knots or m/s).

## Related Charts

- [Quiver](../../science/quiver/): When vectors vary across 2D space rather than along height.
- [Tephigram](../../earth/tephigram/): Thermodynamic partner showing temperature and moisture of the same sounding.
- [Phase Portrait](../../science/phase-portrait/): State-space trajectories of dynamical equations.

