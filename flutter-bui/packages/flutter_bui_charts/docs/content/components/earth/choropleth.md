---
title: "Choropleth"
weight: 80
description: "A map with each region filled in a colour that stands for its value."
---

**Derived Chart · #80** · Family: [Earth & Lab Science Charts](../) · Widget: `BuiChoropleth` · **10 runnable examples**

A map with each region filled in a colour that stands for its value.

{{< flutter-stage id="chart-stage" route="/chart/choropleth?variant=0" height="460px" title="Choropleth" subtitle="US tile map" >}}

## Overview

Joins numeric values to named multi-ring region polygons under Equirectangular, Mercator, or Plane projections, shading matched regions via a scientific palette and marking missing regions neutrally.

Uniform-aspect projected polygon map on the left with crisp region borders, neutral fill for unmatched/NaN regions, hover tooltips, wheel/drag zoom, and an optional vertical colorbar on the right.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="US tile map" subtitle="One square per state coloured by value; hover a state." route="/chart/choropleth?variant=0" open="true" >}}
One square per state coloured by value; hover a state.

```dart
BuiChoropleth(data: BuiDataset.list(stats), regions: BuiDataset.list(BuiChoroplethMaps.usStateTiles()), name: (s) => s.region, value: (s) => s.value, projection: BuiChoroplethProjection.plane)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Missing data" subtitle="Regions without a value are grey." route="/chart/choropleth?variant=1" >}}
Regions without a value are grey.

```dart
BuiChoropleth(data: BuiDataset.list(halfStates), regions: BuiDataset.list(BuiChoroplethMaps.usStateTiles()), ..., scheme: BuiHeatmapScheme.purples)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Diverging scale" subtitle="A fixed −10 to 10 range on a red–blue scheme." route="/chart/choropleth?variant=2" >}}
A fixed −10 to 10 range on a red–blue scheme.

```dart
BuiChoropleth(data: BuiDataset.list(deltas), regions: regions, ..., scheme: BuiHeatmapScheme.rdBu, range: (-10, 10))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Hexagon districts" subtitle="Any polygons work; these are hexagons." route="/chart/choropleth?variant=3" >}}
Any polygons work; these are hexagons.

```dart
BuiChoropleth(data: BuiDataset.list(districts), regions: BuiDataset.list(BuiChoroplethMaps.hexDistricts(8, 6)), ..., scheme: BuiHeatmapScheme.viridis, decimals: 1)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Island provinces" subtitle="Irregular polygons for coast and upland provinces." route="/chart/choropleth?variant=4" >}}
Irregular polygons for coast and upland provinces.

```dart
BuiChoropleth(data: BuiDataset.list(provinces), regions: BuiDataset.list(BuiChoroplethMaps.islandProvinces()), ..., scheme: BuiHeatmapScheme.ylGnBu)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Continents" subtitle="Longitude and latitude, plotted as they are." route="/chart/choropleth?variant=5" >}}
Longitude and latitude, plotted as they are.

```dart
BuiChoropleth(data: BuiDataset.list(continents), regions: BuiDataset.list(BuiChoroplethMaps.worldContinents()), ..., scheme: BuiHeatmapScheme.oranges)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Mercator" subtitle="The same blocks; high latitudes stretch." route="/chart/choropleth?variant=6" >}}
The same blocks; high latitudes stretch.

```dart
BuiChoropleth(data: BuiDataset.list(continents), regions: BuiDataset.list(BuiChoroplethMaps.worldContinents()), ..., projection: BuiChoroplethProjection.mercator)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No scale bar" subtitle="scale_bar false." route="/chart/choropleth?variant=7" >}}
scale_bar false.

```dart
BuiChoropleth(data: BuiDataset.list(stats), regions: regions, ..., scaleBar: false, scheme: BuiHeatmapScheme.greens)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Fixed range" subtitle="range 0–100 keeps colours comparable between maps." route="/chart/choropleth?variant=8" >}}
range 0–100 keeps colours comparable between maps.

```dart
BuiChoropleth(data: BuiDataset.list(districts), regions: BuiDataset.list(BuiChoroplethMaps.hexDistricts(10, 5)), ..., range: (0, 100), scheme: BuiHeatmapScheme.magma)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Turnout" subtitle="Whole-number percentages." route="/chart/choropleth?variant=9" >}}
Whole-number percentages.

```dart
BuiChoropleth(data: BuiDataset.list(turnout), regions: BuiDataset.list(BuiChoroplethMaps.islandProvinces()), ..., scheme: BuiHeatmapScheme.cividis, decimals: 0)
```
{{< /flutter-variant >}}

## API Reference (`BuiChoropleth`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `regions` | `BuiDataset<BuiChoroplethRegion>` | *required* | Configures regions. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `projection` | `BuiChoroplethProjection` | `BuiChoroplethProjection.equirectangular` | Configures projection. |
| `scheme` | `BuiHeatmapScheme` | `BuiHeatmapScheme.blues` | Built-in `d3-scale-chromatic` color scheme (`BuiHeatmapScheme`) mapped across values. |
| `range` | `(double, double)?` | `null` | Configures range. |
| `decimals` | `int?` | `null` | Fixed decimal precision used when formatting numeric labels. |
| `scaleBar` | `bool` | `true` | Controls whether scale bar is enabled. |
| `showTileLabels` | `bool` | `false` | Controls whether show tile labels is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheelAndDrag` | Camera wheel and marquee drag-zoom interaction mode. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Choropleth'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have normalized rates, percentages, or indices per geographic or schematic region.
- Spatial clusters, regional gradients, or missing-reporting gaps are the central story.
- You want tile maps (US states), hex-district grids, or world projections with zero external GIS dependencies.

### When to Avoid

- Values are unnormalized raw counts that merely mirror population size.
- Exact rank comparison matters more than geography—use a Lollipop or Bar chart.

## Reading & Practical Tips

- Check the colorbar endpoints first to orient low vs high tones.
- Scan neighboring regions for spatial gradients or sharp border discontinuities.
- Grey cells denote missing data ("No data"), never zero.
- Hover any polygon to read its exact region name and formatted value.
- Normalize counts into per-capita rates or percentages before mapping.
- Pass an explicit range (e.g. (-10, 10) or (0, 100)) when comparing maps or centering diverging schemes.

## Related Charts

- [Heatmap](../../core/heatmap/): When two dimensions form a regular Cartesian matrix rather than polygons.
- [Mekko](../../diagram/mekko/): When region weight and internal breakdown matter more than map shape.
- [Waffle](../../matrix/waffle/): Unit-count proportions without geographic distortion.

