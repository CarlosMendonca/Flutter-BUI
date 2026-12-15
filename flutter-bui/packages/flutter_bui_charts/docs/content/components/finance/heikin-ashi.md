---
title: "Heikin-Ashi"
weight: 16
description: "Candlesticks that each remember the one before, so a trend looks like a run of one colour."
---

**Derived Chart · #16** · Family: [Finance Charts](../) · Widget: `BuiHeikinAshi` · **10 runnable examples**

Candlesticks that each remember the one before, so a trend looks like a run of one colour.

{{< flutter-stage id="chart-stage" route="/chart/heikin-ashi?variant=0" height="460px" title="Heikin-Ashi" subtitle="Smoothed trend" >}}

## Overview

Heikin-Ashi ("average bar") replaces raw OHLC prices with exponentially smoothed candles whose open is the midpoint of the previous smoothed candle body and whose close is the average of the four period prices, filtering choppy pullbacks into clean color runs.

Time X axis, smoothed price Y axis, Heikin-Ashi candles or OHLC bars, optional unsmoothed volume bars underneath, and smoothed OHLC hover tooltips.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Smoothed trend" subtitle="A rising market: Heikin-Ashi candles stay one colour while the trend lasts." route="/chart/heikin-ashi?variant=0" open="true" >}}
A rising market: Heikin-Ashi candles stay one colour while the trend lasts.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Sideways market" subtitle="No trend: colours alternate and small bodies with long wicks appear." route="/chart/heikin-ashi?variant=1" >}}
No trend: colours alternate and small bodies with long wicks appear.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(choppyBars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="OHLC bars" subtitle="OHLC bars with custom colours, no volume." route="/chart/heikin-ashi?variant=2" >}}
OHLC bars with custom colours, no volume.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  candleStyle: BuiCandleStyle.ohlcBars,
  up: Color(0xFF1E66F5),
  down: Color(0xFFFE640B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Falling market" subtitle="A steady decline stays red with volume underneath." route="/chart/heikin-ashi?variant=3" >}}
A steady decline stays red with volume underneath.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(selloffBars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Candles without volume" subtitle="Volume is supplied but the mode hides it." route="/chart/heikin-ashi?variant=4" >}}
Volume is supplied but the mode hides it.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  mode: BuiCandleMode.candles,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Volume only" subtitle="Only the volume bars are drawn." route="/chart/heikin-ashi?variant=5" >}}
Only the volume bars are drawn.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  mode: BuiCandleMode.volume,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="Sideways candles with the tooltip hidden." route="/chart/heikin-ashi?variant=6" >}}
Sideways candles with the tooltip hidden.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Labelled price axis" subtitle="A rising market with a price label on the y axis." route="/chart/heikin-ashi?variant=7" >}}
A rising market with a price label on the y axis.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  yAxis: BuiAxisConfig(label: 'Price ($)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Custom colours" subtitle="Teal for up candles, purple for down, with volume." route="/chart/heikin-ashi?variant=8" >}}
Teal for up candles, purple for down, with volume.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  up: Color(0xFF04A5E5),
  down: Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Long history" subtitle="Two hundred and fifty days drawn as OHLC bars." route="/chart/heikin-ashi?variant=9" >}}
Two hundred and fifty days drawn as OHLC bars.

```dart
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars250),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  candleStyle: BuiCandleStyle.ohlcBars,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiHeikinAshi`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `open` | `double Function(T row)` | *required* | Callback or accessor for open. |
| `high` | `double Function(T row)` | *required* | Callback or accessor for high. |
| `low` | `double Function(T row)` | *required* | Callback or accessor for low. |
| `close` | `double Function(T row)` | *required* | Callback or accessor for close. |
| `volume` | `double Function(T row)?` | `null` | Callback or accessor for volume. |
| `mode` | `BuiCandleMode?` | `null` | Configures mode. |
| `candleStyle` | `BuiCandleStyle` | `BuiCandleStyle.candles` | Configures candle style. |
| `up` | `Color?` | `null` | Configures up. |
| `down` | `Color?` | `null` | Configures down. |
| `xAxis` | `BuiAxisConfig?` | `null` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Heikin-Ashi chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to read trend direction and persistence without noisy bar-to-bar color alternation.
- You want clear visual cues for momentum (long bodies, no counter-wick) vs indecision (small bodies, dual wicks).
- You already have fixed-period OHLCV bars and want to preserve the calendar time axis.

### When to Avoid

- You need exact traded fill, entry, or stop prices — use raw Candlestick.
- Overnight session gaps are critical signals — Heikin-Ashi bridges gaps by construction.
- You want time-independent fixed-box filtering — use Renko.

## Reading & Practical Tips

- Consecutive same-colored candles indicate a sustained trend.
- Strong uptrends show green candles with virtually no lower wick; strong downtrends show red candles with no upper wick.
- Small bodies with both upper and lower wicks warn that momentum is stalling.
- Pair Heikin-Ashi for trend persistence alongside raw Candlestick for exact execution prices.
- Remember smoothing introduces a 1–2 bar lag on sharp V-reversals.

## Related Charts

- [Candlestick](../../core/candlestick/): When you need exact unsmoothed open, high, low, and close prices.
- [Renko](../../finance/renko/): When you want to filter by fixed price movement rather than time smoothing.
- [Kagi](../../finance/kagi/): When you want fixed-reversal swing lines with Yang/Yin thickness.

