---
title: "State Timeline"
weight: 5
description: "One lane per thing, with coloured blocks showing which state it was in and for how long."
---

**Base Chart · #5** · Family: [Core Charts](../) · Widget: `BuiStateTimeline` · **14 runnable examples**

One lane per thing, with coloured blocks showing which state it was in and for how long.

{{< flutter-stage id="chart-stage" route="/chart/state-timeline?variant=0" height="460px" title="State Timeline" subtitle="Service status" >}}

## Overview

Some data is not a number: a service is healthy, degraded, or down; a machine is idle, running, or faulted; a feature flag is on or off. A state timeline drops the numeric Y axis and plots one lane per component with coloured duration blocks running left to right across time.

Blocks are constructed from timestamped samples, merging neighbouring samples that resolve to the same state into a single continuous bar, with configurable missing-value gaps (`spanNulls`), silence timeouts (`insertNulls`), pagination (`perPage`), and interactive zoom.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (14)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Service status" subtitle="Text states coloured and renamed by value mappings." route="/chart/state-timeline?variant=0" open="true" >}}
Text states coloured and renamed by value mappings.

```dart
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'api', value: (c) => c.api),
    BuiStateRowSpec.fromRaw(name: 'web', value: (c) => c.web),
    BuiStateRowSpec.fromRaw(name: 'db', value: (c) => c.db),
    BuiStateRowSpec.fromRaw(name: 'queue', value: (c) => c.queue),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Threshold states" subtitle="Numbers grouped into threshold steps; equal steps merge into one block." route="/chart/state-timeline?variant=1" >}}
Numbers grouped into threshold steps; equal steps merge into one block.

```dart
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  color: const BuiGaugeColor.thresholds(),
  thresholds: limits,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'CPU %', value: (r) => r.cpu),
    BuiStateRowSpec.fromRaw(name: 'Memory %', value: (r) => r.memory),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Colour by value" subtitle="The default green–yellow–red scheme over 0–100." route="/chart/state-timeline?variant=2" >}}
The default green–yellow–red scheme over 0–100.

```dart
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  min: 0,
  max: 100,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'CPU %', value: (r) => r.cpu),
    BuiStateRowSpec.fromRaw(name: 'Memory %', value: (r) => r.memory),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Booleans" subtitle="true / false mapped to Online / Offline, centred labels." route="/chart/state-timeline?variant=3" >}}
true / false mapped to Online / Offline, centred labels.

```dart
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  mappings: onlineMappings,
  alignValue: BuiStateValueAlign.center,
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'node-7', value: (r) => r.online)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Thin rows, no labels" subtitle="Row height 0.5, an outline and a lighter fill." route="/chart/state-timeline?variant=4" >}}
Row height 0.5, an outline and a lighter fill.

```dart
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  showValue: BuiVisibilityMode.never,
  rowHeight: 0.5,
  lineWidth: 1.0,
  fillOpacity: 0.35,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Right-aligned values" subtitle="Labels sit at the end of each state." route="/chart/state-timeline?variant=5" >}}
Labels sit at the end of each state.

```dart
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  alignValue: BuiStateValueAlign.right,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, dbRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Missing values" subtitle="Gaps at missing values, or bridged across them." route="/chart/state-timeline?variant=6" >}}
Gaps at missing values, or bridged across them.

```dart
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  color: const BuiGaugeColor.thresholds(),
  thresholds: limits,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'gaps', value: (r) => r.disk),
    BuiStateRowSpec.fromRaw(
      name: 'spanned',
      value: (r) => r.disk,
      spanNulls: const BuiTimelineNullSpan.always(),
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Every sample" subtitle="merge_values off: one block per sample." route="/chart/state-timeline?variant=7" >}}
merge_values off: one block per sample.

```dart
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  mergeValues: false,
  min: 0,
  max: 100,
  showValue: BuiVisibilityMode.never,
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'CPU %', value: (r) => r.cpu)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Pages" subtitle="Two lanes per page with page buttons." route="/chart/state-timeline?variant=8" >}}
Two lanes per page with page buttons.

