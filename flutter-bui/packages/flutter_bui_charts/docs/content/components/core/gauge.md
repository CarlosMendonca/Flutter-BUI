---
title: "Gauge"
weight: 12
description: "A value on a dial, between a minimum and a maximum, with the limits marked on the rim."
---

**Derived Chart · #12** · Family: [Core Charts](../) · Widget: `BuiGauge` · **13 runnable examples**

A value on a dial, between a minimum and a maximum, with the limits marked on the rim.

{{< flutter-stage id="chart-stage" route="/chart/gauge?variant=0" height="460px" title="Gauge" subtitle="Gauge" >}}

## Overview

Gauge renders one or more values on a classic 220° horseshoe arc or 360° circular ring, pairing the main value arc with an outer threshold band ring, optional rim labels, segmented ticks, glows, bidirectional neutral anchors, and a smooth sparkline.

Computes concentric radii from available tile dimensions so rim labels, threshold bands, rounded endcaps, center value/name text, and bottom sparklines never collide.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (13)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Gauge" subtitle="The last CPU reading on a 220° arc with threshold markers and a sparkline." route="/chart/gauge?variant=0" open="true" >}}
The last CPU reading on a 220° arc with threshold markers and a sparkline.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  thresholds: loadThresholds,
  format: (v) => '${v.toStringAsFixed(0)}%',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Circle" subtitle="shape Circle: a full ring." route="/chart/gauge?variant=1" >}}
shape Circle: a full ring.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  shape: BuiGaugeShape.circle,
  thresholds: loadThresholds,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Rounded bar" subtitle="Rounded ends, a wider bar and point markers." route="/chart/gauge?variant=2" >}}
Rounded ends, a wider bar and point markers.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  barShape: BuiGaugeBarShape.rounded,
  barWidthFactor: 0.8,
  sparkline: false,
  thresholds: loadThresholds,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Segments" subtitle="20 segments, each coloured by the threshold it represents." route="/chart/gauge?variant=3" >}}
20 segments, each coloured by the threshold it represents.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  segmentCount: 20,
  segmentSpacing: 0.4,
  sparkline: false,
  thresholds: loadThresholds,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Effects" subtitle="Gradient, bar glow, centre glow and a glowing endpoint." route="/chart/gauge?variant=4" >}}
Gradient, bar glow, centre glow and a glowing endpoint.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.temperature,
  x: (s) => s.time,
  min: 0,
  max: 100,
  effects: const BuiGaugeEffects.all(),
  barShape: BuiGaugeBarShape.rounded,
  endpointMarker: BuiGaugeEndpointMarker.glow,
  thresholds: heatThresholds,
  format: _fmtCelsius,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Threshold labels" subtitle="Threshold values written around the arc." route="/chart/gauge?variant=5" >}}
Threshold values written around the arc.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.temperature,
  x: (s) => s.time,
  showThresholdLabels: true,
  sparkline: false,
  thresholds: heatThresholds,
  format: _fmtCelsius,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Neutral point" subtitle="The bar grows from 0 in either direction." route="/chart/gauge?variant=6" >}}
The bar grows from 0 in either direction.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.balance,
  x: (s) => s.time,
  min: -50,
  max: 50,
  neutral: 0,
  showThresholdMarkers: false,
  showThresholdLabels: true,
  color: const BuiGaugeColor.scheme(BuiChartScheme.redYellowGreen),
  decimals: 1,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Many gauges" subtitle="Every field of a frame, laid out in a grid." route="/chart/gauge?variant=7" >}}
Every field of a frame, laid out in a grid.

```dart
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  thresholds: loadThresholds,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Colour scheme" subtitle="Blue–yellow–red scheme as a gradient on rings." route="/chart/gauge?variant=8" >}}
Blue–yellow–red scheme as a gradient on rings.

```dart
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  fields: const ['node-2', 'node-3'],
  shape: BuiGaugeShape.circle,
  color: const BuiGaugeColor.scheme(BuiChartScheme.blueYellowRed),
  effects: const BuiGaugeEffects(gradient: true),
  barShape: BuiGaugeBarShape.rounded,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Manual sizing" subtitle="A row of gauges at least 140 px wide." route="/chart/gauge?variant=9" >}}
A row of gauges at least 140 px wide.

```dart
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  orientation: BuiBarOrientation.vertical,
  sizing: const BuiGaugeSizing.manual(minWidth: 140, minHeight: 75, maxHeight: 300),
  textMode: BuiGaugeTextMode.valueAndName,
  sparkline: false,
  reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
  thresholds: loadThresholds,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Palette colours" subtitle="One palette colour per gauge, with gradient and glow." route="/chart/gauge?variant=10" >}}
One palette colour per gauge, with gradient and glow.

```dart
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  fields: const ['node-1', 'node-4'],
  color: const BuiGaugeColor.palette(),
  effects: const BuiGaugeEffects(gradient: true, barGlow: true),
  showThresholdMarkers: false,
  barWidthFactor: 0.3,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="No text" subtitle="text_mode None, no markers, no sparkline." route="/chart/gauge?variant=11" >}}
text_mode None, no markers, no sparkline.

