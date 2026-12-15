---
title: "Poincaré Map"
weight: 63
description: "Each value plotted against the one that follows it, so the sequence draws its own rule."
---

**Derived Chart · #63** · Family: [Science Charts](../) · Widget: `BuiPoincareMap` · **10 runnable examples**

Each value plotted against the one that follows it, so the sequence draws its own rule.

{{< flutter-stage id="chart-stage" route="/chart/poincare-map?variant=0" height="460px" title="Poincaré Map" subtitle="Heart rate variability" >}}

## Overview

Plots lagged pairs (x_n, x_{n+lag}) from an ordered sequence alongside the y = x identity diagonal and the SD1/SD2 covariance ellipse.

Horizontal axis shows x_n, vertical axis shows x_{n+lag}. The dashed y = x line marks zero beat-to-beat change, while the tilted ellipse summarizes short-term (SD1) vs long-term (SD2) dispersion.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Heart rate variability" subtitle="Each RR interval against the next." route="/chart/poincare-map?variant=0" open="true" >}}
Each RR interval against the next.

```dart
BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, label: "RR")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Logistic map" subtitle="Chaotic values trace the parabola they come from." route="/chart/poincare-map?variant=1" >}}
Chaotic values trace the parabola they come from.

```dart
BuiPoincareMap(data: BuiDataset.list(logistic(3.9)), value: (b) => b.interval, pointSize: 3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Lag 5" subtitle="Each value against the one 5 steps later." route="/chart/poincare-map?variant=2" >}}
Each value against the one 5 steps later.

```dart
BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, lag: 5, label: "RR", identity: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Period two" subtitle="At r = 3.2 the orbit alternates between two clusters." route="/chart/poincare-map?variant=3" >}}
At r = 3.2 the orbit alternates between two clusters.

```dart
BuiPoincareMap(data: BuiDataset.list(logistic(3.2)), value: (b) => b.interval, pointSize: 6)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Edge of chaos" subtitle="At r = 3.57 the points fill a handful of tight bands." route="/chart/poincare-map?variant=4" >}}
At r = 3.57 the points fill a handful of tight bands.

```dart
BuiPoincareMap(data: BuiDataset.list(logistic(3.57)), value: (b) => b.interval, pointSize: 3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Chaos, lag 2" subtitle="The second iterate of the logistic map folds twice." route="/chart/poincare-map?variant=5" >}}
The second iterate of the logistic map folds twice.

```dart
BuiPoincareMap(data: BuiDataset.list(logistic(3.9)), value: (b) => b.interval, lag: 2, pointSize: 3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Lag 2 heart rate" subtitle="Each RR interval against the one two beats later." route="/chart/poincare-map?variant=6" >}}
Each RR interval against the one two beats later.

```dart
BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, lag: 2, label: "RR")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Lag 10" subtitle="Long lags decorrelate the cloud." route="/chart/poincare-map?variant=7" >}}
Long lags decorrelate the cloud.

```dart
BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, lag: 10, label: "RR", pointSize: 4)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No tooltip" subtitle="Tooltip hidden." route="/chart/poincare-map?variant=8" >}}
Tooltip hidden.

```dart
BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, label: "RR", tooltip: BuiTooltipConfig.hidden())
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Custom label" subtitle="Axes named Interval with small points." route="/chart/poincare-map?variant=9" >}}
Axes named Interval with small points.

```dart
BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, label: "Interval", pointSize: 2)
```
{{< /flutter-variant >}}

## API Reference (`BuiPoincareMap`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `lag` | `int` | `1` | Configures lag. |
| `identity` | `bool` | `true` | Controls whether identity is enabled. |
| `showSdEllipse` | `bool` | `true` | Controls whether show sd ellipse is enabled. |
| `label` | `String` | `'x'` | Configures label. |
| `color` | `Color?` | `null` | Configures color. |
| `pointSize` | `double` | `4.0` | Marker diameter in logical pixels. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Poincaré Map'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have an ordered sequence and want to tell steady, periodic, noisy, and chaotic regimes apart.
- You are analyzing heart-rate RR intervals or physiological beat-to-beat variability.
- You suspect a low-dimensional deterministic return map x_{n+1} = g(x_n).
- You want to compare recordings by cloud geometry rather than simple averages.

### When to Avoid

- Row order is meaningless—use a Histogram instead.
- You need to see when a drift happened over wall-clock time.
- Observations are sampled at irregular, non-comparable intervals.

## Reading & Practical Tips

- Points on the dashed diagonal did not change between step n and step n + lag.
- A comet stretched along the diagonal indicates strong step-to-step memory.
- Two mirrored clusters across the diagonal reveal a period-2 oscillation or ectopic pairs.
- Hover any point to inspect its lagged pair and SD1/SD2 spreads.
- Shrink pointSize for long recordings with thousands of intervals.
- Try lag > 1 to probe slower periodicities or decorrelation.

## Related Charts

- [Phase Portrait](../../science/phase-portrait/): When you have continuous differential equations rather than discrete samples.
- [Bifurcation](../../science/bifurcation/): When sweeping a map parameter across regimes.
- [XY Chart](../../core/xy-chart/): When plotting two distinct variables rather than a lagged self-pair.

