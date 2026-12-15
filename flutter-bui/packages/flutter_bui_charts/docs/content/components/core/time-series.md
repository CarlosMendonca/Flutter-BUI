---
title: "Time Series"
weight: 8
description: "Trend with a clock: lines, areas and bars over time, with annotations, timezones and yesterday drawn underneath."
---

**Derived Chart · #8** · Family: [Core Charts](../) · Widget: `BuiTimeSeries` · **14 runnable examples**

Trend with a clock: lines, areas and bars over time, with annotations, timezones and yesterday drawn underneath.

{{< flutter-stage id="chart-stage" route="/chart/time-series?variant=0" height="460px" title="Time Series" subtitle="Basic" >}}

## Overview

Time Series pairs the full Trend rendering engine with an epoch-millisecond calendar axis: round 37-step clock ticks aligned to local timezones, stacked multi-timezone axis rows, deploy/incident point and region annotations, slow-request exemplar diamonds, vertical time orientation, and shifted timeCompare ghost lines.

Epoch-ms X scale with 1..N UTC-offset label rows, single or dual Y axes, lines/areas/bars, bottom triangle/bar annotations, diamond exemplars, dashed timeCompare twin series, marquee X-zoom, and list/table legend.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (14)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Basic" subtitle="Two series on a UTC time axis." route="/chart/time-series?variant=0" open="true" >}}
Two series on a UTC time axis.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  series: [
    BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu),
    BuiTrendSeriesSpec(name: 'Memory %', y: (m) => m.memory),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Annotations" subtitle="Deploy markers and an incident region; hover the markers at the bottom." route="/chart/time-series?variant=1" >}}
