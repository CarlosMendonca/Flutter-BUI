---
title: "Candlestick"
weight: 3
description: "Open, high, low and close for each period, drawn as one candle, with volume underneath."
---

**Base Chart · #3** · Family: [Core Charts](../) · Widget: `BuiCandlestick` · **12 runnable examples**

Open, high, low and close for each period, drawn as one candle, with volume underneath.

{{< flutter-stage id="chart-stage" route="/chart/candlestick?variant=0" height="460px" title="Candlestick" subtitle="Candles and volume" >}}

## Overview

Candlestick charts preserve four numbers per period—open, high, low, and close—plus optional volume bars underneath and moving-average TrendSeries overlays on top. Supports traditional filled bodies, OHLC tick bars, and Close-to-Close hollow rising candles.

Time or sequence X scale, price Y scale, candle bodies (open to close) and thin wicks (low to high), optional translucent volume bars on a secondary lower scale, TrendSeries overlays, and event annotations.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (12)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Candles and volume" subtitle="Daily candles with volume bars along the bottom." route="/chart/candlestick?variant=0" open="true" >}}
Daily candles with volume bars along the bottom.

```dart
BuiCandlestick<Bar>(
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

{{< flutter-variant stage="chart-stage" index="02" title="Candles" subtitle="mode Candles: no volume." route="/chart/candlestick?variant=1" >}}
mode Candles: no volume.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  mode: BuiCandleMode.candles,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Volume" subtitle="mode Volume: only the volume bars, coloured by direction." route="/chart/candlestick?variant=2" >}}
mode Volume: only the volume bars, coloured by direction.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  close: (b) => b.close,
  volume: (b) => b.volume,
  mode: BuiCandleMode.volume,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="OHLC bars" subtitle="candle_style OhlcBars: ticks for open and close." route="/chart/candlestick?variant=3" >}}
candle_style OhlcBars: ticks for open and close.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  candleStyle: BuiCandleStyle.ohlcBars,
  mode: BuiCandleMode.candles,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Close to close" subtitle="Coloured against the previous close; rising candles are hollow." route="/chart/candlestick?variant=4" >}}
Coloured against the previous close; rising candles are hollow.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  colorStrategy: BuiCandleColorStrategy.closeClose,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Custom colours" subtitle="Blue for up, orange for down." route="/chart/candlestick?variant=5" >}}
Blue for up, orange for down.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  up: Color(0xFF1E66F5),
  down: Color(0xFFFE640B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Moving average" subtitle="A TrendSeries overlay on the candles." route="/chart/candlestick?variant=6" >}}
A TrendSeries overlay on the candles.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  mode: BuiCandleMode.candles,
  overlays: [
    BuiTrendSeriesSpec(
      name: 'SMA 10',
      y: (b) => b.average,
      color: Color(0xFF8839EF),
      lineWidth: 2,
      interpolation: BuiTrendInterpolation.smooth,
    ),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="From a frame" subtitle="Fields named open, high, low, close and volume are found by name." route="/chart/candlestick?variant=7" >}}
Fields named open, high, low, close and volume are found by name.

```dart
BuiCandlestick<List<double>>(data: BuiDataset.frame(ohlcvFrame))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="All fields" subtitle="include_all_fields draws the extra sma field as a line." route="/chart/candlestick?variant=8" >}}
include_all_fields draws the extra sma field as a line.

