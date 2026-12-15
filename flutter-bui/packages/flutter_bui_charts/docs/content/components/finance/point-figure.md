---
title: "Point & Figure"
weight: 19
description: "Columns of X for rising prices and O for falling ones, each mark a fixed-size box of movement."
---

**Derived Chart · #19** · Family: [Finance Charts](../) · Widget: `BuiPointFigure` · **10 runnable examples**

Columns of X for rising prices and O for falling ones, each mark a fixed-size box of movement.

{{< flutter-stage id="chart-stage" route="/chart/point-figure?variant=0" height="460px" title="Point & Figure" subtitle="Three-box reversal" >}}

## Overview

Point & Figure quantizes closes onto a price grid of boxSize, stacking X marks in rising columns and O marks in falling columns, advancing one column right only when price reverses by at least reversal boxes (3 by default) on a 1:1 square-box aspect grid.

Locked-aspect square grid, Column index X axis, price Y axis, alternating X (rising) and O (falling) glyph columns interlocked by one box at each turn.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Three-box reversal" subtitle="X columns for rises and O columns for falls; a new column needs a three-box turn." route="/chart/point-figure?variant=0" open="true" >}}
X columns for rises and O columns for falls; a new column needs a three-box turn.

```dart
BuiPointFigure<Bar>(data: BuiDataset.list(bars), close: (b) => b.close)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Small boxes" subtitle="A $1 box and a two-box reversal show every swing." route="/chart/point-figure?variant=1" >}}
A $1 box and a two-box reversal show every swing.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 1,
  reversal: 2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Large boxes" subtitle="A $4 box keeps only the major trend." route="/chart/point-figure?variant=2" >}}
A $4 box keeps only the major trend.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars400),
  close: (b) => b.close,
  boxSize: 4,
  up: Color(0xFF1E66F5),
  down: Color(0xFFFE640B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Five-box reversal" subtitle="A $2 box with a five-box reversal filters out noise." route="/chart/point-figure?variant=3" >}}
A $2 box with a five-box reversal filters out noise.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 2,
  reversal: 5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="One-box reversal" subtitle="A single-box reversal flips columns on every move." route="/chart/point-figure?variant=4" >}}
A single-box reversal flips columns on every move.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 2,
  reversal: 1,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Tiny boxes" subtitle="A $0.50 box with a four-box reversal over a falling market." route="/chart/point-figure?variant=5" >}}
A $0.50 box with a four-box reversal over a falling market.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 0.5,
  reversal: 4,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Labelled price axis" subtitle="$3 boxes with a price label on the y axis." route="/chart/point-figure?variant=6" >}}
$3 boxes with a price label on the y axis.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 3,
  yAxis: BuiAxisConfig(label: 'Price ($)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Long history" subtitle="Six hundred days of a sideways market in $2 boxes." route="/chart/point-figure?variant=7" >}}
Six hundred days of a sideways market in $2 boxes.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars600),
  close: (b) => b.close,
  boxSize: 2,
  reversal: 3,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Green and red" subtitle="Green X columns and red O columns." route="/chart/point-figure?variant=8" >}}
Green X columns and red O columns.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  up: Color(0xFF40A02B),
  down: Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Breakout" subtitle="A strong rise with $1.50 boxes and amber X columns." route="/chart/point-figure?variant=9" >}}
A strong rise with $1.50 boxes and amber X columns.

```dart
BuiPointFigure<Bar>(
  data: BuiDataset.list(rallyBars),
  close: (b) => b.close,
  boxSize: 1.5,
  reversal: 4,
  up: Color(0xFFDF8E1D),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiPointFigure`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `close` | `double Function(T row)` | *required* | Callback or accessor for close. |
| `boxSize` | `double?` | `null` | Configures box size. |
| `reversal` | `int` | `3` | Configures reversal. |
| `up` | `Color?` | `null` | Configures up. |
| `down` | `Color?` | `null` | Configures down. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.hidden()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Point & Figure chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want crystal-clear horizontal support and resistance rows where multiple X and O columns turn.
- You want time-independent filtering with independent control over boxSize and multi-box reversal.
- You want countable discrete box targets and breakouts.

### When to Avoid

- You need exact unrounded prices, timestamps, or volume.
- Price moves are smaller than a single box across the entire window.

## Reading & Practical Tips

- Tall X columns represent sustained rallies; tall O columns represent sustained declines.
- Rows where several columns repeatedly stop and reverse mark strong support or resistance.
- An X column rising above prior X column tops signals a triple-top or range breakout.
- Classic Point & Figure uses a 3-box reversal; 1-box shows fine swings while 5-box isolates major trends.
- New columns always start one box inside the prior column extreme, creating interlocking columns.

## Related Charts

- [Renko](../../finance/renko/): Uniform price bricks in a diagonal staircase instead of X/O columns.
- [Kagi](../../finance/kagi/): Connected swing lines with Yang/Yin breakout thickness.
- [Candlestick](../../core/candlestick/): Time-indexed OHLC candles with volume.