```dart
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  perPage: 2,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow, queueRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="From a frame" subtitle="Every field is a lane; numbers coloured from the palette." route="/chart/state-timeline?variant=9" >}}
Every field is a lane; numbers coloured from the palette.

```dart
BuiStateTimeline<List<double>>(
  data: BuiDataset.frame(fleet),
  color: const BuiGaugeColor.palette(),
  xAxis: BuiAxisConfig.time(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Multi tooltip" subtitle="Every lane at the hovered time, legend on the right." route="/chart/state-timeline?variant=10" >}}
Every lane at the hovered time, legend on the right.

```dart
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  tooltip: const BuiTooltipConfig.multi(sort: BuiSortOrder.ascending),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Drag to zoom" subtitle="Drag across the time axis; on_select reports the range." route="/chart/state-timeline?variant=11" >}}
Drag across the time axis; on_select reports the range.

```dart
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  onSelect: (range) => debugPrint('Zoomed: ${range.x}'),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, dbRow],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Fixed colour" subtitle="One colour, solid fill, lane names hidden." route="/chart/state-timeline?variant=12" >}}
One colour, solid fill, lane names hidden.

```dart
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  color: const BuiGaugeColor.fixed(Color(0xFF8839EF)),
  fillOpacity: 1.0,
  yAxis: const BuiAxisConfig(placement: BuiAxisPlacement.hidden),
  legend: const BuiLegendConfig.hidden(),
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'memory', value: (r) => r.memory)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Live data" subtitle="A signal as data: the lanes redraw when it changes." route="/chart/state-timeline?variant=13" >}}
A signal as data: the lanes redraw when it changes.

```dart
BuiStateTimeline<Check>(
  data: BuiDataset.listenable(checksNotifier),
  x: (c) => c.time,
  mappings: states,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiStateTimeline`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying timestamped rows or columnar frames. |
| `x` | `double Function(T row)?` | `null` | Accessor returning the epoch-ms or numeric X coordinate for each row. |
| `xField` | `String?` | `null` | Optional column name used as the X axis when reading a `BuiDataFrame`. |
| `rows` | `List<BuiStateRowSpec<T>>` | `const <Never>[]` | Explicit lane specifications mapping each row to a named state channel. |
| `mergeValues` | `bool` | `true` | Merges adjacent equal state samples into continuous duration bars when `true`. |
| `showValue` | `BuiVisibilityMode` | `BuiVisibilityMode.auto` | Controls whether state labels are drawn inside bars (`auto`, `always`, `never`). |
| `alignValue` | `BuiStateValueAlign` | `BuiStateValueAlign.left` | Horizontal alignment of in-bar state labels (`left`, `center`, or `right`). |
| `rowHeight` | `double` | `0.9` | Fraction of each lane's vertical slot occupied by its bar (`0.0 .. 1.0`). |
| `perPage` | `int` | `20` | Maximum number of lanes shown per page before pagination controls appear. |
| `mappings` | `BuiValueMappings?` | `null` | Value-to-label/color mappings for discrete or categorical states. |
| `color` | `BuiGaugeColor?` | `null` | Color strategy used when a state is not matched by [mappings]. |
| `thresholds` | `BuiThresholds?` | `null` | Optional numeric thresholds mapping continuous state values to colors. |
| `min` | `double?` | `null` | Optional explicit lower bound for continuous state color mapping. |
| `max` | `double?` | `null` | Optional explicit upper bound for continuous state color mapping. |
| `fillOpacity` | `double` | `0.7` | Opacity (`0.0 .. 1.0`) of filled state segments. |
| `lineWidth` | `double` | `0.0` | Stroke width in logical pixels drawn along segment borders (`0.0` disables). |
| `spanNulls` | `BuiTimelineNullSpan` | `const BuiTimelineNullSpan.never()` | Policy for bridging missing (`null` / `NaN`) gaps across consecutive states. |
| `insertNulls` | `double` | `double.infinity` | Maximum X-gap threshold above which a blank disconnect is inserted. |
| `hideFrom` | `BuiHideFrom` | `BuiHideFrom.none` | Hides lanes from tooltip, legend, or canvas surfaces. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal time or numeric X-axis configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical lane Y-axis configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Hover tooltip configuration. |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user drags a time range selection. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller. |
| `semanticLabel` | `String` | `'State timeline'` | Screen-reader label announced for the state timeline. |

## Design Guidance

### When to Use

- The data is categorical over time: up/down, running/idle, 200/404/500, on/off.
- You have a number that represents a discrete threshold band, such as CPU in normal, high, and critical levels.
- You want to compare many lanes at once and spot correlated state transitions.
- How long each state lasted matters, not just how often it occurred.

### When to Avoid

- Each sample is a separate scheduled result where every check matters — use Status History instead.
- You care about the continuous shape of a numeric signal — use Trend or Time Series.
- There are more than about eight distinct states, making colours hard to distinguish.
- You need exact tabular durations rather than visual timeline proportions.

## Reading & Practical Tips

- Scan each lane for its dominant colour — that is the normal operating state, and everything else is an exception.
- Look for vertical alignment across lanes: blocks changing at the same timestamp usually share a root cause.
- Note thin repeating slivers, which reveal flapping services.
- Hover for exact state, start timestamp, and duration, or drag across lanes to zoom in time.
- Share one `BuiValueMappings` instance across lanes so the legend lists each state once.
- Missing samples leave a gap by default; set `spanNulls` if null means no change, or `insertNulls` if silence implies a timeout.
- Turn `mergeValues: false` when every sample represents a discrete event.
- Enable in-block value labels (`showValue`) so readers do not rely on colour alone.

## Related Charts

- [Status History](../../core/status-history/): When each sample is a result and neighbours should stay as separate cells.
- [Gantt](../../flow/gantt/): When blocks are planned tasks with start and end dates rather than observed states.
- [Heatmap](../../core/heatmap/): When you have counts or distributions instead of discrete states.
- [Trend](../../core/trend/): When the numeric curve matters more than threshold bands.

