---
title: "XY Chart"
weight: 1
description: "Points, lines or bubbles placed by two numbers, with size and colour for a third and fourth."
---

**Base Chart · #1** · Family: [Core Charts](../) · Widget: `BuiXyChart` · **17 runnable examples**

Points, lines or bubbles placed by two numbers, with size and colour for a third and fourth.

{{< flutter-stage id="chart-stage" route="/chart/xy-chart?variant=0" height="460px" title="XY Chart" subtitle="Basic scatter" >}}

## Overview

Most questions that start with *does this go with that?* end up here. Taller people weigh more. Hotter servers fail more. Larger pull requests take longer to review, and the exceptions are the interesting part. An XY chart puts one number on the horizontal axis, another on the vertical axis, and lets your eye do what eyes are annoyingly good at: spotting the cloud, the line through it, and the one dot that is definitely not supposed to be there.

The idea is Descartes' (the [coordinate plane](https://en.wikipedia.org/wiki/Cartesian_coordinate_system) carries his name, Cartesian, for good reason), and the habit of plotting measurements against each other became routine in the nineteenth century, when scientists discovered that a table of 400 numbers produces glazed eyes and a [scatter plot](https://en.wikipedia.org/wiki/Scatter_plot) produces an argument. That is the real job of the chart. It does not summarise. It shows you every row and trusts you to find the pattern.

