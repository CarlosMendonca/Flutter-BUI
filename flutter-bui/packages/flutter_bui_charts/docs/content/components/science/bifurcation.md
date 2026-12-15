---
title: "Bifurcation"
weight: 64
description: "Where a repeated rule ends up, plotted for every value of its parameter."
---

**Derived Chart · #64** · Family: [Science Charts](../) · Widget: `BuiBifurcation` · **10 runnable examples**

Where a repeated rule ends up, plotted for every value of its parameter.

{{< flutter-stage id="chart-stage" route="/chart/bifurcation?variant=0" height="460px" title="Bifurcation" subtitle="Logistic map" >}}

## Overview

Iterates a 1D parameterised map x_{n+1} = f(r, x_n) across a parameter sweep, discarding initial transients and plotting deduplicated long-run attractor states.

Horizontal axis sweeps the control parameter r; vertical axis plots settled orbit values x after discarding transient iterations. Single lines mark fixed points, forks mark period-doublings, and dense bands mark chaos.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Logistic map" subtitle="The period-doubling route to chaos." route="/chart/bifurcation?variant=0" open="true" >}}
The period-doubling route to chaos.

```dart
BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (2.5, 4.0))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Zoomed in" subtitle="More detail between r = 3.5 and 3.9." route="/chart/bifurcation?variant=1" >}}
More detail between r = 3.5 and 3.9.

```dart
BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (3.5, 3.9), steps: 400, keep: 100)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Sine map" subtitle="The same cascade for x → μ·sin(πx)." route="/chart/bifurcation?variant=2" >}}
The same cascade for x → μ·sin(πx).

```dart
BuiBifurcation(map: (r, x) => r * sin(pi * x), parameter: (0.6, 1.0), xLabel: "μ")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Period-3 window" subtitle="The window of stability near r = 3.83 inside the chaos." route="/chart/bifurcation?variant=3" >}}
The window of stability near r = 3.83 inside the chaos.

```dart
BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (3.8, 3.9), steps: 600, keep: 150)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Tent map" subtitle="The tent map goes chaotic at μ = 1 with no period doubling." route="/chart/bifurcation?variant=4" >}}
The tent map goes chaotic at μ = 1 with no period doubling.

```dart
BuiBifurcation(map: (r, x) => r * min(x, 1 - x), parameter: (1.0, 2.0), xLabel: "μ")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Quadratic map" subtitle="x → x² + c from c = −2 to 0.25, the real slice of the Mandelbrot set." route="/chart/bifurcation?variant=5" >}}
x → x² + c from c = −2 to 0.25, the real slice of the Mandelbrot set.

```dart
BuiBifurcation(map: (c, x) => x * x + c, parameter: (-2.0, 0.25), start: 0.0, xLabel: "c", yLabel: "x")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Ricker model" subtitle="A population model with an exponential growth term." route="/chart/bifurcation?variant=6" >}}
A population model with an exponential growth term.

```dart
BuiBifurcation(map: (r, x) => x * exp(r * (1 - x)), parameter: (1.5, 3.2), start: 0.5, yLabel: "Population")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Fine points" subtitle="More samples with the smallest points." route="/chart/bifurcation?variant=7" >}}
More samples with the smallest points.

```dart
BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (2.5, 4.0), steps: 500, keep: 120, pointSize: 1.0)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Long transient" subtitle="transient 500 discards more iterations from another start." route="/chart/bifurcation?variant=8" >}}
transient 500 discards more iterations from another start.

```dart
BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (3.0, 3.6), transient: 500, start: 0.7, yLabel: "Population")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Bold points" subtitle="Few samples drawn large between r = 2.8 and 3.6." route="/chart/bifurcation?variant=9" >}}
Few samples drawn large between r = 2.8 and 3.6.

```dart
BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (2.8, 3.6), steps: 200, keep: 40, pointSize: 3.0)
```
{{< /flutter-variant >}}

## API Reference (`BuiBifurcation`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `map` | `double Function(double r, double x)` | *required* | Callback or accessor for map. |
| `parameter` | `(double, double)` | *required* | Configures parameter. |
| `steps` | `int` | `300` | Configures steps. |
| `transient` | `int` | `300` | Configures transient. |
| `keep` | `int` | `60` | Configures keep. |
| `start` | `double` | `0.5` | Configures start. |
| `xLabel` | `String` | `'r'` | Configures x label. |
| `yLabel` | `String` | `'x'` | Configures y label. |
| `color` | `Color?` | `null` | Configures color. |
| `pointSize` | `double` | `1.5` | Marker diameter in logical pixels. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.hidden()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Bifurcation'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have a discrete-time map with a tunable growth rate, gain, or drive parameter.
- You want to pinpoint onset of oscillation, period-doubling cascades, and chaotic bands.
- You are searching for periodic stability windows embedded inside chaos.
- You are teaching nonlinear dynamics and universality.

### When to Avoid

- Your system is continuous-time and has not been reduced to a Poincaré map.
- Evaluating a single map step is computationally expensive.
- You need Lyapunov exponents rather than attractor geometry.

## Reading & Practical Tips

- Read from left to right: a single curve indicates a unique stable equilibrium.
- Each pitchfork split doubles the oscillation period (2, 4, 8, …).
- Shaded vertical fog marks chaotic bands weighted by invariant density.
- Clean white stripes inside the fog reveal periodic windows (such as period-3 near r ≈ 3.83).
- Increase transient when orbits near bifurcation thresholds settle slowly.
- Raise steps to resolve narrow periodic windows.
- Pass parameters in order map(r, x).

## Related Charts

- [Poincaré Map](../../science/poincare-map/): To inspect the return curve at one fixed parameter value.
- [Phase Portrait](../../science/phase-portrait/): For continuous two-variable flows at a fixed parameter.
- [Heatmap](../../core/heatmap/): For empirical 2D density data without an analytic map.

