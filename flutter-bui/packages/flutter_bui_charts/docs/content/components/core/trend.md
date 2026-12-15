---
title: "Trend"
weight: 2
description: "Lines, areas, bars and steps over an ordered numeric x, with stacking, thresholds and two axes."
---

**Base Chart · #2** · Family: [Core Charts](../) · Widget: `BuiTrend` · **18 runnable examples**

Lines, areas, bars and steps over an ordered numeric x, with stacking, thresholds and two axes.

{{< flutter-stage id="chart-stage" route="/chart/trend?variant=0" height="460px" title="Trend" subtitle="Basic trend" >}}

## Overview

A trend chart plots one or more series against any numeric x that only goes up: speed, distance, depth, or load. Each series can be drawn as a line, monotone-cubic smooth curve, step function, bars, or points, stack additively or by percentage share, sit on its own left/right axis, and shade across limits.

Ordered numeric X scale, one or more Y axes (left/right, optional series-colored labels), clipped series marks (lines, filled bands, bars, or points), optional threshold lines/regions, X-aligned crosshair, and interactive list/table legend.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (18)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Basic trend" subtitle="Torque against engine speed: x must only go up." route="/chart/trend?variant=0" open="true" >}}
Torque against engine speed: x must only go up.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="From a frame" subtitle="No series: the first field is x, the rest are lines." route="/chart/trend?variant=1" >}}
No series: the first field is x, the rest are lines.

```dart
BuiTrend<List<double>>(data: BuiDataset.frame(mixFrame))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Smooth with fill" subtitle="Smooth interpolation and an opacity gradient fill." route="/chart/trend?variant=2" >}}
Smooth interpolation and an opacity gradient fill.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  interpolation: BuiTrendInterpolation.smooth,
  lineWidth: 2,
  fillOpacity: 0.4,
  gradient: BuiTrendGradientMode.opacity,
  series: [BuiTrendSeriesSpec(name: 'Power', y: (p) => p.power)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Steps" subtitle="Step after and step before." route="/chart/trend?variant=3" >}}
Step after and step before.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  interpolation: BuiTrendInterpolation.stepAfter,
  lineWidth: 2,
  series: [
    BuiTrendSeriesSpec(name: 'Boost', y: (p) => p.boost),
    BuiTrendSeriesSpec(
      name: 'Boost (before)',
      y: (p) => p.boost - 0.2,
      interpolation: BuiTrendInterpolation.stepBefore,
      lineStyle: BuiLineStyle.dashedStyle,
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Bars" subtitle="Draw style bars, 80% of the column width." route="/chart/trend?variant=4" >}}
Draw style bars, 80% of the column width.

```dart
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  drawStyle: BuiTrendDrawStyle.bars,
  fillOpacity: 0.7,
  barWidthFactor: 0.8,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Points" subtitle="Draw style points." route="/chart/trend?variant=5" >}}
Draw style points.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  drawStyle: BuiTrendDrawStyle.points,
  pointSize: 8,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Stacked" subtitle="Normal stacking with filled areas." route="/chart/trend?variant=6" >}}
Normal stacking with filled areas.

