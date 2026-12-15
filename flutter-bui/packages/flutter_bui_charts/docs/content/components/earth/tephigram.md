---
title: "Tephigram"
weight: 79
description: "A sounding on a grid of temperature against entropy, where equal areas stand for equal energy."
---

**Derived Chart · #79** · Family: [Earth & Lab Science Charts](../) · Widget: `BuiTephigram` · **10 runnable examples**

A sounding on a grid of temperature against entropy, where equal areas stand for equal energy.

{{< flutter-stage id="chart-stage" route="/chart/tephigram?variant=0" height="460px" title="Tephigram" subtitle="Mid-latitude" >}}

## Overview

Plots atmospheric soundings on 45°-rotated (T, ln θ) temperature–entropy coordinates with isotropic scaling so enclosed parcel loops directly represent convective energy (CAPE/CIN).

Isotherms slope up-right (+45°), dry adiabats slope up-left (−45°) at right angles, gently curved isobars run nearly horizontal, and red/green curves trace environmental temperature and dew point.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Mid-latitude" subtitle="Temperature in red and dew point in green over isobars, isotherms, dry and moist adiabats and mixing-ratio lines. Hover a level." route="/chart/tephigram?variant=0" open="true" >}}
Temperature in red and dew point in green over isobars, isotherms, dry and moist adiabats and mixing-ratio lines. Hover a level.

```dart
BuiTephigram(data: BuiDataset.list(sounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Tropical" subtitle="A warm, humid column." route="/chart/tephigram?variant=1" >}}
A warm, humid column.

```dart
BuiTephigram(data: BuiDataset.list(tropicalSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Low inversion" subtitle="Warming up to 850 hPa traps the boundary layer." route="/chart/tephigram?variant=2" >}}
Warming up to 850 hPa traps the boundary layer.

```dart
BuiTephigram(data: BuiDataset.list(inversionSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Desert" subtitle="A hot surface with a dry, steep lapse rate." route="/chart/tephigram?variant=3" >}}
A hot surface with a dry, steep lapse rate.

```dart
BuiTephigram(data: BuiDataset.list(desertSounding), ..., temperatureRange: (-50, 50))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No dew point" subtitle="Only the temperature line." route="/chart/tephigram?variant=4" >}}
Only the temperature line.

```dart
BuiTephigram(data: BuiDataset.list(sounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Lower troposphere" subtitle="pressure_range 1050–500 hPa." route="/chart/tephigram?variant=5" >}}
pressure_range 1050–500 hPa.

```dart
BuiTephigram(data: BuiDataset.list(sounding), ..., pressureRange: (1050, 500), temperatureRange: (-20, 35))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Grid only" subtitle="Adiabats and mixing-ratio lines turned off." route="/chart/tephigram?variant=6" >}}
Adiabats and mixing-ratio lines turned off.

```dart
BuiTephigram(data: BuiDataset.list(sounding), ..., adiabats: false, moist: false, mixing: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Dry adiabats only" subtitle="Moist adiabats and mixing ratio off." route="/chart/tephigram?variant=7" >}}
Moist adiabats and mixing ratio off.

```dart
BuiTephigram(data: BuiDataset.list(sounding), ..., moist: false, mixing: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Winter" subtitle="A cold column with an inversion." route="/chart/tephigram?variant=8" >}}
A cold column with an inversion.

```dart
BuiTephigram(data: BuiDataset.list(winterSounding), ..., temperatureRange: (-60, 20))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Saturated" subtitle="Dew point close to temperature all the way up." route="/chart/tephigram?variant=9" >}}
Dew point close to temperature all the way up.

```dart
BuiTephigram(data: BuiDataset.list(saturatedSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

## API Reference (`BuiTephigram`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `pressure` | `double Function(T row)` | *required* | Callback or accessor for pressure. |
| `temperature` | `double Function(T row)` | *required* | Callback or accessor for temperature. |
| `dewpoint` | `double Function(T row)?` | `null` | Callback or accessor for dewpoint. |
| `pressureRange` | `(double, double)` | `const (1050.0, 100.0)` | Configures pressure range. |
| `temperatureRange` | `(double, double)` | `const (-40.0, 40.0)` | Configures temperature range. |
| `adiabats` | `bool` | `true` | Controls whether adiabats is enabled. |
| `moist` | `bool` | `true` | Controls whether moist is enabled. |
| `mixing` | `bool` | `true` | Controls whether mixing is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheel` | Camera wheel and marquee drag-zoom interaction mode. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Tephigram'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want enclosed areas between a lifted parcel and environment to be strictly proportional to energy (CAPE and CIN).
- You work in meteorology or atmospheric physics teaching thermodynamic work cycles.
- You want dry adiabats, moist adiabats, and mixing-ratio lines on an orthogonal T–ln θ grid.

### When to Avoid

- You prefer horizontal straight isotherms and vertical T axes—use Stüve instead.
- You want wind vectors—place a Hodograph alongside.

## Reading & Practical Tips

- Small separation between red temperature and green dew point indicates moist/cloud layers.
- Lift a surface parcel up the dry adiabat (−45°) until it meets the surface mixing-ratio line (LCL), then follow the moist adiabat.
- Regions where the parcel curve lies warmer (rightward) than the red environment curve represent positive CAPE.
- Hover any pressure level to read T, Td, w_s, and θ.
- Widen temperatureRange (e.g. −60 to 20 °C) for polar or high-tropopause winter soundings.
- Both axes share an identical pixel scale so geometric area preserves ∮ T ds.

## Related Charts

- [Stüve](../../earth/stuve/): Simpler straight-isobar / straight-adiabat sounding diagram.
- [Hodograph](../../science/hodograph/): Wind-shear companion determining storm organization alongside CAPE.
- [Ternary Contour](../../earth/ternary-contour/): Thermodynamic surfaces over compositional space.