```dart
BuiCandlestick<List<double>>(
  data: BuiDataset.frame(wideFrame),
  includeAllFields: true,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Annotations" subtitle="An earnings marker and a highlighted period." route="/chart/candlestick?variant=9" >}}
An earnings marker and a highlighted period.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  annotations: [
    BuiTrendAnnotation.at(t0 + 20 * day, 'Q3 earnings', text: 'Beat estimates by 4%'),
    BuiTrendAnnotation.region(t0 + 38 * day, t0 + 44 * day, 'Lock-up expiry', color: Color(0xFFDF8E1D)),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Close only" subtitle="Without open, each candle opens at the previous close." route="/chart/candlestick?variant=10" >}}
Without open, each candle opens at the previous close.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  close: (b) => b.close,
  mode: BuiCandleMode.candles,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Drag to zoom" subtitle="Drag across the chart; on_select reports the range." route="/chart/candlestick?variant=11" >}}
Drag across the chart; on_select reports the range.

```dart
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars120),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  onSelect: (range) => debugPrint('Zoomed: ${range.x}'),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiCandlestick`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Dataset supplying OHLC(V) rows or columnar `BuiDataFrame` fields. |
| `x` | `double Function(T row)?` | `null` | Accessor returning the epoch-ms or ordered X position for each bar. |
| `xField` | `String?` | `null` | Optional column name used as the X axis when reading a `BuiDataFrame`. |
| `open` | `double Function(T row)?` | `null` | Accessor returning the period opening price. |
| `high` | `double Function(T row)?` | `null` | Accessor returning the period high price. |
| `low` | `double Function(T row)?` | `null` | Accessor returning the period low price. |
| `close` | `double Function(T row)?` | `null` | Accessor returning the period closing price. |
| `volume` | `double Function(T row)?` | `null` | Optional accessor returning traded volume for the lower volume pane. |
| `mode` | `BuiCandleMode` | `BuiCandleMode.candlesVolume` | Pane visibility mode (`candles`, `volume`, or `candlesVolume`). |
| `candleStyle` | `BuiCandleStyle` | `BuiCandleStyle.candles` | Glyph rendering style (`candles` vs OHLC `ohlcBars`). |
| `colorStrategy` | `BuiCandleColorStrategy` | `BuiCandleColorStrategy.openClose` | Coloring rule (`openClose` solid bodies vs `closeClose` hollow-up bodies). |
| `up` | `Color?` | `null` | Color override for bullish (rising) candles; defaults to theme `good`. |
| `down` | `Color?` | `null` | Color override for bearish (falling) candles; defaults to theme `bad`. |
| `flat` | `Color?` | `null` | Color override for unchanged candles; defaults to theme `neutral`. |
| `includeAllFields` | `bool` | `false` | Plots non-OHLC numeric frame columns as extra overlay lines when `true`. |
| `overlays` | `List<BuiTrendSeriesSpec<T>>` | `const <BuiTrendSeriesSpec<Never>>[]` | Additional trend series (such as moving averages) drawn over the price pane. |
| `xAxis` | `BuiAxisConfig?` | `null` | Optional horizontal time or numeric X-axis configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical price Y-axis configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Hover tooltip configuration (defaults to multi-row OHLC readout). |
| `annotations` | `List<BuiTrendAnnotation>` | `const <BuiTrendAnnotation>[]` | Vertical marker lines and shaded event bands overlaid on the chart. |
| `orientation` | `BuiTrendOrientation` | `BuiTrendOrientation.auto` | Chart orientation (`auto`, `horizontal`, or `vertical`). |
| `timezones` | `List<int>` | `const <int>[]` | Additional UTC offset rows (in minutes) rendered beneath the time X axis. |
| `keyboard` | `bool` | `true` | Enables `ArrowLeft`/`ArrowRight` keyboard stepping across candles. |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user drags a zoom/selection range. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external interaction controller shared across linked charts. |
| `semanticLabel` | `String` | `'Candlestick chart'` | Screen-reader label announced for the candlestick chart. |

## Design Guidance

### When to Use

- Each period holds an intra-period range (trading day, per-minute latency min/max/first/last, daily temperature).
- You care about intra-period spread and tail wicks as well as where each period ended.
- You want to overlay moving averages, Bollinger bands, or event annotations on the same axes.
- Volume or request activity should be read directly beneath price or range bars.

### When to Avoid

- You only have one value per timestamp — use Time Series instead.
- Periods have wildly uneven durations making adjacent candles incomparable.
- Time itself is noise and you only want fixed-size price moves — use Renko, Kagi, or Point & Figure.

## Reading & Practical Tips

- Read the body first: it spans open to close, colored by OpenClose or CloseClose direction.
- Inspect upper and lower wicks for intra-period extremes rejected before the close.
- Compare candle range against the volume bar underneath to distinguish thin spikes from high-volume moves.
- Hover any candle for exact Open, High, Low, Close, and Volume values; drag horizontally to zoom.
- Choose accessible up/down colors (such as blue and orange) when sharing dashboards broadly.
- Under CloseClose coloring, rising intraday candles are drawn hollow while falling ones are solid.
- When open is omitted, each candle opens at the prior close automatically.

## Related Charts

- [Heikin-Ashi](../../finance/heikin-ashi/): Candles smoothed with an exponential recurrence so trends stay one color.
- [Renko](../../finance/renko/): When time is noise and you only want price moves above a fixed brick size.
- [Time Series](../../core/time-series/): When you have one scalar value per timestamp rather than OHLC.
- [Trend](../../core/trend/): For moving-average and band overlays sharing the same engine.

