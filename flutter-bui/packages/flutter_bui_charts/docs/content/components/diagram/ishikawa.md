---
title: "Ishikawa"
weight: 21
description: "A fishbone diagram: one problem at the head, its possible causes sorted onto bones."
---

**Derived Chart · #21** · Family: [Diagram Charts](../) · Widget: `BuiIshikawa` · **10 runnable examples**

A fishbone diagram: one problem at the head, its possible causes sorted onto bones.

{{< flutter-stage id="chart-stage" route="/chart/ishikawa?variant=0" height="460px" title="Ishikawa" subtitle="Six Ms" >}}

## Overview

Named after Kaoru Ishikawa, who popularised it in the 1960s for factory-floor root-cause analysis. The effect sits in the head box on the right, the central spine runs into it, angled bones represent cause categories, and horizontal ribs list specific candidate causes.

It does not count or weight causes — it organizes hypotheses so teams can see both crowded theories and neglected categories.

Central horizontal spine ending in an arrowhead and head effect box, with the first half of categories angled above the spine and the remainder below, each carrying evenly spaced horizontal cause ribs.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Six Ms" subtitle="Categories alternate above and below the spine; hover a bone to list its causes." route="/chart/ishikawa?variant=0" open="true" >}}
Categories alternate above and below the spine; hover a bone to list its causes.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(factoryCauses),
  effect: 'Oversized bores',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Incident review" subtitle="Code, infra, process and monitoring." route="/chart/ishikawa?variant=1" >}}
Code, infra, process and monitoring.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(outageCauses),
  effect: 'Checkout outage',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Late delivery" subtitle="Three categories." route="/chart/ishikawa?variant=2" >}}
Three categories.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(deliveryCauses),
  effect: 'Late delivery',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Customer churn" subtitle="Categories with one or two causes each." route="/chart/ishikawa?variant=3" >}}
Categories with one or two causes each.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(churnCauses),
  effect: 'Customer churn',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Two categories" subtitle="One above and one below." route="/chart/ishikawa?variant=4" >}}
One above and one below.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(releaseCauses),
  effect: 'Slow releases',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="One category" subtitle="Only the top side." route="/chart/ishikawa?variant=5" >}}
Only the top side.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(weatherCauses),
  effect: 'Cancelled match',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Many causes" subtitle="Five causes on one bone." route="/chart/ishikawa?variant=6" >}}
Five causes on one bone.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(mouldingCauses),
  effect: 'Warped parts',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Eight Ps" subtitle="The service-industry eight." route="/chart/ishikawa?variant=7" >}}
The service-industry eight.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(eightPs),
  effect: 'Fewer diners',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Long effect" subtitle="The head grows to fit." route="/chart/ishikawa?variant=8" >}}
The head grows to fit.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(factoryCauses),
  effect: 'Customer complaints about finish',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Compact" subtitle="Labels shorten to fit small charts." route="/chart/ishikawa?variant=9" >}}
Labels shorten to fit small charts.

```dart
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(factoryCauses),
  effect: 'Defects',
  category: (c) => c.group,
  cause: (c) => c.reason,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiIshikawa`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `effect` | `String` | *required* | Configures effect. |
| `category` | `String Function(T row)` | *required* | Callback or accessor for category. |
| `cause` | `String Function(T row)` | *required* | Callback or accessor for cause. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String?` | `null` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You are brainstorming causes of one specific measurable problem with a team.
- You need a shared picture for an incident post-mortem or 6M/8P quality review.
- You want a record of what was considered, where empty or sparse bones highlight blind spots.

### When to Avoid

- You already have occurrence counts for each cause — use Pareto to rank the vital few.
- The head describes a vague complaint rather than a single testable effect.
- Causes form multi-hop chains or feedback loops — use Node Graph.
- You have more than about eight categories.

## Reading & Practical Tips

- Start at the head on the right: that is the effect under investigation.
- Read each angled bone as a category question and its horizontal ribs as candidate causes.
- Do not treat rib count as likelihood — hover any bone to inspect all abbreviated causes.
- State the head effect as a specific measurable defect such as "Oversized bores".
- Categories appear in first-appearance order, with the first half placed above the spine.
- Keep cause labels concise; long labels truncate with an ellipsis and expand on hover.

## Related Charts

- [Pareto](../../quality/pareto/): Once you have counts for each cause, ranks them and shows the vital few.
- [Control Chart](../../quality/control-chart/): Checks whether the effect is a real process shift or ordinary noise.
- [Node Graph](../../core/node-graph/): When causes feed other causes across multiple levels.

