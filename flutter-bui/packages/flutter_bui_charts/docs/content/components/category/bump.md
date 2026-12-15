---
title: "Bump"
weight: 27
description: "Shows how each item's rank changes from one period to the next, ignoring the underlying values."
---

**Derived Chart · #27** · Family: [Category Charts](../) · Widget: `BuiBump` · **10 runnable examples**

Shows how each item's rank changes from one period to the next, ignoring the underlying values.

{{< flutter-stage id="chart-stage" route="/chart/bump?variant=0" height="460px" title="Bump" subtitle="League table" >}}

## Overview

Converts raw period scores into integer ranks (1 at the top) and connects each contender across periods with thick monotone-smoothed curves and period markers.

Every crossing represents an overtake, turning multi-round standings into an effortless visual narrative.

Reversed integer Rank Y axis [0.5 .. n + 0.5], period X axis, 12 px rank dots, Fritsch-Carlson smooth S-curves (or straight segments), and an interactive contender legend.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="League table" subtitle="Each team's rank per season, rank 1 at the top." route="/chart/bump?variant=0" open="true" >}}
Each team's rank per season, rank 1 at the top.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Straight lines" subtitle="Linear segments and the legend below." route="/chart/bump?variant=1" >}}
Linear segments and the legend below.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  smooth: false,
  legend: const BuiLegendConfig.list(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Lowest first" subtitle="Rank 1 is the lowest value, as for lap times." route="/chart/bump?variant=2" >}}
Rank 1 is the lowest value, as for lap times.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  highestFirst: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="No legend" subtitle="The league table without a legend." route="/chart/bump?variant=3" >}}
The league table without a legend.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Legend below" subtitle="The legend placed under the plot." route="/chart/bump?variant=4" >}}
The legend placed under the plot.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.bottom),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No tooltip" subtitle="Rank lines with the hover tooltip off." route="/chart/bump?variant=5" >}}
Rank lines with the hover tooltip off.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Titled axis" subtitle="An x axis titled Season." route="/chart/bump?variant=6" >}}
An x axis titled Season.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  xAxis: const BuiAxisConfig(decimals: 0, label: 'Season'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Eight teams, twelve seasons" subtitle="A busier table where the lines cross often." route="/chart/bump?variant=7" >}}
A busier table where the lines cross often.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(eightTeams),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Three contenders" subtitle="A short run of straight segments for three teams." route="/chart/bump?variant=8" >}}
A short run of straight segments for three teams.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(threeContenders),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  smooth: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Race results" subtitle="Six drivers over twelve races with the lowest value ranked first." route="/chart/bump?variant=9" >}}
Six drivers over twelve races with the lowest value ranked first.

```dart
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(raceLapTimes),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  highestFirst: false,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.bottom),
  xAxis: const BuiAxisConfig(decimals: 0, label: 'Race'),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiBump`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `highestFirst` | `bool` | `true` | Controls whether highest first is enabled. |
| `smooth` | `bool` | `true` | Controls whether smooth is enabled. |
| `xAxis` | `BuiAxisConfig?` | `null` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list( placement: BuiLegendPlacement.right, )` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi(sort: BuiSortOrder.ascending)` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Bump chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Order is the story: league standings, benchmark leaderboards, popularity rankings.
- You have 3 to 12 contenders across 4 or more periods.

### When to Avoid

- Score margins between ranks matter — use Time Series.
- There are only two periods — use Slope.
- Dozens of contenders turn crossings into a dense braid.

## Reading & Practical Tips

- Follow one contender left to right; rank 1 sits at the top of the plot.
- Steep jumps mark multi-place climbs or drops; crossings mark overtakes.
- Hiding an item via the legend clears visual clutter without altering true ranks.
- Set highestFirst: false when lower numbers win (lap times, golf, latency).
- Equal scores break ties deterministically by first appearance in the dataset.

## Related Charts

- [Slope](../../category/slope/): Two-period comparison preserving raw values at both ends.
- [Time Series](../../core/time-series/): When raw magnitudes rather than ordinal positions carry the story.
- [Alluvial](../../flow/alluvial/): When items move between discrete categories across stages.

