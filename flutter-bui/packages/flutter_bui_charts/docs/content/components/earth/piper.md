---
title: "Piper"
weight: 77
description: "Six ions, three plots and one diamond: the fingerprint of a water sample, and a map of what it has mixed with."
---

**Derived Chart · #77** · Family: [Earth & Lab Science Charts](../) · Widget: `BuiPiper` · **10 runnable examples**

Six ions, three plots and one diamond: the fingerprint of a water sample, and a map of what it has mixed with.

{{< flutter-stage id="chart-stage" route="/chart/piper?variant=0" height="460px" title="Piper" subtitle="Three aquifers" >}}

## Overview

Projects six major groundwater ions (Ca²⁺, Mg²⁺, Na⁺+K⁺ and HCO₃⁻, SO₄²⁻, Cl⁻ in meq/L) simultaneously onto a cation triangle, an anion triangle, and a central hydrochemical facies diamond.

Bottom-left ternary shows cation charge shares; bottom-right ternary shows anion charge shares; upper 45°-rotated diamond plots alkali share vs strong-acid share so freshwater, marine, gypsum, and alkali facies separate into four quadrants.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Three aquifers" subtitle="Cations bottom left, anions bottom right and both projected into the diamond; hover a point for its ion shares." route="/chart/piper?variant=0" open="true" >}}
Cations bottom left, anions bottom right and both projected into the diamond; hover a point for its ion shares.

```dart
BuiPiper(data: BuiDataset.list(basin), calcium: (w) => w.ca, magnesium: (w) => w.mg, sodium: (w) => w.na, bicarbonate: (w) => w.hco3, sulfate: (w) => w.so4, chloride: (w) => w.cl, group: (w) => w.aquifer)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="One well field" subtitle="A single group." route="/chart/piper?variant=1" >}}
A single group.

```dart
BuiPiper(data: BuiDataset.list(wells), calcium: (w) => w.ca, magnesium: (w) => w.mg, sodium: (w) => w.na, bicarbonate: (w) => w.hco3, sulfate: (w) => w.so4, chloride: (w) => w.cl)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Seawater intrusion" subtitle="Fresh water turning into seawater moves across every panel." route="/chart/piper?variant=2" >}}
Fresh water turning into seawater moves across every panel.

```dart
BuiPiper(data: BuiDataset.list(mixingLine), calcium: (w) => w.ca, ..., pointSize: 7)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Legend on the right" subtitle="Click an aquifer to hide it." route="/chart/piper?variant=3" >}}
Click an aquifer to hide it.

```dart
BuiPiper(data: BuiDataset.list(basin), ..., group: (w) => w.aquifer, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Small points" subtitle="point_size 3." route="/chart/piper?variant=4" >}}
point_size 3.

```dart
BuiPiper(data: BuiDataset.list(basin), ..., group: (w) => w.aquifer, pointSize: 3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Dolomite water" subtitle="Magnesium-rich bicarbonate water." route="/chart/piper?variant=5" >}}
Magnesium-rich bicarbonate water.

```dart
BuiPiper(data: BuiDataset.list(dolomite), calcium: (w) => w.ca, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Brines" subtitle="Sodium chloride waters at the right of the diamond." route="/chart/piper?variant=6" >}}
Sodium chloride waters at the right of the diamond.

```dart
BuiPiper(data: BuiDataset.list(brines), calcium: (w) => w.ca, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Wet and dry seasons" subtitle="The same wells in two seasons." route="/chart/piper?variant=7" >}}
The same wells in two seasons.

```dart
BuiPiper(data: BuiDataset.list(seasonalWells), ..., group: (w) => w.aquifer)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Three samples" subtitle="One of each water type." route="/chart/piper?variant=8" >}}
One of each water type.

```dart
BuiPiper(data: BuiDataset.list(threeTypes), ..., pointSize: 8)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Compact" subtitle="A smaller diagram without a legend." route="/chart/piper?variant=9" >}}
A smaller diagram without a legend.

```dart
BuiPiper(data: BuiDataset.list(basin), ..., legend: BuiLegendConfig.hidden())
```
{{< /flutter-variant >}}

## API Reference (`BuiPiper`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `calcium` | `double Function(T row)` | *required* | Callback or accessor for calcium. |
| `magnesium` | `double Function(T row)` | *required* | Callback or accessor for magnesium. |
| `sodium` | `double Function(T row)` | *required* | Callback or accessor for sodium. |
| `bicarbonate` | `double Function(T row)` | *required* | Callback or accessor for bicarbonate. |
| `sulfate` | `double Function(T row)` | *required* | Callback or accessor for sulfate. |
| `chloride` | `double Function(T row)` | *required* | Callback or accessor for chloride. |
| `name` | `String Function(T row)?` | `null` | Callback or accessor for name. |
| `group` | `String Function(T row)?` | `null` | Callback or accessor for group. |
| `pointSize` | `double` | `5.0` | Marker diameter in logical pixels. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheelAndDrag` | Camera wheel and marquee drag-zoom interaction mode. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Piper'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have major-ion water chemistry analyses in charge-equivalent units (meq/L).
- You want to classify aquifer hydrochemical facies or detect seawater/brine mixing lines.
- You are tracking seasonal or flow-path evolution across monitoring wells.

### When to Avoid

- Total dissolved solids (salinity magnitude) is the main story—Piper normalizes totals.
- Concentrations are still in raw mg/L and have not been divided by equivalent weights.
- Trace metals or nutrients rather than the six major ions drive the analysis.

## Reading & Practical Tips

- Check cation dominance on the bottom-left and anion dominance on the bottom-right.
- Read overall water type in the diamond: bottom = Ca-HCO₃ fresh, top = Na-Cl brine, left = Ca-SO₄/Cl.
- Collinear points across all three panels indicate conservative two-endmember mixing.
- Hover any dot to highlight all three projections of that sample and inspect all six ion shares.
- Convert mg/L to meq/L using equivalent weights (Ca 20.04, Mg 12.15, Na 22.99, HCO₃ 61.02, SO₄ 48.03, Cl 35.45).
- Combine Na⁺ + K⁺ and HCO₃⁻ + CO₃²⁻ before passing values.

## Related Charts

- [Ternary](../../earth/ternary/): Single three-component simplex used for each lower triangle.
- [Stüve](../../earth/stuve/): Atmospheric counterpart embedding physical laws in chart coordinates.
- [Choropleth](../../earth/choropleth/): Mapping spatial distribution of aquifer metrics across regions.

