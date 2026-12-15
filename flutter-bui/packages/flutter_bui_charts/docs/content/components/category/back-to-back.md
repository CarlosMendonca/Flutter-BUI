---
title: "Back-to-Back"
weight: 28
description: "Two sets of horizontal bars growing in opposite directions from a shared centre line."
---

**Derived Chart · #28** · Family: [Category Charts](../) · Widget: `BuiBackToBack` · **10 runnable examples**

Two sets of horizontal bars growing in opposite directions from a shared centre line.

{{< flutter-stage id="chart-stage" route="/chart/back-to-back?variant=0" height="460px" title="Back-to-Back" subtitle="Population pyramid" >}}

## Overview

Classic population-pyramid layout placing shared categories along the vertical axis while growing one group left and the other group right from a symmetric zero spine.

Tick labels format absolute magnitudes on both sides so left-versus-right balance and overall demographic silhouette read instantaneously.

Zero-centered symmetric X axis formatted with absolute magnitudes, categorical Y rows in input order, left bars negated from 0, and right bars extending positively from 0.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Population pyramid" subtitle="Men to the left, women to the right, by age band." route="/chart/back-to-back?variant=0" open="true" >}}
Men to the left, women to the right, by age band.

```dart
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftLabel: 'Men (%)',
  rightLabel: 'Women (%)',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Custom colours" subtitle="The same pyramid in custom colours." route="/chart/back-to-back?variant=1" >}}
The same pyramid in custom colours.

```dart
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftColor: const Color(0xFF179299),
  rightColor: const Color(0xFFEA76CB),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Referendum" subtitle="Yes against no by region." route="/chart/back-to-back?variant=2" >}}
Yes against no by region.

```dart
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(votes),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => 100 - s.value,
  leftLabel: 'Yes',
  rightLabel: 'No',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Legend on the right" subtitle="The pyramid with the legend at the side." route="/chart/back-to-back?variant=3" >}}
The pyramid with the legend at the side.

```dart
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftLabel: 'Men',
  rightLabel: 'Women',
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No legend" subtitle="The pyramid with the legend removed." route="/chart/back-to-back?variant=4" >}}
The pyramid with the legend removed.

```dart
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No tooltip" subtitle="An orange left side with the hover tooltip off." route="/chart/back-to-back?variant=5" >}}
An orange left side with the hover tooltip off.

```dart
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftColor: const Color(0xFFFE640B),
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Exports and imports" subtitle="Trade volume per region, exports left and imports right." route="/chart/back-to-back?variant=6" >}}
Trade volume per region, exports left and imports right.

```dart
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => s.value * 0.7,
  leftLabel: 'Exports',
  rightLabel: 'Imports',
  leftColor: const Color(0xFF1E66F5),
  rightColor: const Color(0xFFDF8E1D),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Cash flow" subtitle="Twelve months of inflow against outflow." route="/chart/back-to-back?variant=7" >}}
Twelve months of inflow against outflow.

```dart
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(monthly(20, 50, 13, seed)),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => 80 - s.value * 0.6,
  leftLabel: 'Inflow',
  rightLabel: 'Outflow',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Survey agreement" subtitle="Disagree against agree per topic with the legend at the side." route="/chart/back-to-back?variant=8" >}}
Disagree against agree per topic with the legend at the side.

```dart
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(survey),
  name: (s) => s.name,
  left: (s) => 100 - s.value,
  right: (s) => s.value,
  leftLabel: 'Disagree',
  rightLabel: 'Agree',
  leftColor: const Color(0xFFD20F39),
  rightColor: const Color(0xFF40A02B),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Professional and learning" subtitle="Developers per language split by experience." route="/chart/back-to-back?variant=9" >}}
Developers per language split by experience.

```dart
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => s.value * learningShare(s),
  leftLabel: 'Professional',
  rightLabel: 'Learning',
)
```
{{< /flutter-variant >}}

## API Reference (`BuiBackToBack`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `left` | `double Function(T row)` | *required* | Callback or accessor for left. |
| `right` | `double Function(T row)` | *required* | Callback or accessor for right. |
| `leftLabel` | `String` | `'Left'` | Configures left label. |
| `rightLabel` | `String` | `'Right'` | Configures right label. |
| `leftColor` | `Color?` | `null` | Configures left color. |
| `rightColor` | `Color?` | `null` | Configures right color. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Back-to-Back chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Comparing two groups row-by-row across shared ordered bands (age pyramids, Yes/No votes, imports/exports, survey split).
- Both individual row asymmetries and overall distribution silhouette matter.

### When to Avoid

- The two sides use incompatible units or scales.
- Values themselves can be negative — use Waterfall or standard bars.
- More than two groups are being compared.

## Reading & Practical Tips

- Locate the central zero divider first; both sides measure positive magnitudes outward.
- Compare left and right bar lengths within each row and scan the overall silhouette.
- Pass non-negative magnitudes for both left and right; the chart negates left internally.
- Compare percentages rather than raw counts when total group sizes differ sharply.

## Related Charts

- [Dumbbell](../../category/dumbbell/): Compares two values per row on one shared positive direction.
- [Mekko](../../diagram/mekko/): Shows both category size and segment split simultaneously.
- [Histogram](../../core/histogram/): Bins a single numeric distribution across intervals.

