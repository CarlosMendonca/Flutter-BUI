---
title: "Control Chart"
weight: 22
description: "A time series with a centre line and control limits that tell you when a point is more than noise."
---

**Derived Chart · #22** · Family: [Quality Charts](../) · Widget: `BuiControlChart` · **10 runnable examples**

A time series with a centre line and control limits that tell you when a point is more than noise.

{{< flutter-stage id="chart-stage" route="/chart/control-chart?variant=0" height="460px" title="Control Chart" subtitle="In control" >}}

## Overview

Walter Shewhart's Individuals control chart distinguishes normal common-cause process wobble from special-cause shifts by plotting sequential measurements against a centre line and ±Lσ limits estimated from consecutive moving ranges.

Plots measurements over X/time with a solid `Centre` line, dashed `UCL` and `LCL` lines (`±3σ` default), optional dotted `±1σ` and `±2σ` Nelson-rule zones, and enlarged red markers on out-of-control points.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="In control" subtitle="Centre line and ±3σ limits from the average moving range." route="/chart/control-chart?variant=0" open="true" >}}
Centre line and ±3σ limits from the average moving range.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Process shift" subtitle="A late shift crosses the upper limit; points out of control are marked. Zones at ±1σ and ±2σ." route="/chart/control-chart?variant=1" >}}
A late shift crosses the upper limit; points out of control are marked. Zones at ±1σ and ±2σ.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  zones: true,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Known centre and σ" subtitle="Limits from a target diameter and a known σ." route="/chart/control-chart?variant=2" >}}
Limits from a target diameter and a known σ.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  center: 25.0,
  sigma: 0.1,
  limit: 3.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Zones, no legend" subtitle="A stable process with ±1σ and ±2σ zones and the legend hidden." route="/chart/control-chart?variant=3" >}}
A stable process with ±1σ and ±2σ zones and the legend hidden.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  zones: true,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="2σ limits" subtitle="A tighter limit flags more points as out of control." route="/chart/control-chart?variant=4" >}}
A tighter limit flags more points as out of control.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  limit: 2.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="240 samples" subtitle="A long run with a late shift and no tooltip." route="/chart/control-chart?variant=5" >}}
A long run with a late shift and no tooltip.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples240),
  x: (s) => s.time,
  value: (s) => s.diameter,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="25 samples" subtitle="A short start-up run in purple." route="/chart/control-chart?variant=6" >}}
A short start-up run in purple.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples25),
  x: (s) => s.time,
  value: (s) => s.diameter,
  color: const Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Downward shift" subtitle="The diameter drops late in the run, with zones and the legend on the right." route="/chart/control-chart?variant=7" >}}
The diameter drops late in the run, with zones and the legend on the right.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  zones: true,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Tight known σ" subtitle="A known σ of 0.05 is tighter than the process, so natural noise breaks the limits." route="/chart/control-chart?variant=8" >}}
A known σ of 0.05 is tighter than the process, so natural noise breaks the limits.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  center: 25.0,
  sigma: 0.05,
  zones: true,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="4σ limits" subtitle="Wider limits around a known centre; only a large shift is flagged." route="/chart/control-chart?variant=9" >}}
Wider limits around a known centre; only a large shift is flagged.

```dart
BuiControlChart<Sample>(
  data: BuiDataset.list(samples120),
  x: (s) => s.time,
  value: (s) => s.diameter,
  center: 25.0,
  sigma: 0.1,
  limit: 4.0,
  color: const Color(0xFF179299),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiControlChart`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `center` | `double?` | `null` | Configures center. |
| `sigma` | `double?` | `null` | Configures sigma. |
| `limit` | `double` | `3.0` | Configures limit. |
| `zones` | `bool` | `false` | Controls whether zones is enabled. |
| `color` | `Color?` | `null` | Configures color. |
| `xAxis` | `BuiAxisConfig?` | `null` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user finishes a marquee box/range drag selection. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Control chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You monitor sequential measurements (part dimensions, batch yields, job durations, latency) and need an objective rule for when to intervene.
- You want to verify whether a process change shifted the mean or reduced variation against historical `center` and `sigma`.
- You want to prevent teams from overreacting to ordinary random noise inside the limits.

### When to Avoid

- Observations have no sequential order — use Histogram.
- Strong seasonal cycles dominate the signal — deseasonalize or chart residuals first.
- You are comparing agreement between two instruments — use Bland-Altman.

## Reading & Practical Tips

- Treat ordinary wiggles inside UCL and LCL as expected common-cause variation.
- Investigate red out-of-control markers strictly outside the dashed limits.
- Watch for sustained runs on one side of the centre line or multiple consecutive points beyond ±2σ zones.
- Lock `center` and `sigma` to a known stable baseline period so a later shift does not inflate its own limits.
- Do not confuse statistical control limits (what the process does) with customer specification limits.
- Avoid feeding pre-smoothed rolling averages, which shrink consecutive differences and tighten limits artificially.

## Related Charts

- [Time Series](../../core/time-series/): When viewing metrics and annotations without statistical control limits.
- [Pareto](../../quality/pareto/): To rank which defect categories caused an out-of-control excursion.
- [Bland-Altman](../../quality/bland-altman/): When testing whether two measurement devices agree.