In bui-charts the XY chart is the plain, unsorted cousin of [Trend](../../core/trend/). Neither axis has to be ordered, rows are drawn in the order you give them, and you can spend two more dimensions on **size** and **colour**. Four variables on one flat plot sounds like a crime. Used with restraint it is a very small, very legal one.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (17)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Basic scatter" subtitle="One series of points with every default." route="/chart/xy-chart?variant=0" open="true" >}}
One series of points with every default.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  series: [
    BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Lines and points" subtitle="Show modes and line styles, set on the chart and overridden per series." route="/chart/xy-chart?variant=1" >}}
Show modes and line styles, set on the chart and overridden per series.

```dart
BuiXyChart<(double, double)>(
  data: BuiDataset.list(curve),
  show: BuiXyShowMode.pointsAndLines,
  pointSize: 4.0,
  lineWidth: 1.5,
  series: [
    BuiXySeriesSpec(name: '√x', x: (p) => p.$1, y: (p) => p.$2),
    BuiXySeriesSpec(name: '√x · 0.5', x: (p) => p.$1, y: (p) => p.$2 * 0.5, lineStyle: BuiLineStyle.dashedStyle),
    BuiXySeriesSpec(name: '√x · 0.25', x: (p) => p.$1, y: (p) => p.$2 * 0.25, show: BuiXyShowMode.lines, lineStyle: BuiLineStyle.dottedStyle),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Bubbles" subtitle="Point size driven by a value, scaled by area." route="/chart/xy-chart?variant=2" >}}
Point size driven by a value, scaled by area.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  sizeRange: (4.0, 32.0),
  fillOpacity: 0.35,
  series: [
    BuiXySeriesSpec(
      name: 'Load',
      x: (r) => r.temperature,
      y: (r) => r.load,
      size: (r) => r.humidity,
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Colour by value" subtitle="A gradient scheme and a threshold scheme." route="/chart/xy-chart?variant=3" >}}
A gradient scheme and a threshold scheme.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  series: [
    BuiXySeriesSpec(
      name: 'Gradient',
      x: (r) => r.temperature,
      y: (r) => r.load,
      color: BuiSeriesColor.byValue((r) => r.memory, BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed)),
    ),
    BuiXySeriesSpec(
      name: 'Thresholds',
      x: (r) => r.temperature,
      y: (r) => r.load + 100.0,
      pointShape: BuiPointShape.square,
      color: BuiSeriesColor.byValue((r) => r.load, BuiChartColorRamp.thresholds(thresholds)),
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Live data" subtitle="A signal as data: the chart redraws when it is written." route="/chart/xy-chart?variant=4" >}}
A signal as data: the chart redraws when it is written.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.listenable(signalNotifier),
  series: [
    BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Auto mapping" subtitle="A frame with no series: first field is x, the rest are y." route="/chart/xy-chart?variant=5" >}}
A frame with no series: first field is x, the rest are y.

```dart
BuiXyChart<List<double>>(
  data: BuiDataset.frame(wavesFrame),
  show: BuiXyShowMode.pointsAndLines,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Frame roles" subtitle="Size and colour fields that drive every auto series." route="/chart/xy-chart?variant=6" >}}
Size and colour fields that drive every auto series.

```dart
final people = BuiDataFrame.fromColumns([
  ('Height cm', [150, 160, 170, 180, 190]),
  ('Weight kg', [50, 58, 70, 82, 95]),
  ('Age', [18, 25, 33, 47, 62]),
]).withSizeField('Age').withColorField('Age', BuiChartColorRamp.builtin(BuiChartScheme.purples));
BuiXyChart<List<double>>(data: BuiDataset.frame(people), sizeRange: (8, 28));
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Manual series over a frame" subtitle="Pick frame fields yourself." route="/chart/xy-chart?variant=7" >}}
Pick frame fields yourself.

```dart
BuiXyChart<List<double>>(
  data: BuiDataset.frame(trafficFrame),
  series: [
    BuiXySeriesSpec(
      name: 'Errors vs requests',
      x: (r) => r[1],
      y: (r) => r[2],
      size: (r) => r[0],
      sizeRange: (6.0, 18.0),
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Log scale" subtitle="Log axis with soft and hard limits." route="/chart/xy-chart?variant=8" >}}
Log axis with soft and hard limits.

```dart
BuiXyChart<(double, double)>(
  data: BuiDataset.list(growth),
  show: BuiXyShowMode.pointsAndLines,
  xAxis: BuiAxisConfig(label: 'Day', softMin: 0, softMax: 45),
  yAxis: BuiAxisConfig(label: 'Requests', scale: BuiScaleKind.log(base: 10), min: 1),
  series: [BuiXySeriesSpec(name: 'Growth', x: (p) => p.$1, y: (p) => p.$2)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Symlog on the right" subtitle="Negative and positive magnitudes on one axis." route="/chart/xy-chart?variant=9" >}}
Negative and positive magnitudes on one axis.

```dart
BuiXyChart<(double, double)>(
  data: BuiDataset.list(cubic),
  yAxis: BuiAxisConfig(
    scale: BuiScaleKind.symlog(base: 10, linearThreshold: 10),
    placement: BuiAxisPlacement.right,
    centeredZero: true,
    colorMode: BuiAxisColorMode.series,
    border: true,
  ),
  legend: BuiLegendConfig.hidden(),
  series: [BuiXySeriesSpec(name: 'x³', x: (p) => p.$1, y: (p) => p.$2, color: BuiSeriesColor.fixed(Color(0xFF8839EF)))],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Table legend" subtitle="Calcs, sorting and right placement. Click to isolate, Ctrl-click to toggle." route="/chart/xy-chart?variant=10" >}}
Calcs, sorting and right placement. Click to isolate, Ctrl-click to toggle.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  legend: BuiLegendConfig.table(
    placement: BuiLegendPlacement.right,
    width: 220,
    calcs: BuiCalcSet.of([BuiCalc.min, BuiCalc.mean, BuiCalc.max]),
    sortBy: BuiLegendSort.calc(BuiCalc.mean),
    sortDesc: true,
  ),
  series: [...],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Tooltip and hiding" subtitle="A reference line kept out of the legend and tooltip." route="/chart/xy-chart?variant=11" >}}
A reference line kept out of the legend and tooltip.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  tooltip: BuiTooltipConfig.single(maxWidth: 180),
  series: [
    BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load),
    BuiXySeriesSpec(
      name: 'Baseline',
      x: (r) => r.temperature,
      y: (_) => 45.0,
      show: BuiXyShowMode.lines,
      hideFrom: BuiHideFrom(tooltip: true, legend: true, viz: false),
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Sparkline" subtitle="Everything but the line turned off." route="/chart/xy-chart?variant=12" >}}
Everything but the line turned off.

```dart
BuiXyChart<(double, double)>(
  data: BuiDataset.list(wave),
  show: BuiXyShowMode.lines,
  xAxis: BuiAxisConfig(placement: BuiAxisPlacement.hidden, grid: false),
  yAxis: BuiAxisConfig(placement: BuiAxisPlacement.hidden, grid: false),
  legend: BuiLegendConfig.hidden(),
  tooltip: BuiTooltipConfig.hidden(),
  series: [BuiXySeriesSpec(x: (p) => p.$1, y: (p) => p.$2)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Formatting" subtitle="Custom tick text, fixed decimals, pinned range." route="/chart/xy-chart?variant=13" >}}
Custom tick text, fixed decimals, pinned range.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  xAxis: BuiAxisConfig(label: 'Temperature', format: (v) => '${v.toStringAsFixed(0)} °C'),
  yAxis: BuiAxisConfig(label: 'Load', decimals: 1, min: 0, max: 100),
  series: [BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="15" title="Series from a loop" subtitle="One series per column, generated in view!." route="/chart/xy-chart?variant=14" >}}
One series per column, generated in view!.

```dart
BuiXyChart<List<double>>(
  data: BuiDataset.list(hostRows),
  show: BuiXyShowMode.lines,
  series: [
    for (var col = 0; col < hosts.length; col++)
      BuiXySeriesSpec(name: hosts[col], x: (r) => r[0], y: (r) => r[col + 1]),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="16" title="Shared defaults" subtitle="Chart-wide styling with per-series overrides." route="/chart/xy-chart?variant=15" >}}
Chart-wide styling with per-series overrides.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  pointShape: BuiPointShape.square,
  pointSize: 6.0,
  pointStrokeWidth: 0.0,
  fillOpacity: 0.8,
  series: [
    BuiXySeriesSpec(name: 'Squares', x: (r) => r.temperature, y: (r) => r.load),
    BuiXySeriesSpec(name: 'Circles', x: (r) => r.temperature, y: (r) => r.memory,
      pointShape: BuiPointShape.circle, pointStrokeWidth: 1.0, fillOpacity: 0.2),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="17" title="Custom gradient" subtitle="An inline gradient from a static colour list." route="/chart/xy-chart?variant=16" >}}
An inline gradient from a static colour list.

```dart
BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  series: [
    BuiXySeriesSpec(
      name: 'Load',
      x: (r) => r.temperature,
      y: (r) => r.load,
      color: BuiSeriesColor.byValue((r) => r.memory, BuiChartColorRamp.gradient(heatColors)),
    ),
  ],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiXyChart`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying rows or columnar `BuiDataFrame` coordinates. |
| `series` | `List<BuiXySeriesSpec<T>>` | `const <Never>[]` | Explicit XY series specifications overriding auto-detected frame columns. |
| `show` | `BuiXyShowMode?` | `null` | Default mark visibility (`points`, `lines`, or `pointsAndLines`). |
| `pointSize` | `double?` | `null` | Default marker diameter in logical pixels when no `size` channel is mapped. |
| `sizeRange` | `(double, double)?` | `null` | Minimum and maximum bubble diameters `(minPx, maxPx)` for size-encoded series. |
| `pointShape` | `BuiPointShape?` | `null` | Default marker glyph shape (`circle`, `square`, `diamond`, etc.). |
| `pointStrokeWidth` | `double?` | `null` | Default outline stroke width in logical pixels around point markers. |
| `fillOpacity` | `double?` | `null` | Default interior fill opacity (`0.0 .. 1.0`) for point and bubble markers. |
| `lineWidth` | `double?` | `null` | Default stroke width in logical pixels for connecting path segments. |
| `lineStyle` | `BuiLineStyle?` | `null` | Default stroke dash pattern (`solid`, `dash`, or `dot`) for paths. |
| `hideFrom` | `BuiHideFrom?` | `null` | Default visibility exclusion flags for tooltip, legend, or canvas surfaces. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal X-axis scale, label, tick, and grid configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical Y-axis scale, label, tick, and grid configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend placement and layout mode (`hidden`, `list`, `table`). |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Hover tooltip configuration (`single`, `multi`, or `hidden`). |
| `equalAspectRatio` | `double?` | `null` | Optional locked data-unit `y/x` aspect ratio (e.g. `1.0` for isometric plots). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller shared across linked charts. |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user completes an XY marquee zoom selection. |
| `paintBackground` | `void Function(Canvas canvas, BuiCartesianPlotLayout layout)?` | `null` | Optional custom painter hook invoked inside the clipped plot behind series marks. |
| `paintOverlay` | `void Function(Canvas canvas, BuiCartesianPlotLayout layout)?` | `null` | Optional custom painter hook invoked inside the clipped plot above series marks. |
| `semanticLabel` | `String` | `'XY Chart'` | Screen-reader label announced for the XY chart. |

## Design Guidance

### When to Use

- Both axes are **measurements**: load against latency, dose against response, price against area.
- You want to see clusters, outliers or correlation before you decide what to say about them.
- A third value (a size) or a fourth (a colour) explains the cloud: the big dots are the big customers, the red ones are failing.
- The order of rows is the story, as in a path, a trajectory or a hysteresis loop. Lines follow your row order exactly.
- You need one chart for many groups: one `<Series>` per group, each with its own colour, sharing the same axes.

### When to Avoid

- x is a category such as team or region. A bar chart gives each category a slot and a label. A scatter plot gives you ugly numbers on an axis that means nothing.
- x is time and the question is how a value moved. [Time Series](../../core/time-series/) has a time axis, sensible ticks and zoom that understands clocks.
- You have tens of thousands of points that sit on top of each other. Lower `fill_opacity` helps up to a point. Past it, bin the data and use a [Heatmap](../../core/heatmap/).
- Size and colour carry different variables on every series. Readers will compare them as if they were the same thing, and then it is your fault.

## Reading & Practical Tips

- Look at the overall shape first: a rising cloud, a flat one, two blobs, a curve. The shape is the finding. Individual points are footnotes.
- Find the outliers and ask whether they are errors or the story. A dot far from the cloud is either a bug in the data or a customer worth calling.
- If points have different sizes, remember that *area* tracks the value. A dot twice as big is twice the value, not four times.
- Hover a point for its x and y, plus its size and colour value when the series has them. Click a legend entry to isolate a series, and Ctrl-click (Cmd-click on macOS) to toggle just one.
- **Lines are drawn in row order.** If your rows are not sorted by x and you ask for lines, you get a scribble. Sort first, or use [Trend](../../core/trend/), which does it for you.
- **Overplotting.** A thousand dots stacked in the same place look like one dot. Lower `fill_opacity` so dense areas read darker.
- **Size range too wide.** With the default 5 to 100 range, one huge value can bury its neighbours. Narrow `size_range` when the biggest bubble covers half the plot.
- **Colour without a scheme choice.** A rainbow for a one-sided value suggests categories that are not there. Use a single-hue gradient for how much, thresholds for ok, warning, critical.
- **Data as a plain `Vec`.** Passed directly, the per-row work is redone on every render of your component. Keep large data in a signal.

## Related Charts

- [Trend](../../core/trend/): When x always goes up and you want lines joined in x order, with stacking and a shared tooltip.
- [Heatmap](../../core/heatmap/): When there are so many points that counting them per cell tells you more than drawing them.
- [Beeswarm](../../distribution/beeswarm/): When one axis is a category and you want every point visible without overlap.
- [Time Series](../../core/time-series/): When x is time.