```dart
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  stacking: BuiTrendStacking.normalDefault,
  fillOpacity: 0.5,
  lineWidth: 1,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Percent stacking" subtitle="Each series as a share of the total, with a multi tooltip." route="/chart/trend?variant=7" >}}
Each series as a share of the total, with a multi tooltip.

```dart
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  stacking: BuiTrendStacking.percentDefault,
  fillOpacity: 0.8,
  interpolation: BuiTrendInterpolation.smooth,
  tooltip: BuiTooltipConfig.multi(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Two axes" subtitle="A second y axis on the right, coloured like its series." route="/chart/trend?variant=8" >}}
A second y axis on the right, coloured like its series.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  xAxis: BuiAxisConfig(label: 'RPM'),
  yAxis: BuiAxisConfig(label: 'Nm'),
  lineWidth: 2,
  tooltip: BuiTooltipConfig.multi(),
  series: [
    BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque),
    BuiTrendSeriesSpec(
      name: 'Power',
      y: (p) => p.power,
      yAxis: BuiAxisConfig(label: 'hp', colorMode: BuiAxisColorMode.series),
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Thresholds" subtitle="Dashed threshold lines over shaded threshold areas." route="/chart/trend?variant=9" >}}
Dashed threshold lines over shaded threshold areas.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  thresholds: torqueLimits,
  thresholdsStyle: BuiTrendThresholdsStyle.dashedAndArea,
  lineWidth: 2,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Colour by thresholds" subtitle="Gradient mode scheme: the line and fill change colour with the value." route="/chart/trend?variant=10" >}}
Gradient mode scheme: the line and fill change colour with the value.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  thresholds: torqueLimits,
  gradient: BuiTrendGradientMode.scheme,
  fillOpacity: 0.3,
  lineWidth: 3,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Hue gradient" subtitle="Gradient mode hue." route="/chart/trend?variant=11" >}}
Gradient mode hue.

```dart
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  gradient: BuiTrendGradientMode.hue,
  fillOpacity: 0.6,
  lineWidth: 2,
  interpolation: BuiTrendInterpolation.smooth,
  series: [BuiTrendSeriesSpec(name: 'Power', y: (p) => p.power, color: Color(0xFF8839EF))],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Missing values" subtitle="Gaps at missing values or wide x jumps, or spanned." route="/chart/trend?variant=12" >}}
Gaps at missing values or wide x jumps, or spanned.

```dart
BuiTrend<List<double>>(
  data: BuiDataset.frame(gappyFrame),
  lineWidth: 2,
  insertNulls: 3.0,
  series: [
    BuiTrendFieldSpec(name: 'Gaps', y: (r) => r[1]),
    BuiTrendFieldSpec(
      name: 'Spanned',
      y: (r) => r[2],
      spanNulls: BuiTrendNullSpan.always(),
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Min / max band" subtitle="Fill below to: a band between two series." route="/chart/trend?variant=13" >}}
Fill below to: a band between two series.

```dart
BuiTrend<List<double>>(
  data: BuiDataset.frame(latencyFrame),
  tooltip: BuiTooltipConfig.multi(sort: BuiSortOrder.descending),
  series: [
    BuiTrendSeriesSpec(name: 'max', y: (r) => r[3], lineWidth: 0, fillBelowTo: 'min'),
    BuiTrendSeriesSpec(name: 'p50', y: (r) => r[1], lineWidth: 2),
    BuiTrendSeriesSpec(name: 'min', y: (r) => r[2], lineWidth: 0),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="15" title="Negative Y and constant" subtitle="One series flipped below zero, one drawn as a constant." route="/chart/trend?variant=14" >}}
One series flipped below zero, one drawn as a constant.

```dart
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  fillOpacity: 0.3,
  series: [
    BuiTrendFieldSpec(name: 'Cars', y: (r) => r[1]),
    BuiTrendFieldSpec(name: 'Bikes (down)', y: (r) => r[2], transform: BuiTrendValueTransform.negativeY),
    BuiTrendFieldSpec(name: 'Average', y: (_) => 24, transform: BuiTrendValueTransform.constant, lineStyle: BuiLineStyle.dottedStyle, lineWidth: 2, fillOpacity: 0),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="16" title="Legend table and values" subtitle="Calcs in a table legend, values above every point." route="/chart/trend?variant=15" >}}
Calcs in a table legend, values above every point.

```dart
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  showPoints: BuiPointsMode.always,
  showValues: true,
  legend: BuiLegendConfig.table(
    placement: BuiLegendPlacement.right,
    calcs: BuiCalcSet.of([BuiCalc.min, BuiCalc.mean, BuiCalc.max]),
  ),
  tooltip: BuiTooltipConfig.multi(hideZeros: true),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="17" title="Live data" subtitle="A signal as data: the chart redraws when it changes." route="/chart/trend?variant=16" >}}
A signal as data: the chart redraws when it changes.

```dart
BuiTrend<Pull>(
  data: BuiDataset.listenable(torqueNotifier),
  x: (p) => p.rpm,
  lineWidth: 2,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="18" title="Unsorted x" subtitle="What you see when x is not in ascending order." route="/chart/trend?variant=17" >}}
What you see when x is not in ascending order.

```dart
BuiTrend<(double, double)>(
  data: BuiDataset.list([(3, 1), (1, 2), (2, 3)]),
  x: (p) => p.$1,
  series: [BuiTrendSeriesSpec(y: (p) => p.$2)],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiTrend`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying ordered rows or columnar `BuiDataFrame` series. |
| `x` | `double Function(T row)?` | `null` | Accessor returning the ordered numeric X value for each row. |
| `xField` | `String?` | `null` | Optional column name used as the X axis when reading a `BuiDataFrame`. |
| `series` | `List<BuiTrendSeriesSpec<T>>` | `const <BuiTrendSeriesSpec<Never>>[]` | Explicit series definitions overriding auto-detected frame columns. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal X-axis scale, label, tick, and grid configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Default vertical Y-axis configuration shared by primary series. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend placement and layout mode (`hidden`, `list`, `table`). |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Hover crosshair and tooltip configuration (`single`, `multi`, `hidden`). |
| `thresholds` | `BuiThresholds?` | `null` | Stepped threshold bands rendered as lines, shaded areas, or gradient stops. |
| `scheme` | `BuiChartColorRamp?` | `null` | Default color ramp applied when [gradient] is `BuiTrendGradientMode.scheme`. |
| `drawStyle` | `BuiTrendDrawStyle` | `BuiTrendDrawStyle.line` | Default geometry (`line`, `bars`, or `points`) for series without overrides. |
| `interpolation` | `BuiTrendInterpolation` | `BuiTrendInterpolation.linear` | Line path interpolation (`linear`, `smooth`, `stepBefore`, or `stepAfter`). |
| `lineWidth` | `double` | `1.0` | Default stroke width in logical pixels for line and outline marks. |
| `lineStyle` | `BuiLineStyle` | `const BuiLineStyle.solid()` | Default stroke dash pattern (`solid`, `dash`, or `dot`). |
| `fillOpacity` | `double` | `0.0` | Area fill opacity beneath lines or inside bars (`0.0 .. 1.0`). |
| `gradient` | `BuiTrendGradientMode` | `BuiTrendGradientMode.none` | Gradient fill/stroke mode (`none`, `opacity`, `hue`, or `scheme`). |
| `fillBelowTo` | `String` | `''` | Name of a second series to fill a shaded confidence band down to. |
| `showPoints` | `BuiPointsMode` | `BuiPointsMode.auto` | Visibility rule for vertex point markers (`auto`, `always`, or `never`). |
| `pointSize` | `double` | `5.0` | Diameter of rendered point markers in logical pixels. |
| `showValues` | `bool` | `false` | Draws formatted numeric value labels directly on marks when `true`. |
| `spanNulls` | `BuiTrendNullSpan` | `const BuiTrendNullSpan.never()` | Policy for connecting across missing (`null` / `NaN`) Y values. |
| `insertNulls` | `double` | `double.infinity` | Maximum X-interval gap above which a visual break is inserted. |
| `barAlignment` | `BuiTrendBarAlignment` | `BuiTrendBarAlignment.center` | Horizontal alignment of bar marks relative to each X coordinate. |
| `barWidthFactor` | `double` | `0.6` | Fraction of each X-step slot width occupied by bar marks (`0.0 .. 1.0`). |
| `barMaxWidth` | `double` | `200.0` | Maximum width of an individual bar mark in logical pixels. |
| `stacking` | `BuiTrendStacking` | `const BuiTrendStacking.none()` | Series stacking mode (`none`, `normal`, or `percent`). |
| `transform` | `BuiTrendValueTransform` | `BuiTrendValueTransform.none` | Value pre-transform applied before plotting (`none`, `negativeY`, etc.). |
| `thresholdsStyle` | `BuiTrendThresholdsStyle` | `BuiTrendThresholdsStyle.off` | Visual rendering style for [thresholds] (`off`, `line`, `area`, `series`). |
| `hideFrom` | `BuiHideFrom` | `BuiHideFrom.none` | Hides series from tooltip, legend, or canvas surfaces. |
| `annotations` | `List<BuiTrendAnnotation>` | `const <BuiTrendAnnotation>[]` | Vertical marker lines and shaded event regions overlaid on the plot. |
| `exemplars` | `List<(double, double)>` | `const <(double, double)>[]` | Highlighted `(x, y)` exemplar coordinates drawn as accent diamonds/dots. |
| `exemplarColor` | `Color?` | `null` | Color override for [exemplars] markers. |
| `orientation` | `BuiTrendOrientation` | `BuiTrendOrientation.auto` | Chart orientation (`auto`, `horizontal`, or `vertical`). |
| `keyboard` | `bool` | `true` | Enables `ArrowLeft`/`ArrowRight` keyboard stepping across data points. |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user drags a zoom/selection range. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller shared across linked charts. |
| `semanticLabel` | `String` | `'Trend chart'` | Screen-reader label announced for the trend chart. |

## Design Guidance

### When to Use

- x is ordered and numeric (distance, speed, depth, load) and you want to see how one or more values change along it.
- Several series share one x and you want them aligned in a shared tooltip.
- Parts of a total over x: stacked areas, or percent stacking when shares are the point.
- A value has a limit: draw it as a threshold line or shaded band, or shade the line by threshold.
- Two measures with different units, such as torque and power over RPM, each on its own axis.

### When to Avoid

- x is a clock — use Time Series for calendar ticks, timezones, and time compare.
- x is a category — joining discrete categories with a line implies intermediate values exist.
- x is not ordered, or multiple y values share one x — use XY Chart.
- Many overlapping series wander across the same range — isolate or use Horizon strips.

## Reading & Practical Tips

- Read the left/right Y axis bounds first; auto ranges fit the data rather than anchoring to zero.
- Notice gaps: by default a missing (NaN) sample breaks the line to show missing data.
- For stacked series, read the top edge as the total and each band thickness as that series contribution.
- Hover for aligned values; click a legend entry to isolate a series, or Ctrl/Cmd-click to multi-toggle.
- Use Points for raw discrete samples, StepAfter for held states, and Line for continuous measurements.
- Never stack series measured in incompatible units.
- Fix softMin: 0 for bar and area series so heights remain proportional.
- Trend requires ascending X values; unsorted X triggers a validation warning.

## Related Charts

- [Time Series](../../core/time-series/): The same chart with a time axis, timezones, annotations, and time compare.
- [XY Chart](../../core/xy-chart/): When x is not ordered or you have several y values at one x.
- [Candlestick](../../core/candlestick/): When each x carries open, high, low, and close rather than one value.
- [Horizon](../../distribution/horizon/): When you have dozens of series and need each in a compact strip.

