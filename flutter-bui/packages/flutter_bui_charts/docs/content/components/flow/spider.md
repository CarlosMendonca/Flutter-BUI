---
title: "Spider"
weight: 57
description: "Several measures on spokes around a centre, joined into one polygon per thing you are comparing."
---

**Derived Chart · #57** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiSpider` · **10 runnable examples**

Several measures on spokes around a centre, joined into one polygon per thing you are comparing.

{{< flutter-stage id="chart-stage" route="/chart/spider?variant=0" height="460px" title="Spider" subtitle="Three players" >}}

## Overview

Video game character sheets, football scouting reports and wine tasting cards all do the same thing: take a few measures that have nothing to do with each other, put them on a common 0-to-100 scale and ask you to believe that the resulting shape is a personality. It is a fair trick. A tall, pointy polygon on the right-hand side says *fast and bad at defending* faster than a table of six numbers does.

The spider chart (also called a [radar chart](https://en.wikipedia.org/wiki/Radar_chart), a web chart, or in some circles a star plot) arranges one spoke per measure at equal angles around a centre. Each item gets a point on every spoke, at a distance from the centre that says how high it scores, and the points are joined into a closed polygon. Two polygons laid over each other let you compare two profiles at a glance. People have been drawing versions of this since the nineteenth century, usually under a more dignified name.

It also has the worst reputation in the field, deserved about half the time. The chart is excellent at one job, comparing the *shape* of a handful of profiles, and miserable at nearly everything else. This page is about knowing which half you are in.

All spokes share one scale from 0 to max. Values above it reach past the rim.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Three players" subtitle="Six skills per player on a 0–100 web; hover a spoke to compare." route="/chart/spider?variant=0" open="true" >}}
Six skills per player on a 0–100 web; hover a spoke to compare.

```dart
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: const ['Pace', 'Shooting', 'Passing', 'Dribbling', 'Defending', 'Physical'],
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Circular grid" subtitle="One player on a circular grid." route="/chart/spider?variant=1" >}}
One player on a circular grid.

```dart
BuiSpider<Player>(
  data: BuiDataset.list([players.first]),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  grid: BuiSpiderGrid.circle,
  fillOpacity: 0.35,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Legend on the right" subtitle="Click a legend entry to hide or isolate a player." route="/chart/spider?variant=2" >}}
Click a legend entry to hide or isolate a player.

```dart
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  levels: 4,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Phone review" subtitle="Four phones rated 0–10 on five qualities." route="/chart/spider?variant=3" >}}
Four phones rated 0–10 on five qualities.

```dart
BuiSpider<Rated>(
  data: BuiDataset.list(phones),
  axes: const ['Camera', 'Battery', 'Display', 'Speed', 'Value'],
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  max: 10.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Ten rings" subtitle="A fine grid with bold outlines and light fill." route="/chart/spider?variant=4" >}}
A fine grid with bold outlines and light fill.

```dart
BuiSpider<Rated>(
  data: BuiDataset.list(phones),
  axes: phoneAxes,
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  max: 10.0,
  levels: 10,
  lineWidth: 4.0,
  fillOpacity: 0.08,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="City life" subtitle="Three cities on a circular grid with the legend on the right." route="/chart/spider?variant=5" >}}
Three cities on a circular grid with the legend on the right.

```dart
BuiSpider<Rated>(
  data: BuiDataset.list(cities),
  axes: const ['Safety', 'Transit', 'Cost', 'Weather', 'Culture'],
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  max: 10.0,
  grid: BuiSpiderGrid.circle,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Automatic maximum" subtitle="The rim follows the largest value, with three rings." route="/chart/spider?variant=6" >}}
The rim follows the largest value, with three rings.

```dart
BuiSpider<Rated>(
  data: BuiDataset.list(cities),
  axes: cityAxes,
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  levels: 3,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No tooltip" subtitle="Hovering a spoke shows nothing." route="/chart/spider?variant=7" >}}
Hovering a spoke shows nothing.

```dart
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Sparse grid" subtitle="Two rings, hairline outlines and no legend." route="/chart/spider?variant=8" >}}
Two rings, hairline outlines and no legend.

```dart
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  levels: 2,
  lineWidth: 1.0,
  fillOpacity: 0.05,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Circles with legend" subtitle="Eight circular rings and a right-hand legend." route="/chart/spider?variant=9" >}}
Eight circular rings and a right-hand legend.

```dart
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  grid: BuiSpiderGrid.circle,
  levels: 8,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiSpider`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `axes` | `List<String>` | *required* | Configures axes. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row, int axisIndex)` | *required* | Callback or accessor for value. |
| `max` | `double?` | `null` | Upper bound override for the value domain. |
| `levels` | `int` | `5` | Configures levels. |
| `grid` | `BuiSpiderGrid` | `BuiSpiderGrid.polygon` | Configures grid. |
| `fillOpacity` | `double` | `0.2` | Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`). |
| `lineWidth` | `double` | `2.0` | Stroke width in logical pixels for series lines and outlines. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Spider chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You are comparing **a few items across 3 to 10 measures** that share a scale, such as scores out of 100, skill ratings or percentile ranks.
- The *shape* of a profile is the answer: a balanced all-rounder versus a specialist with one high spike.
- You want a compact picture of one or two things, a player against the league average, a product against its competitor, that a non-technical reader will take in without a lecture.
- The measures are conceptually on the same level and have no natural order, so the arbitrary order of the spokes does not mislead.

### When to Avoid

- You have more than about five items. Overlapping polygons blur into a coloured cobweb. Use [parallel coordinates](../../flow/parallel-coordinates/) or a grouped bar chart.
- The measures are on different units and you have not put them on one scale first. The chart has only one scale.
- The axes have a natural order, like months or hours. Then you want a line chart, or a [Nightingale rose](../../flow/nightingale-rose/) if the order is cyclic.
- You need to read exact values. Distances from a centre are easy to see and hard to measure. A bar chart is the honest choice.

## Reading & Practical Tips

- Find the centre and the rim: the centre is the minimum (zero), the rim is the chart's `max`. Ignore the grid at first and just look at the shapes.
- Compare polygons by where they stick out. A spike on one spoke is a strength, a dent is a weakness, and a near-circle is an all-rounder.
- Do not read the area. It changes if you change the axis order. Look at individual spokes instead.
- Hover a spoke to see each item's value on that axis. Click a legend entry to hide a shape or isolate one.
- **One scale for all spokes.** There is only a single `max`. Convert measures to a common scale (percentiles, 0-100 scores) before charting, or the biggest unit takes over.
- **Order changes the picture.** The same data with the axes shuffled gives a different polygon and a different area. Put related measures next to each other and keep the order the same between charts.
- **Default max follows the data.** If you leave `max` unset, two charts with different data will have different outer rings. Set it explicitly when you compare.
- **More than five shapes is a cobweb.** Hide some from the legend, or switch to a different chart.
- **Values past the max are clipped at the rim.** A score of 130 on a 100 scale looks the same as 100.

## Related Charts

- [Parallel Coordinates](../../flow/parallel-coordinates/): When you have many items, or measures with different ranges, and want each on its own axis.
- [Nightingale Rose](../../flow/nightingale-rose/): When the spokes are a cycle like months and you want wedges that stack by cause.
- [Bullet](../../category/bullet/): When you only need one measure against its target and range.

