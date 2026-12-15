---
title: "Smith Chart"
weight: 72
description: "Every possible impedance squeezed inside one circle, so matching an antenna becomes a walk instead of an algebra problem."
---

**Derived Chart · #72** · Family: [Science Charts](../) · Widget: `BuiSmithChart` · **10 runnable examples**

Every possible impedance squeezed inside one circle, so matching an antenna becomes a walk instead of an algebra problem.

{{< flutter-stage id="chart-stage" route="/chart/smith-chart?variant=0" height="460px" title="Smith Chart" subtitle="Series RLC" >}}

## Overview

Maps complex load impedances Z = R + jX normalized by Z₀ onto the unit reflection-coefficient disc Γ = (z − 1)/(z + 1) over constant-resistance circles and constant-reactance arcs.

Center Γ = 0 is a perfect Z₀ match; outer rim |Γ| = 1 is total reflection; horizontal axis is pure resistance (inductive above, capacitive below); optional dashed admittance grid mirrors the impedance circles.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Series RLC" subtitle="A 30 Ω resonator swept from 1 to 100 MHz traces a circle of constant resistance." route="/chart/smith-chart?variant=0" open="true" >}}
A 30 Ω resonator swept from 1 to 100 MHz traces a circle of constant resistance.

```dart
BuiSmithChart(data: BuiDataset.list(rlcSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Antenna match" subtitle="Measured impedance against 75 Ω with a lighter grid." route="/chart/smith-chart?variant=1" >}}
Measured impedance against 75 Ω with a lighter grid.

```dart
BuiSmithChart(data: BuiDataset.list(antenna), resistance: (s) => s.resistance, reactance: (s) => s.reactance, impedance: 75, grid: [0.25, 1, 4])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Admittance grid" subtitle="overlay Admittance mirrors the grid for shunt matching." route="/chart/smith-chart?variant=2" >}}
overlay Admittance mirrors the grid for shunt matching.

```dart
BuiSmithChart(data: BuiDataset.list(antenna), resistance: (s) => s.resistance, reactance: (s) => s.reactance, overlay: BuiSmithGrid.admittance)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Impedance and admittance" subtitle="Both grids together, the admittance one dashed." route="/chart/smith-chart?variant=3" >}}
Both grids together, the admittance one dashed.

```dart
BuiSmithChart(data: BuiDataset.list(antenna), resistance: (s) => s.resistance, reactance: (s) => s.reactance, overlay: BuiSmithGrid.both)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Along a line" subtitle="A 100 Ω load seen through half a wavelength of 50 Ω line circles the centre." route="/chart/smith-chart?variant=4" >}}
A 100 Ω load seen through half a wavelength of 50 Ω line circles the centre.

```dart
BuiSmithChart(data: BuiDataset.list(lineSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Complex load" subtitle="25 + j40 Ω along a quarter wave." route="/chart/smith-chart?variant=5" >}}
25 + j40 Ω along a quarter wave.

```dart
BuiSmithChart(data: BuiDataset.list(quarterWave), resistance: (s) => s.resistance, reactance: (s) => s.reactance, overlay: BuiSmithGrid.both)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Fine grid" subtitle="More resistance circles and reactance arcs." route="/chart/smith-chart?variant=6" >}}
More resistance circles and reactance arcs.

```dart
BuiSmithChart(data: BuiDataset.list(rlcSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance, grid: [0.1, 0.2, 0.3, 0.5, 0.7, 1, 1.5, 2, 3, 5, 10])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="25 Ω system" subtitle="A different reference impedance." route="/chart/smith-chart?variant=7" >}}
A different reference impedance.

```dart
BuiSmithChart(data: BuiDataset.list(rlcSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance, impedance: 25)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Near the centre" subtitle="A well-matched load stays close to Γ = 0." route="/chart/smith-chart?variant=8" >}}
A well-matched load stays close to Γ = 0.

```dart
BuiSmithChart(data: BuiDataset.list(matchedSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance, pointSize: 3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Spot measurements" subtitle="Separate loads joined in order." route="/chart/smith-chart?variant=9" >}}
Separate loads joined in order.

```dart
BuiSmithChart(data: BuiDataset.list(spots), resistance: (s) => s.resistance, reactance: (s) => s.reactance, pointSize: 7)
```
{{< /flutter-variant >}}

## API Reference (`BuiSmithChart`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `resistance` | `double Function(T row)` | *required* | Callback or accessor for resistance. |
| `reactance` | `double Function(T row)` | *required* | Callback or accessor for reactance. |
| `impedance` | `double` | `50.0` | Configures impedance. |
| `grid` | `List<double>` | `const <double>[0.2, 0.5, 1.0, 2.0, 5.0]` | Configures grid. |
| `overlay` | `BuiSmithGrid` | `BuiSmithGrid.impedance` | Configures overlay. |
| `color` | `Color?` | `null` | Configures color. |
| `pointSize` | `double` | `5.0` | Marker diameter in logical pixels. |
| `showLines` | `bool` | `true` | Controls whether show lines is enabled. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Smith Chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have VNA or simulated impedance sweeps across frequency and want to assess matching.
- You are designing L/C/stub matching networks hopping between series impedance and shunt admittance.
- You are comparing antennas, filters, or transmission-line loads on a standard RF background.

### When to Avoid

- Your audience is unfamiliar with RF engineering—plot return loss (|S₁₁| in dB) versus frequency instead.
- Active negative-resistance circuits push |Γ| > 1 outside the passive unit disc.

## Reading & Practical Tips

- Check proximity to the center: closer to Γ = 0 means lower reflection and lower VSWR.
- Points above the horizontal axis are inductive (+jX); points below are capacitive (−jX).
- Rotating along a lossless transmission line traces a circle centered on Γ = 0.
- Hover any point to inspect Z, Re Γ, Im Γ, |Γ|, and VSWR.
- Set impedance to match your actual system Z₀ (50 Ω, 75 Ω, 25 Ω).
- Sort sweep rows by frequency so connected segments follow the physical locus.

## Related Charts

- [Root Locus](../../science/root-locus/): Complex s-plane pole trajectories for feedback loops.
- [Radiation Pattern](../../science/radiation-pattern/): Directional far-field gain once power leaves the matched feedline.
- [Eye Diagram](../../science/eye-diagram/): Time-domain signal integrity on high-speed serial links.

