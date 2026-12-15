---
title: "Gantt"
weight: 45
description: "One horizontal bar per task, positioned by start and end on a shared time axis."
---

**Derived Chart · #45** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiGantt` · **10 runnable examples**

One horizontal bar per task, positioned by start and end on a shared time axis.

{{< flutter-stage id="chart-stage" route="/chart/gantt?variant=0" height="460px" title="Gantt" subtitle="Project plan" >}}

## Overview

Popularized by Henry Gantt (and independently developed earlier by Karol Adamiecki), the Gantt chart lays project tasks, sprints, construction trades, or migration phases onto a shared horizontal timeline so overlaps, handoffs, and slack are immediately visible.

Places one lane per task in input order, draws half-open `[start, end)` interval bars coloured by `group` (workstream/team) or task `name`, and pairs them with a calendar time axis, interactive legend, and drag-to-zoom.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Project plan" subtitle="One row per task, coloured by team." route="/chart/gantt?variant=0" open="true" >}}
One row per task, coloured by team.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Task names" subtitle="Bars labelled by task, thinner rows, no legend." route="/chart/gantt?variant=1" >}}
Bars labelled by task, thinner rows, no legend.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  rowHeight: 0.5,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Sprint" subtitle="Short tasks without labels." route="/chart/gantt?variant=2" >}}
Short tasks without labels.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(sprintTasks),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  showValue: BuiVisibilityMode.never,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Construction" subtitle="Nine trades overlapping across ten weeks." route="/chart/gantt?variant=3" >}}
Nine trades overlapping across ten weeks.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(building),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Conference" subtitle="Always-visible labels on tasks grouped by workstream." route="/chart/gantt?variant=4" >}}
Always-visible labels on tasks grouped by workstream.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(conference),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  showValue: BuiVisibilityMode.always,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Legend on the right" subtitle="The team legend moved beside the chart." route="/chart/gantt?variant=5" >}}
The team legend moved beside the chart.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="Hovering a bar shows nothing." route="/chart/gantt?variant=6" >}}
Hovering a bar shows nothing.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Thick bars" subtitle="Bars fill almost the whole row." route="/chart/gantt?variant=7" >}}
Bars fill almost the whole row.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(building),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  rowHeight: 0.95,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Slim bars" subtitle="Bars take under a third of each row." route="/chart/gantt?variant=8" >}}
Bars take under a third of each row.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  rowHeight: 0.3,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Data migration" subtitle="A single sequence of steps with no groups or legend." route="/chart/gantt?variant=9" >}}
A single sequence of steps with no groups or legend.

```dart
BuiGantt<Task>(
  data: BuiDataset.list(migration),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiGantt`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `start` | `double Function(T row)` | *required* | Callback or accessor for start. |
| `end` | `double Function(T row)` | *required* | Callback or accessor for end. |
| `group` | `String Function(T row)?` | `null` | Callback or accessor for group. |
| `rowHeight` | `double` | `0.7` | Configures row height. |
| `showValue` | `BuiVisibilityMode` | `BuiVisibilityMode.auto` | Configures show value. |
| `xAxis` | `BuiAxisConfig?` | `null` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user finishes a marquee box/range drag selection. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Gantt chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Communicating what runs when across a release plan, sprint, conference, or maintenance window.
- Exposing resource contention where multiple tasks overlap on the same dates.
- Grouping tasks visually by team, phase, or workstream via colour.

### When to Avoid

- Hundreds of fine-grained tasks would compress rows to single pixels — summarize into milestones first.
- Complex directed dependency graphs are the main story — use Node Graph or Sankey.
- Each lane transitions repeatedly among states over time — use State Timeline.

## Reading & Practical Tips

- Read left and right bar edges against the bottom calendar axis for start, end, and duration.
- Scan vertically at any date to see all concurrent work in progress.
- Spot gaps (schedule slack) and stacked overlaps (team contention).
- Ensure `start` and `end` use the same units as `xAxis` (epoch milliseconds by default).
- Order rows chronologically by `start` to produce the classic cascading waterfall schedule.
- Adjust `rowHeight` (`0.3` slim bars to `0.95` dense bars) to match schedule density.

## Related Charts

- [State Timeline](../../core/state-timeline/): When each lane changes state many times rather than holding one task interval.
- [Traces](../../core/traces/): When intervals represent nested spans of a distributed request.
- [Sankey](../../flow/sankey/): When visualizing flow magnitudes between stages rather than calendar dates.

