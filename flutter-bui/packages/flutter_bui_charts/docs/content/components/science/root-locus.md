---
title: "Root Locus"
weight: 68
description: "The paths the closed-loop poles take across the complex plane as the feedback gain is turned up."
---

**Derived Chart · #68** · Family: [Science Charts](../) · Widget: `BuiRootLocus` · **12 runnable examples**

The paths the closed-loop poles take across the complex plane as the feedback gain is turned up.

{{< flutter-stage id="chart-stage" route="/chart/root-locus?variant=0" height="460px" title="Root Locus" subtitle="1 / s(s+2)(s+4)" >}}

## Overview

Solves D(s) + K·N(s) = 0 across feedback gain K using the Durand–Kerner complex polynomial solver and tracks each closed-loop pole branch across the s-plane.

Horizontal axis is Real (σ), vertical axis is Imaginary (jω), with a dashed stability line at Re = 0. Red × markers show open-loop poles (K = 0), green ○ rings show open-loop zeros, and colored curves trace each pole branch.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (12)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="1 / s(s+2)(s+4)" subtitle="Three branches; two cross into the right half-plane as gain rises." route="/chart/root-locus?variant=0" open="true" >}}
Three branches; two cross into the right half-plane as gain rises.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 200))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="A zero at −3" subtitle="One branch ends at the zero, the others bend around it." route="/chart/root-locus?variant=1" >}}
One branch ends at the zero, the others bend around it.

```dart
BuiRootLocus(numerator: [1, 3], denominator: [1, 3, 2, 0], gain: (0.01, 100))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Complex poles" subtitle="Branches leaving a pair of complex poles." route="/chart/root-locus?variant=2" >}}
Branches leaving a pair of complex poles.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 4, 13, 0], gain: (0.01, 300))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="1 / s(s+1)" subtitle="Two poles meet on the real axis and break away." route="/chart/root-locus?variant=3" >}}
Two poles meet on the real axis and break away.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 1, 0], gain: (0.01, 50))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Four real poles" subtitle="Poles at −1, −2, −3 and −4 collide pairwise." route="/chart/root-locus?variant=4" >}}
Poles at −1, −2, −3 and −4 collide pairwise.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 10, 35, 50, 24], gain: (0.01, 300))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Unstable pole" subtitle="A pole in the right half-plane that gain can pull across." route="/chart/root-locus?variant=5" >}}
A pole in the right half-plane that gain can pull across.

```dart
BuiRootLocus(numerator: [1, 3], denominator: [1, 1, -2, 0], gain: (0.01, 40))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Two complex zeros" subtitle="A pair of zeros attracts two of the branches." route="/chart/root-locus?variant=6" >}}
A pair of zeros attracts two of the branches.

```dart
BuiRootLocus(numerator: [1, 4, 8], denominator: [1, 5, 6, 0], gain: (0.01, 100))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Legend on the right" subtitle="Poles, zeros and branches in a side legend." route="/chart/root-locus?variant=7" >}}
Poles, zeros and branches in a side legend.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 200), legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No legend" subtitle="Legend hidden." route="/chart/root-locus?variant=8" >}}
Legend hidden.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 200), legend: BuiLegendConfig.hidden())
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="No tooltip" subtitle="Tooltip hidden." route="/chart/root-locus?variant=9" >}}
Tooltip hidden.

```dart
BuiRootLocus(numerator: [1, 3], denominator: [1, 3, 2, 0], gain: (0.01, 100), tooltip: BuiTooltipConfig.hidden())
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="1000 gain steps" subtitle="A smoother locus from more samples." route="/chart/root-locus?variant=10" >}}
A smoother locus from more samples.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 4, 13, 0], gain: (0.01, 300), steps: 1000)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Low gain range" subtitle="Gain from 0.01 to 10 shows only the start of each branch." route="/chart/root-locus?variant=11" >}}
Gain from 0.01 to 10 shows only the start of each branch.

```dart
BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 10))
```
{{< /flutter-variant >}}

## API Reference (`BuiRootLocus`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `numerator` | `List<double>` | *required* | Configures numerator. |
| `denominator` | `List<double>` | *required* | Configures denominator. |
| `gain` | `(double, double)` | `const (0.0, 100.0)` | Configures gain. |
| `steps` | `int` | `400` | Configures steps. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Root Locus'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You are tuning feedback gain K and need to know where closed-loop poles cross into instability.
- You want to see how adding a lead or lag compensator bends pole trajectories.
- You want to judge damping and settling speed geometrically on the s-plane.
- You are teaching classical feedback control.

### When to Avoid

- Your loop is dominated by pure transport delay without a rational Padé approximation.
- You are working directly from measured frequency response (use Nyquist or Bode instead).
- Polynomial degree exceeds ~20 where coefficient root-finding becomes ill-conditioned.

## Reading & Practical Tips

- Locate open-loop × poles where branches start at K_min, and ○ zeros where finite branches terminate.
- Check whether all branches stay strictly left of the Re = 0 vertical axis for stability.
- Breakaway points from the real axis mark the transition from overdamped to oscillatory response.
- Hover any branch point to read Gain K and its exact complex pole coordinates.
- Pass polynomial coefficients highest power first (e.g. [1, 3, 2] for s² + 3s + 2).
- Use a positive lower gain bound (e.g. 0.01) for logarithmic K spacing across decades.

## Related Charts

- [Smith Chart](../../science/smith-chart/): Complex-plane RF impedance matching across frequency.
- [Phase Portrait](../../science/phase-portrait/): Nonlinear state-plane trajectories in time domain.
- [Oscilloscope](../../science/oscilloscope/): Inspecting the resulting closed-loop step or waveform response.

