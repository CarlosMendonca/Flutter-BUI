---
title: "Alluvial"
weight: 52
description: "Follow groups of items through several stages, one coloured band per origin."
---

**Derived Chart · #52** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiAlluvial` · **10 runnable examples**

Follow groups of items through several stages, one coloured band per origin.

{{< flutter-stage id="chart-stage" route="/chart/alluvial?variant=0" height="460px" title="Alluvial" subtitle="Titanic passengers" >}}

## Overview

Popularised by Rosvall and Bergstrom (2010), an alluvial diagram aggregates item-level stage categories into multi-column ribbons that retain their first-stage origin colour all the way across.

Named stage columns from left to right; stacked category bars sized by item count or weight; smooth cubic ribbons tinted by each cohort’s stage-1 category.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Titanic passengers" subtitle="Each band follows one group of passengers through four stages, coloured by class." route="/chart/alluvial?variant=0" open="true" >}}
Each band follows one group of passengers through four stages, coloured by class.

```dart
BuiAlluvial(data: titanic, value: (p) => p.count, stages: [Class, Sex, Age, Survived])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Class and survival" subtitle="Two stages, wider nodes and stronger bands." route="/chart/alluvial?variant=1" >}}
Two stages, wider nodes and stronger bands.

```dart
BuiAlluvial(data: titanic, linkOpacity: 0.6, nodeWidth: 20, stages: [Class, Survived])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Sex first" subtitle="Three stages starting from sex, so bands take its colours." route="/chart/alluvial?variant=2" >}}
Three stages starting from sex, so bands take its colours.

```dart
BuiAlluvial(data: titanic, stages: [Sex, Class, Survived])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Age and class" subtitle="Faint bands from age through class to survival." route="/chart/alluvial?variant=3" >}}
Faint bands from age through class to survival.

```dart
BuiAlluvial(data: titanic, linkOpacity: 0.3, stages: [Age, Class, Survived])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Survival first" subtitle="Two stages with the outcome as the first column and loose spacing." route="/chart/alluvial?variant=4" >}}
Two stages with the outcome as the first column and loose spacing.

```dart
BuiAlluvial(data: titanic, nodePadding: 30, stages: [Survived, Class])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No tooltip" subtitle="Four stages with no hover tooltip." route="/chart/alluvial?variant=5" >}}
Four stages with no hover tooltip.

```dart
BuiAlluvial(data: titanic, tooltip: BuiTooltipConfig.hidden(), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Graduate careers" subtitle="Schools, fields and sectors for a graduating class." route="/chart/alluvial?variant=6" >}}
Schools, fields and sectors for a graduating class.

```dart
BuiAlluvial(data: graduates, value: (g) => g.count, stages: [School, Field, Sector])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Field to sector" subtitle="Narrow nodes and tight spacing between two stages." route="/chart/alluvial?variant=7" >}}
Narrow nodes and tight spacing between two stages.

```dart
BuiAlluvial(data: graduates, nodeWidth: 8, nodePadding: 6, linkOpacity: 0.5, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="One per row" subtitle="Without a value every row counts as one." route="/chart/alluvial?variant=8" >}}
Without a value every row counts as one.

```dart
BuiAlluvial(data: graduates, stages: [School, Sector])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Sex and survival" subtitle="Wide nodes and nearly opaque bands." route="/chart/alluvial?variant=9" >}}
Wide nodes and nearly opaque bands.

```dart
BuiAlluvial(data: titanic, linkOpacity: 0.8, nodeWidth: 30, stages: [Sex, Survived])
```
{{< /flutter-variant >}}

## API Reference (`BuiAlluvial`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `stages` | `List<BuiAlluvialStageSpec<T>>` | *required* | Configures stages. |
| `value` | `double Function(T row)?` | `null` | Callback or accessor for value. |
| `nodeWidth` | `double` | `12.0` | Configures node width. |
| `nodePadding` | `double` | `12.0` | Configures node padding. |
| `linkOpacity` | `double` | `0.4` | Configures link opacity. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Alluvial'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have one record per item/cohort with categorical states across 2 to 5 ordered stages.
- You want to see both where cohorts start and how they redistribute across subsequent steps.

### When to Avoid

- Data is already a free-form source-target link table — use Sankey.
- Any stage has dozens of tiny categories without grouping into "Other".

## Reading & Practical Tips

- Pick a colour in the leftmost column and follow its ribbons rightward to see where that starting cohort lands.
- Crossing fat ribbons highlight major category transitions; level ribbons show stability.
- Stage order follows the stages list order; put your anchor cohort variable first to colour bands by it.
- Omit value to count each row as 1, or supply value for pre-aggregated cohort counts.

## Related Charts

- [Sankey](../../flow/sankey/): Takes pre-built source/target links across arbitrary DAG topologies.
- [Sankey Funnel](../../flow/sankey-funnel/): Tracks monotonically shrinking multi-channel conversion steps with explicit drop-off sinks.

