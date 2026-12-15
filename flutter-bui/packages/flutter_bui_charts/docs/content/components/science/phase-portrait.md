---
title: "Phase Portrait"
weight: 62
description: "The arrows a differential equation draws on the plane, plus the paths that follow them."
---

**Derived Chart · #62** · Family: [Science Charts](../) · Widget: `BuiPhasePortrait` · **10 runnable examples**

The arrows a differential equation draws on the plane, plus the paths that follow them.

{{< flutter-stage id="chart-stage" route="/chart/phase-portrait?variant=0" height="460px" title="Phase Portrait" subtitle="Damped pendulum" >}}

## Overview

Samples a 2D autonomous vector field on a uniform grid of normalized direction arrows and integrates forward trajectories from initial states via fourth-order Runge–Kutta.

Muted uniform-length grid arrows indicate local flow direction (gaps reveal equilibria), while bold colored curves with arrowheads trace RK4 trajectories from each starting coordinate.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Damped pendulum" subtitle="Direction field and trajectories spiralling into rest." route="/chart/phase-portrait?variant=0" open="true" >}}
Direction field and trajectories spiralling into rest.

```dart
BuiPhasePortrait(field: (x, y) => (y, -sin(x) - 0.15 * y), starts: starts, xRange: (-4, 4), yRange: (-3, 3), duration: 30, xLabel: "θ", yLabel: "ω")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Lotka–Volterra" subtitle="Closed orbits of predator and prey populations." route="/chart/phase-portrait?variant=1" >}}
Closed orbits of predator and prey populations.

```dart
BuiPhasePortrait(field: (x, y) => (x * (1 - 0.5 * y), y * (0.5 * x - 1)), starts: [(1, 0.5), (2, 1), (3, 2)], xRange: (0, 6), yRange: (0, 5))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Undamped pendulum" subtitle="Closed orbits around the stable point." route="/chart/phase-portrait?variant=2" >}}
Closed orbits around the stable point.

```dart
BuiPhasePortrait(field: (x, y) => (y, -sin(x)), starts: [(0.5, 0), (1.5, 0), (2.5, 0), (0, 2.5)], xRange: (-4, 4), yRange: (-3, 3))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Van der Pol oscillator" subtitle="Trajectories from inside and outside converge on a limit cycle." route="/chart/phase-portrait?variant=3" >}}
Trajectories from inside and outside converge on a limit cycle.

```dart
BuiPhasePortrait(field: (x, y) => (y, 1.5 * (1 - x * x) * y - x), starts: [(0.1, 0), (3, 3), (-3, -2)], xRange: (-4, 4), yRange: (-5, 5))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Saddle point" subtitle="Trajectories approach along one axis and leave along the other." route="/chart/phase-portrait?variant=4" >}}
Trajectories approach along one axis and leave along the other.

```dart
BuiPhasePortrait(field: (x, y) => (x, -y), starts: starts, xRange: (-3, 3), yRange: (-3, 3), duration: 3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Stable spiral" subtitle="A linear system spiralling into the origin." route="/chart/phase-portrait?variant=5" >}}
A linear system spiralling into the origin.

```dart
BuiPhasePortrait(field: (x, y) => (-0.2 * x + y, -x - 0.2 * y), starts: [(3, 0), (-2, 2)], xRange: (-4, 4), yRange: (-4, 4))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Fine integration step" subtitle="step 0.01 with four arrows per trajectory." route="/chart/phase-portrait?variant=6" >}}
step 0.01 with four arrows per trajectory.

```dart
BuiPhasePortrait(field: pendulum, starts: [(-3, 2.5), (2.5, 0)], xRange: (-4, 4), yRange: (-3, 3), step: 0.01, arrows: 4)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="One arrow" subtitle="arrows 1 marks only the direction of each trajectory." route="/chart/phase-portrait?variant=7" >}}
arrows 1 marks only the direction of each trajectory.

```dart
BuiPhasePortrait(field: pendulum, starts: [(-3, 2.5), (2.5, 0), (0.5, 2)], xRange: (-4, 4), yRange: (-3, 3), trajectoryArrows: 1)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Legend on the right" subtitle="Trajectory names in a side legend." route="/chart/phase-portrait?variant=8" >}}
Trajectory names in a side legend.

```dart
BuiPhasePortrait(field: pendulum, starts: starts, xRange: (-4, 4), yRange: (-3, 3), legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Tooltip enabled" subtitle="Hover a trajectory to read it." route="/chart/phase-portrait?variant=9" >}}
Hover a trajectory to read it.

```dart
BuiPhasePortrait(field: pendulum, starts: [(-3, 2.5), (2.5, 0)], xRange: (-4, 4), yRange: (-3, 3), tooltip: BuiTooltipConfig.single())
```
{{< /flutter-variant >}}

## API Reference (`BuiPhasePortrait`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `field` | `(double, double) Function(double x, double y)` | *required* | Callback or accessor for field. |
| `starts` | `List<(double, double)>` | *required* | Configures starts. |
| `xRange` | `(double, double)` | *required* | Configures x range. |
| `yRange` | `(double, double)` | *required* | Configures y range. |
| `duration` | `double` | `10.0` | Configures duration. |
| `step` | `double` | `0.01` | Configures step. |
| `arrows` | `int` | `15` | Configures arrows. |
| `trajectoryArrows` | `int` | `3` | Configures trajectory arrows. |
| `xLabel` | `String` | `'x'` | Configures x label. |
| `yLabel` | `String` | `'y'` | Configures y label. |
| `color` | `Color?` | `null` | Configures color. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.hidden()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Phase Portrait'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have a two-variable autonomous system such as predator–prey, a pendulum, or coupled oscillators.
- You are hunting for equilibria, limit cycles, or saddle separatrices across state space.
- You are teaching nodes, saddles, and spirals geometrically alongside eigenvalues.
- You want to compare how a parameter reshapes global state-space flow.

### When to Avoid

- The system has three or more state variables where 2D projections cross ambiguously.
- You need exact values at specific timestamps—use a time-series chart instead.
- The ODE is stiff and requires implicit variable-step integration.
- The velocity field depends explicitly on time t.

## Reading & Practical Tips

- Scan the arrow grid for convergence, rotation, or divergence.
- Look for holes in the arrow grid where zero velocity marks candidate equilibria.
- Follow bold trajectories: inward spirals mark stable foci, closed loops mark limit cycles.
- Compare nearby starts—rapid separation signals a saddle manifold.
- Direction-field arrows are normalized to equal length; do not read speed from arrow length.
- Increase duration when slow systems leave stubby trajectories.
- Keep the field closure pure and deterministic.

## Related Charts

- [Quiver](../../science/quiver/): When arrows come from measured vectors whose magnitude also matters.
- [Poincaré Map](../../science/poincare-map/): When reducing a sequence or periodic orbit to lagged return pairs.
- [Bifurcation](../../science/bifurcation/): When sweeping a parameter to watch attractors split or go chaotic.

