---
title: "Kagi"
weight: 18
description: "One connected line that changes direction only when the price reverses by a set amount, thick when demand is winning."
---

**Derived Chart · #18** · Family: [Finance Charts](../) · Widget: `BuiKagi` · **10 runnable examples**

One connected line that changes direction only when the price reverses by a set amount, thick when demand is winning.

{{< flutter-stage id="chart-stage" route="/chart/kagi?variant=0" height="460px" title="Kagi" subtitle="Kagi" >}}

## Overview

Kagi charts connect vertical price runs with short horizontal steps whenever close prices reverse by at least reversal. Breaking above a prior high (shoulder) switches the stroke to thick Yang (3.5 px); breaking below a prior low (waist) switches it to thin Yin (1.5 px).

Sequential Line index X axis, price Y axis, connected StepAfter Yin (thin) and Yang (thick) strokes, interactive legend, and level tooltips.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Kagi" subtitle="Thick yang lines above the last shoulder, thin yin lines below the last waist." route="/chart/kagi?variant=0" open="true" >}}
Thick yang lines above the last shoulder, thin yin lines below the last waist.

```dart
BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Small reversal" subtitle="A $1 reversal amount turns on every small swing." route="/chart/kagi?variant=1" >}}
A $1 reversal amount turns on every small swing.

```dart
BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, reversal: 1)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Large reversal" subtitle="A $5 reversal keeps only the big moves." route="/chart/kagi?variant=2" >}}
A $5 reversal keeps only the big moves.

```dart
BuiKagi<Bar>(
  data: BuiDataset.list(bars300),
  close: (b) => b.close,
  reversal: 5,
  yang: Color(0xFF1E66F5),
  yin: Color(0xFF9CA0B0),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Two-dollar reversal" subtitle="A $2 reversal balances detail and noise." route="/chart/kagi?variant=3" >}}
A $2 reversal balances detail and noise.

```dart
BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, reversal: 2)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Fifty-cent reversal" subtitle="A $0.50 reversal over 150 days turns almost every day." route="/chart/kagi?variant=4" >}}
A $0.50 reversal over 150 days turns almost every day.

```dart
BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, reversal: 0.5)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Ten-dollar reversal" subtitle="A $10 reversal over 500 days leaves only the main trend." route="/chart/kagi?variant=5" >}}
A $10 reversal over 500 days leaves only the main trend.

```dart
BuiKagi<Bar>(data: BuiDataset.list(bars500), close: (b) => b.close, reversal: 10)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="A falling market with the tooltip hidden." route="/chart/kagi?variant=6" >}}
A falling market with the tooltip hidden.

```dart
BuiKagi<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Labelled price axis" subtitle="A $3 reversal with a price label on the y axis." route="/chart/kagi?variant=7" >}}
A $3 reversal with a price label on the y axis.

```dart
BuiKagi<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  reversal: 3,
  yAxis: BuiAxisConfig(label: 'Price ($)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Green and red" subtitle="Green yang lines and red yin lines." route="/chart/kagi?variant=8" >}}
Green yang lines and red yin lines.

```dart
BuiKagi<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  yang: Color(0xFF40A02B),
  yin: Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Strong rally" subtitle="A steep rise with amber yang lines and a $4 reversal." route="/chart/kagi?variant=9" >}}
A steep rise with amber yang lines and a $4 reversal.

```dart
BuiKagi<Bar>(
  data: BuiDataset.list(rallyBars),
  close: (b) => b.close,
  reversal: 4,
  yang: Color(0xFFDF8E1D),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiKagi`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `close` | `double Function(T row)` | *required* | Callback or accessor for close. |
| `reversal` | `double?` | `null` | Configures reversal. |
| `yang` | `Color?` | `null` | Configures yang. |
| `yin` | `Color?` | `null` | Configures yin. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Kagi chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want a single connected swing line that ignores minor fluctuations smaller than reversal.
- You want breakouts above prior highs and breakdowns below prior lows encoded directly in stroke weight.
- You want to compress years of noisy closes into a concise structural trend summary.

### When to Avoid

- Exact timestamps or intraday high/low wicks are required.
- Viewers are unfamiliar with Kagi thickness rules and no legend/context is shown.

## Reading & Practical Tips

- Each vertical segment is an uninterrupted directional move; each horizontal step marks a reversal >= r.
- Thick Yang strokes mean price has broken above the prior swing shoulder (demand leading).
- Thin Yin strokes mean price has broken below the prior swing waist (supply leading).
- Default reversal is 2% of the mean close rounded to 2 significant figures.
- Remember thick Yang can briefly head downward until it breaks below the prior waist.

## Related Charts

- [Renko](../../finance/renko/): Fixed-size bricks in a diagonal staircase without time.
- [Point & Figure](../../finance/point-figure/): Columns of X and O marks with configurable box reversals.
- [Candlestick](../../core/candlestick/): When time and full OHLC period ranges are required.

