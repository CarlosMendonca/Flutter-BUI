---
title: "Status History"
weight: 10
description: "A grid with one cell per sample and one row per thing, coloured by the result of each check."
---

**Derived Chart · #10** · Family: [Core Charts](../) · Widget: `BuiStatusHistory` · **12 runnable examples**

A grid with one cell per sample and one row per thing, coloured by the result of each check.

{{< flutter-stage id="chart-stage" route="/chart/status-history?variant=0" height="460px" title="Status History" subtitle="Service checks" >}}

## Overview

Status History renders scheduled checks, CI runs, or periodic totals as a matrix of discrete cells — one row per service or job and one cell per sample — without ever merging neighbours.

Each sample `(x_i, s_i)` occupies a cell centred on `x_i` sized by `colWidth` and `rowHeight`, coloured via value mappings, thresholds, or continuous schemes, with pagination and drag-to-zoom.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (12)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Service checks" subtitle="Hourly checks, one cell per sample, renamed and coloured by mappings." route="/chart/status-history?variant=0" open="true" >}}
Hourly checks, one cell per sample, renamed and coloured by mappings.

```dart
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow, cacheRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Threshold colours" subtitle="Numbers coloured by the threshold step they reach." route="/chart/status-history?variant=1" >}}
Numbers coloured by the threshold step they reach.

```dart
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  color: const BuiGaugeColor.thresholds(),
  thresholds: loadThresholds,
  xAxis: BuiAxisConfig.time(),
  rows: [cpuRow, memoryRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Colour by value" subtitle="The default green–yellow–red scheme over 0–100." route="/chart/status-history?variant=2" >}}
The default green–yellow–red scheme over 0–100.

```dart
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  min: 0,
  max: 100,
  xAxis: BuiAxisConfig.time(),
  rows: [cpuRow, memoryRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Booleans" subtitle="true / false mapped to Up / Down." route="/chart/status-history?variant=3" >}}
true / false mapped to Up / Down.

```dart
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  mappings: upDownMappings,
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'node-3', value: (h) => h.up)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Narrow cells" subtitle="col_width 0.5 and row_height 0.6, values hidden." route="/chart/status-history?variant=4" >}}
col_width 0.5 and row_height 0.6, values hidden.

```dart
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  colWidth: 0.5,
  rowHeight: 0.6,
  showValue: BuiVisibilityMode.never,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No gaps" subtitle="col_width and row_height 1 with a solid fill." route="/chart/status-history?variant=5" >}}
col_width and row_height 1 with a solid fill.

```dart
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  colWidth: 1.0,
  rowHeight: 1.0,
  fillOpacity: 1.0,
  lineWidth: 0.0,
  showValue: BuiVisibilityMode.never,
  legend: const BuiLegendConfig.hidden(),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="From a frame" subtitle="Every field is a row, coloured on the Blues scheme." route="/chart/status-history?variant=6" >}}
Every field is a row, coloured on the Blues scheme.

```dart
BuiStatusHistory<List<double>>(
  data: BuiDataset.frame(regions),
  color: const BuiGaugeColor.scheme(BuiChartScheme.blues),
  min: 0,
  max: 100,
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Pages" subtitle="Two rows per page with page buttons." route="/chart/status-history?variant=7" >}}
Two rows per page with page buttons.

```dart
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  perPage: 2,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow, cacheRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Multi tooltip" subtitle="Every row at the hovered sample, legend on the right." route="/chart/status-history?variant=8" >}}
Every row at the hovered sample, legend on the right.