Deploy markers and an incident region; hover the markers at the bottom.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  annotations: [
    BuiTrendAnnotation.at(t0 + 20 * minute, 'Deploy v1.4.2', text: 'Rolled out to 100% of pods'),
    BuiTrendAnnotation.region(t0 + 55 * minute, t0 + 75 * minute, 'Incident #218', text: 'Elevated latency on checkout', color: Color(0xFFD20F39)),
    BuiTrendAnnotation.at(t0 + 95 * minute, 'Deploy v1.4.3'),
  ],
  series: [BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Exemplars" subtitle="Individual slow requests as diamonds over the percentiles." route="/chart/time-series?variant=2" >}}
Individual slow requests as diamonds over the percentiles.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  exemplars: slowExemplars,
  series: [
    BuiTrendSeriesSpec(name: 'p50 ms', y: (m) => m.p50),
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Drag to zoom" subtitle="Drag across the time axis; double-click to zoom out." route="/chart/time-series?variant=3" >}}
Drag across the time axis; double-click to zoom out.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics240),
  x: (m) => m.time,
  onSelect: (range) => debugPrint('Zoomed: ${range.x}'),
  series: [BuiTrendSeriesSpec(name: 'requests/min', y: (m) => m.requests)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Time compare" subtitle="Each series again, shifted by one day, dashed." route="/chart/time-series?variant=4" >}}
Each series again, shifted by one day, dashed.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(hourlyMetrics),
  x: (m) => m.time,
  timeCompare: 24 * BuiChartTime.hour,
  series: [BuiTrendSeriesSpec(name: 'requests/min', y: (m) => m.requests)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Several timezones" subtitle="One time axis per timezone: UTC, UTC+5:30 and UTC−5." route="/chart/time-series?variant=5" >}}
One time axis per timezone: UTC, UTC+5:30 and UTC−5.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  timezones: [0, 330, -300],
  series: [BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Vertical" subtitle="orientation Vertical: time runs down the chart." route="/chart/time-series?variant=6" >}}
orientation Vertical: time runs down the chart.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  orientation: BuiTrendOrientation.vertical,
  fillOpacity: 0.15,
  series: [
    BuiTrendSeriesSpec(name: 'p50 ms', y: (m) => m.p50),
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Stacked areas" subtitle="Two series stacked with a filled area." route="/chart/time-series?variant=7" >}}
Two series stacked with a filled area.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  stacking: BuiTrendStacking.normalDefault,
  fillOpacity: 0.6,
  lineWidth: 1,
  series: [
    BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu),
    BuiTrendSeriesSpec(name: 'Memory %', y: (m) => m.memory),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Bars" subtitle="draw_style Bars on half-hour buckets." route="/chart/time-series?variant=8" >}}
draw_style Bars on half-hour buckets.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  drawStyle: BuiTrendDrawStyle.bars,
  fillOpacity: 0.8,
  series: [BuiTrendSeriesSpec(name: 'requests/min', y: (m) => m.requests)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Thresholds" subtitle="Dashed threshold lines and shaded threshold areas." route="/chart/time-series?variant=9" >}}
Dashed threshold lines and shaded threshold areas.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  thresholds: cpuLimits,
  thresholdsStyle: BuiTrendThresholdsStyle.dashedAndArea,
  series: [BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Scheme gradient" subtitle="A smooth line shaded on a colour scheme." route="/chart/time-series?variant=10" >}}
A smooth line shaded on a colour scheme.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  gradient: BuiTrendGradientMode.scheme,
  scheme: BuiChartColorRamp.builtin(BuiChartScheme.greenYellowRed),
  fillOpacity: 0.4,
  interpolation: BuiTrendInterpolation.smooth,
  lineWidth: 2,
  series: [BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Two axes" subtitle="Latency on the left, request bars on the right." route="/chart/time-series?variant=11" >}}
Latency on the left, request bars on the right.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  series: [
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99, yAxis: BuiAxisConfig(label: 'ms')),
    BuiTrendSeriesSpec(
      name: 'requests/min',
      y: (m) => m.requests,
      yAxis: BuiAxisConfig(label: 'req', placement: BuiAxisPlacement.right),
      drawStyle: BuiTrendDrawStyle.bars,
      fillOpacity: 0.3,
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Missing values" subtitle="A gap, and the same gap spanned." route="/chart/time-series?variant=12" >}}
A gap, and the same gap spanned.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.list(gappyMetrics),
  x: (m) => m.time,
  series: [
    BuiTrendFieldSpec(name: 'gap', y: (m) => m.cpu),
    BuiTrendFieldSpec(
      name: 'spanned',
      y: (m) => m.cpu + 30,
      spanNulls: BuiTrendNullSpan.always(),
      lineStyle: BuiLineStyle.dashedStyle,
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Live data" subtitle="A signal as data, a multi tooltip and a table legend." route="/chart/time-series?variant=13" >}}
A signal as data, a multi tooltip and a table legend.

```dart
BuiTimeSeries<Metric>(
  data: BuiDataset.listenable(metricsNotifier),
  x: (m) => m.time,
  tooltip: BuiTooltipConfig.multi(),
  legend: BuiLegendConfig.table(calcs: BuiCalcSet.of([BuiCalc.mean, BuiCalc.max])),
  series: [
    BuiTrendSeriesSpec(name: 'p50 ms', y: (m) => m.p50),
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99),
  ],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiTimeSeries`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying timestamped rows or columnar `BuiDataFrame` series. |
| `x` | `double Function(T row)?` | `null` | Accessor returning epoch-millisecond timestamps for each row. |
| `xField` | `String?` | `null` | Optional timestamp column name when reading a `BuiDataFrame`. |
| `series` | `List<BuiTrendSeriesSpec<T>>` | `const <BuiTrendSeriesSpec<Never>>[]` | Explicit series definitions overriding auto-detected frame columns. |
| `xAxis` | `BuiAxisConfig?` | `null` | Optional horizontal time X-axis configuration (defaults to `BuiAxisConfig.time()`). |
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
| `insertNulls` | `double` | `double.infinity` | Maximum time gap in milliseconds above which a visual break is inserted. |
| `barAlignment` | `BuiTrendBarAlignment` | `BuiTrendBarAlignment.center` | Horizontal alignment of bar marks relative to each timestamp. |
| `barWidthFactor` | `double` | `0.6` | Fraction of each time-step slot width occupied by bar marks (`0.0 .. 1.0`). |
| `barMaxWidth` | `double` | `200.0` | Maximum width of an individual bar mark in logical pixels. |
| `stacking` | `BuiTrendStacking` | `const BuiTrendStacking.none()` | Series stacking mode (`none`, `normal`, or `percent`). |
| `transform` | `BuiTrendValueTransform` | `BuiTrendValueTransform.none` | Value pre-transform applied before plotting (`none`, `negativeY`, etc.). |
| `thresholdsStyle` | `BuiTrendThresholdsStyle` | `BuiTrendThresholdsStyle.off` | Visual rendering style for [thresholds] (`off`, `line`, `area`, `series`). |
| `hideFrom` | `BuiHideFrom` | `BuiHideFrom.none` | Hides series from tooltip, legend, or canvas surfaces. |
| `annotations` | `List<BuiTrendAnnotation>` | `const <BuiTrendAnnotation>[]` | Vertical marker lines and shaded event regions overlaid on the plot. |
| `exemplars` | `List<(double, double)>` | `const <(double, double)>[]` | Highlighted `(epochMs, y)` exemplar coordinates drawn as accent markers. |
| `exemplarColor` | `Color?` | `null` | Color override for [exemplars] markers. |
| `orientation` | `BuiTrendOrientation` | `BuiTrendOrientation.auto` | Chart orientation (`auto`, `horizontal`, or `vertical`). |
| `timezones` | `List<int>` | `const <int>[]` | UTC offset list (in minutes) rendered as stacked time-axis label rows. |
| `timeCompare` | `double?` | `null` | Optional millisecond shift drawing a muted comparison baseline underneath. |
| `keyboard` | `bool` | `true` | Enables `ArrowLeft`/`ArrowRight` keyboard stepping across timestamps. |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user drags a zoom/selection time range. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller shared across linked charts. |
| `semanticLabel` | `String` | `'Time series chart'` | Screen-reader label announced for the time-series chart. |

## Design Guidance

### When to Use

- Metrics, latency percentiles, throughput, or sensor readings evolve over wall-clock time.
- You need to correlate spikes against deploy markers and incident windows via annotations.
- You want yesterday or last week overlaid underneath via timeCompare.
- Distributed teams across multiple timezones inspect the same operational chart.
- You want exemplar diamonds linking aggregate percentile curves to individual slow traces.

### When to Avoid

- x is not wall-clock time — use Trend for generic ordered numbers.
- Each time bucket carries open/high/low/close — use Candlestick.
- You need the full latency distribution at every time bucket — use Heatmap.
- Data represents discrete categorical states over time — use State Timeline.

## Reading & Practical Tips

- Check the timezone row(s) and span first so clock labels match your mental timezone.
- Correlate inflections with bottom deploy triangles and shaded incident regions.
- When timeCompare is active, agreement between solid and dashed lines means normal seasonality; divergence signals a real change.
- Drag across the plot to zoom into an incident window; double-click to reset.
- Pass at least 2x the comparison window of history so timeCompare has prior samples to shift forward.
- Keep annotations selective—dozens of markers turn the plot into a barcode.
- Pair averages with p99 or exemplars so short bursts are never smoothed away.

## Related Charts

- [Trend](../../core/trend/): The same chart for any ordered numeric x such as distance or RPM.
- [Heatmap](../../core/heatmap/): When you want a full histogram per time bucket.
- [State Timeline](../../core/state-timeline/): When values are categorical states rather than continuous numbers.
- [Traces](../../core/traces/): To inspect the individual distributed trace behind an exemplar.

