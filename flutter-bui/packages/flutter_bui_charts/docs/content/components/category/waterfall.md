---
title: "Waterfall"
weight: 29
description: "Shows how a starting value becomes an ending value through a series of increases and decreases."
---

**Derived Chart · #29** · Family: [Category Charts](../) · Widget: `BuiWaterfall` · **10 runnable examples**

Shows how a starting value becomes an ending value through a series of increases and decreases.

{{< flutter-stage id="chart-stage" route="/chart/waterfall?variant=0" height="460px" title="Waterfall" subtitle="Profit bridge" >}}

## Overview

Also known as a bridge chart, Waterfall turns an arithmetic reconciliation into floating steps: each bar begins where the previous step ended, rising for gains and falling for losses, before landing on an optional closing total bar anchored at zero.

Floating step bars spanning [min(S_{i-1}, S_i), max(S_{i-1}, S_i)] with step connectors, coloured by Increase, Decrease, and Total, in vertical (default) or horizontal orientation.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Profit bridge" subtitle="Increases in green, decreases in red, the total in blue." route="/chart/waterfall?variant=0" open="true" >}}
Increases in green, decreases in red, the total in blue.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(profitSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Profit',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Below zero" subtitle="The running total dips below zero and recovers." route="/chart/waterfall?variant=1" >}}
The running total dips below zero and recovers.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(dippingSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'End',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Horizontal" subtitle="A budget burn-down as horizontal bars." route="/chart/waterfall?variant=2" >}}
A budget burn-down as horizontal bars.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(budgetSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: true,
  totalLabel: 'Left',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Monthly cash flow" subtitle="Twelve monthly changes ending in a year-end total." route="/chart/waterfall?variant=3" >}}
Twelve monthly changes ending in a year-end total.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(cashFlow(seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Year end',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No total" subtitle="The same monthly changes without a closing bar." route="/chart/waterfall?variant=4" >}}
The same monthly changes without a closing bar.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(cashFlow(seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  total: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Custom colours" subtitle="Subscriber movement with teal gains, orange losses and a purple total." route="/chart/waterfall?variant=5" >}}
Subscriber movement with teal gains, orange losses and a purple total.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(subscribers),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Closing',
  increase: const Color(0xFF179299),
  decrease: const Color(0xFFFE640B),
  totalColor: const Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Value labels" subtitle="Monthly changes with each value printed." route="/chart/waterfall?variant=6" >}}
Monthly changes with each value printed.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(cashFlow(seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Net',
  showValues: true,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Titled axis" subtitle="Stock movement with a units title on the value axis." route="/chart/waterfall?variant=7" >}}
Stock movement with a units title on the value axis.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(stockSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Stock now',
  valueAxis: const BuiAxisConfig(label: 'Units'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No tooltip or legend" subtitle="Weight change with hover and legend removed." route="/chart/waterfall?variant=8" >}}
Weight change with hover and legend removed.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(weightSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Now',
  tooltip: const BuiTooltipConfig.hidden(),
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Emissions target" subtitle="A horizontal bridge where cuts are green and rises are red." route="/chart/waterfall?variant=9" >}}
A horizontal bridge where cuts are green and rises are red.

```dart
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(emissionsSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: true,
  totalLabel: '2030',
  showValues: true,
  decrease: const Color(0xFF40A02B),
  increase: const Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiWaterfall`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `total` | `bool` | `true` | Controls whether total is enabled. |
| `totalLabel` | `String` | `'Total'` | Configures total label. |
| `increase` | `Color?` | `null` | Configures increase. |
| `decrease` | `Color?` | `null` | Configures decrease. |
| `totalColor` | `Color?` | `null` | Configures total color. |
| `horizontal` | `bool` | `false` | Controls whether horizontal is enabled. |
| `showValues` | `bool` | `true` | Renders formatted numeric value labels directly on marks when enabled. |
| `valueAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Configures value axis. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Waterfall chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Explaining how signed contributions bridge an opening figure or zero to a closing figure (P&L, cash flow, headcount, inventory, emissions).
- Your audience will immediately ask "what drove the net change?".

### When to Avoid

- Steps are non-additive ratios, averages, or percentages.
- More than ~12 tiny steps obscure the major drivers — group the tail into "Other".

## Reading & Practical Tips

- Read from the first step sequentially; green bars add, red bars subtract (or custom colours).
- Watch whether floating bars dip across the zero baseline.
- The closing Total bar sits on zero and equals the net sum of all preceding steps.
- Pass signed deltas, not pre-accumulated running totals.
- Set total: false for open-ended cash-flow series without a summary bar.
- Swap increase and decrease colours when reductions are good (e.g. emissions cuts).

## Related Charts

- [Funnel](../../category/funnel/): Shows remaining volume at each sequential stage rather than signed deltas.
- [Dumbbell](../../category/dumbbell/): Shows start-to-end gaps across many independent items.
- [Sankey](../../flow/sankey/): Splits flows across branching sources and destinations.

