---
title: "Slope"
weight: 26
description: "One line per item between two moments, so you can see who rose, who fell and who crossed whom."
---

**Derived Chart · #26** · Family: [Category Charts](../) · Widget: `BuiSlope` · **10 runnable examples**

One line per item between two moments, so you can see who rose, who fell and who crossed whom.

{{< flutter-stage id="chart-stage" route="/chart/slope?variant=0" height="460px" title="Slope" subtitle="Change by country" >}}

## Overview

Popularised by Edward Tufte as the slopegraph, a Slope chart places two moments on vertical rails and draws one straight segment per item between them.

Upward and downward trajectories, steepness, and rank-swapping crossings jump out immediately without mental subtraction.

Two categorical X positions (x = 0 and x = 1 padded to [-0.25, 1.25]), endpoint dots and optional value labels on both rails, coloured by sign of change or series palette.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Change by country" subtitle="Rising lines in green, falling in red." route="/chart/slope?variant=0" open="true" >}}
Rising lines in green, falling in red.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2010',
  afterLabel: '2020',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Palette colours" subtitle="One colour per item, no value labels." route="/chart/slope?variant=1" >}}
One colour per item, no value labels.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  colorByChange: false,
  showValues: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Channels" subtitle="Revenue share by channel, last year and this year." route="/chart/slope?variant=2" >}}
Revenue share by channel, last year and this year.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(channels),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: 'Last year',
  afterLabel: 'This year',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="No legend" subtitle="The slopes without the legend at the right." route="/chart/slope?variant=3" >}}
The slopes without the legend at the right.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Legend below" subtitle="Palette colours with the legend moved under the plot." route="/chart/slope?variant=4" >}}
Palette colours with the legend moved under the plot.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  colorByChange: false,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.bottom),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Titled axis" subtitle="A value axis starting at 60 with a title." route="/chart/slope?variant=5" >}}
A value axis starting at 60 with a title.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2010',
  afterLabel: '2020',
  yAxis: const BuiAxisConfig(min: 60, label: 'Years'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip, no labels" subtitle="A bare slope chart with hover and value labels removed." route="/chart/slope?variant=6" >}}
A bare slope chart with hover and value labels removed.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  showValues: false,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Ten regions" subtitle="Population by region in 2000 and 2020." route="/chart/slope?variant=7" >}}
Population by region in 2000 and 2020.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(regionalShift),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2000',
  afterLabel: '2020',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Popularity shift" subtitle="Language share ten years apart, with the legend hidden." route="/chart/slope?variant=8" >}}
Language share ten years apart, with the legend hidden.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(languageShift),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2015',
  afterLabel: '2025',
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Month by month" subtitle="Twelve months compared across two years, in palette colours." route="/chart/slope?variant=9" >}}
Twelve months compared across two years, in palette colours.

```dart
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(monthlyPairs),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2024',
  afterLabel: '2025',
  colorByChange: false,
  showValues: false,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiSlope`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `before` | `double Function(T row)` | *required* | Callback or accessor for before. |
| `after` | `double Function(T row)` | *required* | Callback or accessor for after. |
| `beforeLabel` | `String` | `'Before'` | Configures before label. |
| `afterLabel` | `String` | `'After'` | Configures after label. |
| `colorByChange` | `bool` | `true` | Controls whether color by change is enabled. |
| `showValues` | `bool` | `true` | Renders formatted numeric value labels directly on marks when enabled. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list( placement: BuiLegendPlacement.right, )` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Slope chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Comparing 5 to 20 items across exactly two moments or conditions.
- Rank crossings and direction of movement are the primary story.

### When to Avoid

- You have three or more periods — use Bump for ranks or Time Series for values.
- More than 20 items cause severe line and label collisions.
- Items span wildly different orders of magnitude.

## Reading & Practical Tips

- Read only the two vertical rails; the segment between them simply connects the pair.
- With colorByChange enabled, green lines rose and red lines fell; crossings mark rank swaps.
- Click legend entries to isolate individual items.
- Set colorByChange: false when an increase is undesirable (e.g. latency, cost, churn).
- Slope steepness reflects absolute change on the shared linear Y axis.

## Related Charts

- [Bump](../../category/bump/): Tracks rank order across many periods instead of two.
- [Dumbbell](../../category/dumbbell/): Measures exact gaps across many ranked rows without crossing lines.
- [Time Series](../../core/time-series/): Shows all intermediate observations over time.