```dart
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  textMode: BuiGaugeTextMode.none,
  sparkline: false,
  showThresholdMarkers: false,
  endpointMarker: BuiGaugeEndpointMarker.none,
  color: const BuiGaugeColor.fixed(Color(0xFF8839EF)),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Live data" subtitle="A signal as data: the gauge redraws when it changes." route="/chart/gauge?variant=12" >}}
A signal as data: the gauge redraws when it changes.

```dart
BuiGauge<Sample>(
  data: BuiDataset.listenable(samplesNotifier),
  value: (s) => s.cpu,
  x: (s) => s.time,
  barShape: BuiGaugeBarShape.rounded,
  effects: const BuiGaugeEffects(gradient: true),
  thresholds: loadThresholds,
  format: _fmtPct0,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiGauge`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying rows or time-series columns rendered as dials. |
| `name` | `String Function(T row)?` | `null` | Accessor returning the dial title for each row. |
| `value` | `double Function(T row)?` | `null` | Accessor returning the numeric value for each row. |
| `x` | `double Function(T row)?` | `null` | Optional X-axis accessor used to order sparkline history samples. |
| `xField` | `String?` | `null` | Optional column name used as the X axis when reading a `BuiDataFrame`. |
| `reduce` | `BuiGaugeReduce` | `BuiGaugeReduce.last` | Reduction applied to series columns (`last`, `mean`, `max`, `min`, etc.). |
| `fields` | `List<String>?` | `null` | Optional list of frame column names to render as separate dials. |
| `shape` | `BuiGaugeShape` | `BuiGaugeShape.gauge` | Overall arc geometry (`gauge` 220° dial vs `ring` 360° loop). |
| `barShape` | `BuiGaugeBarShape` | `BuiGaugeBarShape.flat` | Arc cap and sweep profile (`flat` or `rounded`). |
| `barWidthFactor` | `double` | `0.5` | Relative ring thickness factor in `(0, 1]`. |
| `segmentCount` | `int` | `1` | Number of discrete arc segments (`1` for continuous arc). |
| `segmentSpacing` | `double` | `0.3` | Angular gap ratio between segments when [segmentCount] is greater than `1`. |
| `effects` | `BuiGaugeEffects` | `const BuiGaugeEffects()` | Optional glow, gradient, and track visual effects for the dial arc. |
| `endpointMarker` | `BuiGaugeEndpointMarker` | `BuiGaugeEndpointMarker.point` | Marker style drawn at the active value tip of the arc. |
| `showThresholdMarkers` | `bool` | `true` | Draws the thin outer threshold rim bands around the dial when `true`. |
| `showThresholdLabels` | `bool` | `false` | Draws numeric threshold tick labels along the outer rim when `true`. |
| `neutral` | `double?` | `null` | Optional center/zero anchor from which positive and negative arcs grow. |
| `sizing` | `BuiGaugeSizing` | `const BuiGaugeSizing.auto()` | Controls dial grid cell sizing and padding constraints. |
| `sparkline` | `bool` | `true` | Draws an inline sparkline underneath the value when history points exist. |
| `textMode` | `BuiGaugeTextMode` | `BuiGaugeTextMode.auto` | Controls which text elements (title, value, or both) are shown inside the dial. |
| `orientation` | `BuiBarOrientation` | `BuiBarOrientation.auto` | Multi-dial grid flow orientation (`auto`, `horizontal`, or `vertical`). |
| `titleSize` | `double?` | `null` | Explicit font size in logical pixels for dial titles (`null` auto-fits). |
| `valueSize` | `double?` | `null` | Explicit font size in logical pixels for dial values (`null` auto-fits). |
| `min` | `double` | `0.0` | Lower bound of the dial range. |
| `max` | `double` | `100.0` | Upper bound of the dial range. |
| `thresholds` | `BuiThresholds?` | `null` | Stepped threshold bands used for arc color, outer rim markers, and labels. |
| `color` | `BuiGaugeColor` | `const BuiGaugeColor.thresholds()` | Coloring mode (`thresholds`, `scheme`, `palette`, or `fixed`). |
| `mappings` | `BuiValueMappings?` | `null` | Value-to-text/color mappings overriding raw numeric readouts. |
| `format` | `String Function(double value)?` | `null` | Custom formatter applied to displayed values and tooltip entries. |
| `decimals` | `int?` | `null` | Fixed decimal precision used by the default formatter. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Hover tooltip configuration. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller. |
| `semanticLabel` | `String` | `'Gauge'` | Screen-reader label announced for the gauge widget. |

## Design Guidance

### When to Use

- A metric has physical or rated `[min, max]` limits: temperature, pressure, battery, or CPU.
- Viewers need to see how much headroom remains before the next threshold band.
- Values swing positive and negative around a reference point (`neutral: 0`).
- A dashboard highlights a small group of key resource dials.

### When to Avoid

- The maximum is arbitrary — an invented 0..1000 dial wastes ink.
- Detailed historical variation matters more than current position — use Time Series.
- You need to rank twenty or more items accurately — use Bar Gauge.

## Reading & Practical Tips

- Read the fitted center value first, then note the filled arc colour and angle.
- Compare the filled tip against the thin outer threshold ring to see distance to warning/critical limits.
- When `neutral` is set, observe whether the arc sweeps left (below neutral) or right (above neutral).
- Enable `showThresholdLabels: true` when operators need exact numeric limits printed around the rim.
- Keep `segmentCount` at or below ~24 so individual segments stay crisp on compact tiles.
- Use `BuiGaugeEffects.all()` sparingly on dark hero displays rather than dense grids.

## Related Charts

- [Stat](../../core/stat/): When you only need the big number and sparkline without dial geometry.
- [Bar Gauge](../../core/bar-gauge/): When comparing many items on aligned linear bars.
- [Bullet](../../category/bullet/): When you need a compact strip with a target marker and qualitative bands.