```dart
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  tooltip: const BuiTooltipConfig.multi(),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Per-row colours" subtitle="One row on thresholds, one on mappings." route="/chart/status-history?variant=9" >}}
One row on thresholds, one on mappings.

```dart
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(
      name: 'CPU %',
      value: (h) => h.cpu,
      color: const BuiGaugeColor.thresholds(),
      thresholds: loadThresholds,
    ),
    BuiStateRowSpec.fromRaw(
      name: 'up',
      value: (h) => h.up,
      mappings: upDownMappings,
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Weekly grid" subtitle="Numeric x with a custom label format: busy hours per day." route="/chart/status-history?variant=10" >}}
Numeric x with a custom label format: busy hours per day.

```dart
BuiStatusHistory<List<double>>(
  data: BuiDataset.frame(weekFrame),
  color: const BuiGaugeColor.scheme(BuiChartScheme.oranges),
  min: 0,
  max: 90,
  xAxis: BuiAxisConfig(
    format: (day) => ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.round().clamp(0, 6)],
  ),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Drag to zoom" subtitle="Drag across the cells; on_select reports the range." route="/chart/status-history?variant=11" >}}
Drag across the cells; on_select reports the range.

```dart
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  showValue: BuiVisibilityMode.never,
  onSelect: (range) => debugPrint('Zoomed: ${range.x}'),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, dbRow],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiStatusHistory`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)?` | `null` | Accessor extracting the horizontal coordinate from each datum. |
| `xField` | `String?` | `null` | Named column in a `BuiDataFrame` mapped to the X axis. |
| `rows` | `List<BuiStateRowSpec<T>>` | `const <Never>[]` | Primary data items rendered by the chart. |
| `statusRows` | `List<BuiStatusRowSpec<T>>?` | `null` | Configures status rows. |
| `showValue` | `BuiVisibilityMode` | `BuiVisibilityMode.auto` | Configures show value. |
| `rowHeight` | `double` | `0.9` | Configures row height. |
| `colWidth` | `double` | `0.9` | Configures col width. |
| `perPage` | `int` | `20` | Configures per page. |
| `mappings` | `BuiValueMappings?` | `null` | Configures mappings. |
| `color` | `BuiGaugeColor?` | `null` | Configures color. |
| `thresholds` | `BuiThresholds?` | `null` | Stepped absolute or percentage threshold bands for visual reference and coloring. |
| `min` | `double?` | `null` | Lower bound override for the value domain. |
| `max` | `double?` | `null` | Upper bound override for the value domain. |
| `fillOpacity` | `double` | `0.7` | Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`). |
| `lineWidth` | `double` | `1.0` | Stroke width in logical pixels for series lines and outlines. |
| `hideFrom` | `BuiHideFrom` | `BuiHideFrom.none` | Configures hide from. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user finishes a marquee box/range drag selection. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Status history'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Each sample is a discrete check or job outcome (passed, retried, failed).
- You want to scan dozens of rows for an anomalous cell or vertical failure stripe.
- The count of checks matters, so ten consecutive passes should remain ten distinct cells.
- The horizontal axis represents build numbers, test runs, or days of the week.

### When to Avoid

- States persist continuously until changed — use State Timeline to merge equal runs.
- The continuous trajectory of a number matters — use Trend.
- Each row has thousands of samples that would shrink cells below a pixel — use Heatmap.

## Reading & Practical Tips

- Scan across a row for exceptions against its normal baseline colour.
- Scan down a column: a vertical stripe of red cells signals a shared incident across rows.
- Look for periodic rhythms such as every seventh column or every nightly window.
- Hover a cell or enable `BuiTooltipConfig.multi()` to inspect all rows at one sample.
- Adjust `colWidth` and `rowHeight` (`1.0` for a gapless mosaic, `< 1.0` for separated tiles).
- Override `mappings` or `thresholds` per `BuiStateRowSpec` when mixing booleans and numeric loads.
- Pair colour with short mapped text labels on compact grids for colour-vision accessibility.

## Related Charts

- [State Timeline](../../core/state-timeline/): When states last until they change and neighbours should merge into blocks.
- [Heatmap](../../core/heatmap/): When cells hold binned counts on a continuous colour scale.
- [Waffle](../../matrix/waffle/): When you want a proportional grid of units rather than a history.
- [Gantt](../../flow/gantt/): When rows are planned tasks with explicit start and end times.

