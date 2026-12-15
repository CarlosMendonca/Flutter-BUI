---
title: "Stüve"
weight: 78
description: "A weather balloon’s temperature and dew point against pressure, on a grid where dry air rises along straight lines."
---

**Derived Chart · #78** · Family: [Earth & Lab Science Charts](../) · Widget: `BuiStuve` · **10 runnable examples**

A weather balloon’s temperature and dew point against pressure, on a grid where dry air rises along straight lines.

{{< flutter-stage id="chart-stage" route="/chart/stuve?variant=0" height="460px" title="Stüve" subtitle="Mid-latitude" >}}

## Overview

Plots vertical atmospheric soundings (pressure, temperature, dew point) on (T, −p^0.2857) coordinates over isobars, isotherms, straight dry adiabats, curved moist pseudo-adiabats, and saturation mixing-ratio lines.

Horizontal axis is temperature (°C); vertical axis is pressure p^κ from 1050 to 100 hPa. Red profile is environmental temperature, green profile is dew point, overlaid on thermodynamic reference lines.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Mid-latitude" subtitle="Temperature in red and dew point in green over isobars, isotherms, dry and moist adiabats and mixing-ratio lines. Hover a level." route="/chart/stuve?variant=0" open="true" >}}
Temperature in red and dew point in green over isobars, isotherms, dry and moist adiabats and mixing-ratio lines. Hover a level.

```dart
BuiStuve(data: BuiDataset.list(sounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Tropical" subtitle="A warm, humid column." route="/chart/stuve?variant=1" >}}
A warm, humid column.

```dart
BuiStuve(data: BuiDataset.list(tropicalSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Low inversion" subtitle="Warming up to 850 hPa traps the boundary layer." route="/chart/stuve?variant=2" >}}
Warming up to 850 hPa traps the boundary layer.

```dart
BuiStuve(data: BuiDataset.list(inversionSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Desert" subtitle="A hot surface with a dry, steep lapse rate." route="/chart/stuve?variant=3" >}}
A hot surface with a dry, steep lapse rate.

```dart
BuiStuve(data: BuiDataset.list(desertSounding), ..., temperatureRange: (-50, 50))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No dew point" subtitle="Only the temperature line." route="/chart/stuve?variant=4" >}}
Only the temperature line.

```dart
BuiStuve(data: BuiDataset.list(sounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Lower troposphere" subtitle="pressure_range 1050–500 hPa." route="/chart/stuve?variant=5" >}}
pressure_range 1050–500 hPa.

```dart
BuiStuve(data: BuiDataset.list(sounding), ..., pressureRange: (1050, 500), temperatureRange: (-20, 35))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Grid only" subtitle="Adiabats and mixing-ratio lines turned off." route="/chart/stuve?variant=6" >}}
Adiabats and mixing-ratio lines turned off.

```dart
BuiStuve(data: BuiDataset.list(sounding), ..., adiabats: false, moist: false, mixing: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Dry adiabats only" subtitle="Moist adiabats and mixing ratio off." route="/chart/stuve?variant=7" >}}
Moist adiabats and mixing ratio off.

```dart
BuiStuve(data: BuiDataset.list(sounding), ..., moist: false, mixing: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Winter" subtitle="A cold column with an inversion." route="/chart/stuve?variant=8" >}}
A cold column with an inversion.

```dart
BuiStuve(data: BuiDataset.list(winterSounding), ..., temperatureRange: (-60, 20))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Saturated" subtitle="Dew point close to temperature all the way up." route="/chart/stuve?variant=9" >}}
Dew point close to temperature all the way up.

```dart
BuiStuve(data: BuiDataset.list(saturatedSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)
```
{{< /flutter-variant >}}

## API Reference (`BuiStuve`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `pressure` | `double Function(T row)` | *required* | Callback or accessor for pressure. |
| `temperature` | `double Function(T row)` | *required* | Callback or accessor for temperature. |
| `dewpoint` | `double Function(T row)?` | `null` | Callback or accessor for dewpoint. |
| `pressureRange` | `(double, double)` | `const (1050.0, 100.0)` | Configures pressure range. |
| `temperatureRange` | `(double, double)` | `const (-80.0, 40.0)` | Configures temperature range. |
| `adiabats` | `bool` | `true` | Controls whether adiabats is enabled. |
| `moist` | `bool` | `true` | Controls whether moist is enabled. |
| `mixing` | `bool` | `true` | Controls whether mixing is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheel` | Camera wheel and marquee drag-zoom interaction mode. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Stüve'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have radiosonde or model soundings and want to judge atmospheric stability, inversions, and cloud base.
- You want straight dry adiabats and horizontal isobars for clear teaching and parcel tracing.
- You are comparing boundary-layer mixing depth and convective lids.

### When to Avoid

- You need enclosed parcel loop areas to equal exact CAPE/CIN energy—use Tephigram instead.
- You want wind speed and shear—pair with a Hodograph.

## Reading & Practical Tips

- Where red temperature and green dew point converge, relative humidity nears 100% (cloud layers).
- Compare environmental lapse rate with dry adiabats: steeper cooling is absolutely unstable; warming upward is an inversion lid.
- Follow the surface dry adiabat to the surface dew-point mixing-ratio line to locate LCL cloud base.
- Hover any pressure level to read Temperature, Dew point, Mixing ratio, and θ.
- Supply pressure in hPa and temperatures in °C.
- Narrow pressureRange (e.g. 1050–500 hPa) to inspect boundary-layer inversions in detail.

## Related Charts

- [Tephigram](../../earth/tephigram/): Equal-area thermodynamic diagram where loop area equals CAPE/CIN energy.
- [Hodograph](../../science/hodograph/): Companion wind-shear profile for the same sounding.
- [Ternary Contour](../../earth/ternary-contour/): Physical contour surfaces on custom scientific coordinates.

