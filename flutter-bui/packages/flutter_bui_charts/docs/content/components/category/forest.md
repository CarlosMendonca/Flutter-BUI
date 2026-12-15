---
title: "Forest"
weight: 33
description: "One estimate and its confidence interval per row, against a line of no effect."
---

**Derived Chart · #33** · Family: [Category Charts](../) · Widget: `BuiForest` · **10 runnable examples**

One estimate and its confidence interval per row, against a line of no effect.

{{< flutter-stage id="chart-stage" route="/chart/forest?variant=0" height="460px" title="Forest" subtitle="Hazard ratios" >}}

## Overview

The canonical visualization of meta-analysis and subgroup effect estimation: each study row displays a horizontal confidence whisker [low, high] and a precision-weighted square at the point estimate against a vertical dashed reference line of no effect.

Study rows ordered top-to-bottom on Y, linear or logarithmic X value axis, dashed reference line at nullValue, horizontal CI whiskers, and [6..20] px weighted squares (or summary diamond).

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Hazard ratios" subtitle="One row per trial on a log axis; square size follows trial size, and the dashed line marks no effect." route="/chart/forest?variant=0" open="true" >}}
One row per trial on a log axis; square size follows trial size, and the dashed line marks no effect.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(
    scale: BuiScaleKind.log(base: 10),
    label: 'Hazard ratio',
  ),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Mean differences" subtitle="Equal-sized markers around a null of 0." route="/chart/forest?variant=1" >}}
Equal-sized markers around a null of 0.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(mmHgDifferences),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  valueAxis: const BuiAxisConfig(label: 'Change in mmHg'),
  color: const Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Linear axis" subtitle="The same trials on a linear axis with a titled risk ratio." route="/chart/forest?variant=2" >}}
The same trials on a linear axis with a titled risk ratio.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(label: 'Risk ratio'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Teal markers" subtitle="Trials in a single custom colour." route="/chart/forest?variant=3" >}}
Trials in a single custom colour.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  color: const Color(0xFF179299),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No tooltip" subtitle="Trial estimates with the hover tooltip off." route="/chart/forest?variant=4" >}}
Trial estimates with the hover tooltip off.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Equal weights" subtitle="Every trial given the same marker size." route="/chart/forest?variant=5" >}}
Every trial given the same marker size.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (_) => 1.0,
  nullValue: 1.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Large trials only" subtitle="Trials of more than 500 patients." route="/chart/forest?variant=6" >}}
Trials of more than 500 patients.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials.where((s) => s.patients > 500).toList()),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(label: 'Hazard ratio'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Subgroup analysis" subtitle="Effect by patient subgroup on a log axis, with the overall result last." route="/chart/forest?variant=7" >}}
Effect by patient subgroup on a log axis, with the overall result last.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(subgroups),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(
    scale: BuiScaleKind.log(base: 10),
    label: 'Hazard ratio',
  ),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Subgroups, orange" subtitle="Subgroup estimates in orange with no tooltip." route="/chart/forest?variant=8" >}}
Subgroup estimates in orange with no tooltip.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(subgroups),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  color: const Color(0xFFFE640B),
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Percent change" subtitle="Subgroup effects as a percentage change around zero." route="/chart/forest?variant=9" >}}
Subgroup effects as a percentage change around zero.

```dart
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(percentChangeSubgroups),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 0.0,
  valueAxis: const BuiAxisConfig(label: 'Change in events (%)'),
  color: const Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiForest`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `estimate` | `double Function(T row)` | *required* | Callback or accessor for estimate. |
| `low` | `double Function(T row)` | *required* | Callback or accessor for low. |
| `high` | `double Function(T row)` | *required* | Callback or accessor for high. |
| `weight` | `double Function(T row)?` | `null` | Callback or accessor for weight. |
| `nullValue` | `double` | `0.0` | Configures null value. |
| `color` | `Color?` | `null` | Configures color. |
| `valueAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Configures value axis. |
| `isSummary` | `bool Function(T row)?` | `null` | Controls whether is summary is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Forest plot'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Comparing effect estimates and confidence intervals across clinical trials, A/B site experiments, or patient subgroups.
- Testing consistency across studies relative to a null reference (1.0 for ratios, 0.0 for differences).

### When to Avoid

- You have raw sample observations rather than estimates and intervals — use Beeswarm or Histogram.
- Intervals represent inconsistent uncertainty definitions across rows.

## Reading & Practical Tips

- Find the dashed vertical reference line first (1.0 for hazard/odds/risk ratios, 0.0 for differences).
- Check which study whiskers cross the null line and how closely whiskers overlap across rows.
- Square area reflects study weight/sample size; Overall summary rows render as pooled diamonds.
- Always use BuiScaleKind.log(base: 10) with nullValue: 1.0 for multiplicative ratios so 0.5x and 2.0x sit equidistant from 1.0.
- Pass study sample size or inverse variance via weight to scale squares proportionately.

## Related Charts

- [Dumbbell](../../category/dumbbell/): Compares paired start/end values rather than uncertainty intervals.
- [Lollipop](../../category/lollipop/): Displays point estimates when uncertainty intervals are absent.
- [Bland-Altman](../../quality/bland-altman/): Evaluates measurement agreement and limits of bias between two methods.

